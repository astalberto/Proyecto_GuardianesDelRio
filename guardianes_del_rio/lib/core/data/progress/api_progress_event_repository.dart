import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../domain/entities/player_progress.dart';
import '../../domain/events/event_result.dart';
import '../../domain/events/progress_event.dart';
import '../../domain/repositories/progress_event_repository.dart';
import '../../error/failure.dart';
import '../api/api_client.dart';
import '../api/progress_api.dart';
import '../firebase/firestore_progress_source.dart';
import '../local/event_queue.dart';
import 'progress_mapper.dart';
import 'progress_rules.dart';
import 'simulated_progress_repository.dart';

/// Progreso con el backend (ADR-0020 y ADR-0022), el modo servidor.
///
/// - Cada evento se guarda primero en la cola de su usuario y luego va a
///   `POST /events`. Sin conexión queda como [EventStatus.pending] y se
///   reintenta con espera creciente; un 403 o un 422 se descartan (D6).
/// - Solo se envían los eventos del usuario con la sesión abierta: los de otra
///   cuenta esperan a que esa cuenta vuelva a entrar.
/// - Un invitado no suma (ADR-0026): sus eventos no se guardan ni se envían
///   (así la cola no reintenta un 403 para siempre) y vuelven como
///   [EventStatus.notCounted].
/// - El progreso se lee de `progress/{uid}`. Mientras no existe, se muestra el
///   de alguien sin eventos, con las reglas locales (D11).
final class ApiProgressEventRepository implements ProgressEventRepository {
  ApiProgressEventRepository({
    required this._api,
    required this._progress,
    required this._queue,
    required this._loadRules,
    required this._signedInUid,
    required this._isGuest,
    DateTime Function()? clock,
    Duration Function(int attempt)? retryDelay,
  }) : _clock = clock ?? DateTime.now,
       _retryDelay = retryDelay ?? _backoff;

  final ProgressApi _api;
  final FirestoreProgressSource _progress;
  final EventQueue _queue;
  final Future<ProgressRules> Function() _loadRules;
  final String? Function() _signedInUid;
  final bool Function() _isGuest;
  final DateTime Function() _clock;
  final Duration Function(int attempt) _retryDelay;

  /// Último saldo conocido por usuario: lo que informa un evento pendiente.
  final Map<String, ({int totalPoints, int level})> _known = {};

  /// Usuarios cuyo resumen ya se pidió en esta ejecución. Varias pantallas
  /// escuchan el progreso, y cada `POST /progress/refresh` escribe en
  /// Firestore: se pide una vez por arranque (o hasta que salga bien).
  final Set<String> _refreshed = {};

  /// Los envíos van de a uno, en orden, para no mandar dos veces lo mismo.
  Future<void> _sending = Future.value();
  Timer? _retry;
  int _attempt = 0;
  bool _disposed = false;

  @override
  Future<EventResult> submit(ProgressEvent event) async {
    if (_isGuest()) {
      return EventResult(
        status: EventStatus.notCounted,
        pointsAwarded: 0,
        totalPoints: 0,
        level: 1,
      );
    }
    // Primero se guarda: si la app se cierra a mitad del envío, no se pierde.
    await _queue.add(QueuedEvent.of(event));
    final outcome = await _flush(event.uid);
    if (outcome.rejected[event.id] case final failure?) throw failure;
    return outcome.sent[event.id] ?? _pendingResult(event.uid);
  }

  @override
  Future<void> sendPending(String uid) => _flush(uid);

  @override
  int pendingCount(String uid) => _queue.pending(uid).length;

  @override
  Stream<PlayerProgress> watchProgress(String uid) async* {
    // Al abrir: enviar lo pendiente y pedir el resumen de hoy, para que las
    // misiones del día y de la semana cambien de vigencia.
    unawaited(_open(uid));
    final ProgressRules rules;
    try {
      rules = await _loadRules();
    } on Object {
      throw const ServerFailure('No se pudieron leer las reglas locales');
    }
    yield* _progress
        .watch(uid)
        .map((json) {
          final progress = json == null
              ? emptyProgress(rules, _clock())
              : playerProgressFromJson(json);
          _known[uid] = (
            totalPoints: progress.totalPoints,
            level: progress.level.number,
          );
          return progress;
        })
        .transform(
          StreamTransformer.fromHandlers(
            handleError: (error, stackTrace, sink) => sink.addError(
              error is Failure ? error : ServerFailure('$error'),
              stackTrace,
            ),
          ),
        );
  }

  void dispose() {
    _disposed = true;
    _retry?.cancel();
  }

  Future<void> _open(String uid) async {
    await sendPending(uid);
    // Un invitado no tiene resumen: la API le respondería 403.
    if (_signedInUid() != uid || _isGuest() || !_refreshed.add(uid)) return;
    try {
      await _api.refresh();
    } on ApiException catch (error) {
      _refreshed.remove(uid); // lo intenta la próxima pantalla que escuche
      debugPrint('No se pudo refrescar el progreso: $error');
    }
  }

  Future<_FlushOutcome> _flush(String uid) {
    final outcome = _sending.then((_) => _sendQueued(uid));
    _sending = outcome.then((_) {}, onError: (Object _) {});
    return outcome;
  }

  Future<_FlushOutcome> _sendQueued(String uid) async {
    final outcome = _FlushOutcome();
    if (_disposed || _signedInUid() != uid || _isGuest()) return outcome;
    for (final event in _queue.pending(uid)) {
      try {
        final result = await _api.submit(event);
        await _queue.remove(uid, event.id);
        outcome.sent[event.id] = result;
        _known[uid] = (totalPoints: result.totalPoints, level: result.level);
        _attempt = 0;
      } on ApiException catch (error) {
        if (error.isTemporary) {
          // Sin conexión o API dormida: este y los siguientes esperan.
          _scheduleRetry(uid);
          break;
        }
        // Reenviarlo no cambiaría la respuesta: se descarta y se registra.
        await _queue.remove(uid, event.id);
        outcome.rejected[event.id] = error.toFailure();
        debugPrint('Evento ${event.id} rechazado: $error');
      }
    }
    return outcome;
  }

  void _scheduleRetry(String uid) {
    if (_disposed || (_retry?.isActive ?? false)) return;
    _retry = Timer(_retryDelay(_attempt++), () => unawaited(sendPending(uid)));
  }

  EventResult _pendingResult(String uid) {
    final known = _known[uid];
    return EventResult(
      status: EventStatus.pending,
      pointsAwarded: 0,
      totalPoints: known?.totalPoints ?? 0,
      level: known?.level ?? 1,
    );
  }

  /// 15 s, 30 s, 1 min… hasta 10 min.
  static Duration _backoff(int attempt) =>
      Duration(seconds: min(15 * (1 << min(attempt, 6)), 600));
}

final class _FlushOutcome {
  final Map<String, EventResult> sent = {};
  final Map<String, Failure> rejected = {};
}
