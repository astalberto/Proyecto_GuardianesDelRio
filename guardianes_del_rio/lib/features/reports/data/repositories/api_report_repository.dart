import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../../core/data/api/api_client.dart';
import '../../../../core/domain/repositories/session_repository.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/report.dart';
import '../../domain/repositories/report_photo_repository.dart';
import '../../domain/repositories/report_repository.dart';
import '../datasources/cloudinary_upload_datasource.dart';
import '../datasources/report_api_datasource.dart';
import '../datasources/report_firestore_datasource.dart';
import 'local_report_repository.dart';

/// Reportes con el backend (modo servidor), también sin conexión.
///
/// - Cada reporte se guarda primero en el teléfono como pendiente, con un ID
///   que genera la app, y luego va a `POST /reports/new`. Si no hay conexión
///   queda "Por enviar" y se reintenta con espera creciente y cada vez que se
///   abre "Mis reportes".
/// - Reenviar no duplica: la API guarda `reports/{uid}_{id}` una sola vez y a
///   un reenvío le devuelve el que ya tenía.
/// - Un rechazo que no cambiaría al reintentar (422, 403) quita el pendiente.
/// - "Mis reportes" (ADR-0025) junta los de Firestore (`reports/`, con el
///   estado que pone la moderación, en vivo) y los del teléfono que todavía no
///   aparecen ahí. Cuando Firestore ya trae uno enviado, se borra su copia.
/// - En la app el ID de un reporte es siempre el del teléfono: en el servidor
///   es `{uid}_{id}`, y las rutas abiertas siguen funcionando al sincronizar.
/// - La foto (ADR-0023) se sube a Cloudinary justo antes de enviar el reporte,
///   con el nombre del reporte: reintentar reemplaza la misma foto. Si las
///   fotos están apagadas en el servidor, el reporte va sin ella. Enviado o
///   rechazado, la copia del teléfono se borra.
final class ApiReportRepository implements ReportRepository {
  ApiReportRepository(
    this._api,
    this._reports,
    this._saved,
    this._session, {
    required this._sectorNames,
    required this._uploads,
    required this._photos,
    DateTime Function()? clock,
    Random? random,
    Duration Function(int attempt)? retryDelay,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure(),
       _retryDelay = retryDelay ?? _backoff;

  final ReportApiDataSource _api;
  final ReportFirestoreDataSource _reports;
  final LocalReportRepository _saved;
  final SessionRepository _session;

  /// Nombre de cada sector por su ID: el servidor guarda solo el ID.
  final Future<Map<String, String>> Function() _sectorNames;
  final CloudinaryUploadDataSource _uploads;
  final ReportPhotoRepository _photos;
  final DateTime Function() _clock;
  final Random _random;
  final Duration Function(int attempt) _retryDelay;

  /// Los envíos van de a uno, en orden, para no mandar dos veces lo mismo.
  Future<void> _sending = Future.value();
  Timer? _retry;
  int _attempt = 0;
  bool _disposed = false;

  @override
  Future<Report> createReport(NewReport draft) async {
    final uid = _session.currentUser.uid;
    final pending = Report(
      id: _newId(),
      category: draft.category,
      sectorId: draft.sectorId,
      sectorName: draft.sectorName,
      description: draft.description,
      createdAt: _clock(),
      status: ReportStatus.received,
      pending: true,
      photoPath: draft.photoPath,
    );
    // Primero se guarda: si no hay conexión o la app se cierra, no se pierde.
    await _saved.save(uid, pending);
    final rejected = await _flush(uid);
    if (rejected[pending.id] case final failure?) throw failure;
    // Enviado o todavía pendiente, como haya quedado.
    return _saved
        .read(uid)
        .firstWhere((report) => report.id == pending.id, orElse: () => pending);
  }

  @override
  Stream<List<Report>> watchMyReports(String uid) {
    unawaited(_flush(uid));
    StreamSubscription<List<ServerReport>>? serverSub;
    StreamSubscription<List<Report>>? localSub;
    List<ServerReport>? server; // null hasta la primera respuesta
    var local = const <Report>[];
    var names = const <String, String>{};
    late final StreamController<List<Report>> controller;

    void emit() {
      final current = server;
      if (current == null || controller.isClosed) return;
      controller.add(_merge(uid, current, local, names));
    }

    controller = StreamController<List<Report>>(
      onListen: () async {
        try {
          names = await _sectorNames();
        } on Object catch (error) {
          debugPrint('Sin nombres de sectores: $error'); // se muestra el ID
        }
        localSub = _saved.watchMyReports(uid).listen((reports) {
          local = reports;
          emit();
        });
        serverSub = _reports
            .watchMine(uid)
            .listen(
              (reports) {
                server = reports;
                emit();
                unawaited(_forgetSynced(uid, reports));
              },
              onError: (Object error) {
                // Sin permiso o sin red: al menos los del teléfono.
                debugPrint('No se pudo leer reports/: $error');
                server ??= const [];
                emit();
              },
            );
      },
      // Sin esperar: la cancelación del listener de Firestore puede tardar y
      // quien deja de escuchar no tiene por qué quedarse esperándola.
      onCancel: () {
        unawaited(serverSub?.cancel());
        unawaited(localSub?.cancel());
      },
    );
    return controller.stream;
  }

  /// Los de Firestore, más los del teléfono que todavía no llegan ahí, del más
  /// nuevo al más viejo.
  List<Report> _merge(
    String uid,
    List<ServerReport> server,
    List<Report> local,
    Map<String, String> names,
  ) {
    final localById = {for (final report in local) report.id: report};
    final merged = <Report>[];
    final seen = <String>{};
    for (final item in server) {
      final id = _clientId(uid, item.docId);
      final ReportCategory category;
      final ReportStatus status;
      try {
        category = ReportCategory.fromId(item.category);
        status = ReportStatus.fromId(item.status);
      } on ArgumentError catch (error) {
        debugPrint('Reporte ${item.docId} con valores desconocidos: $error');
        continue;
      }
      seen.add(id);
      merged.add(
        Report(
          id: id,
          category: category,
          sectorId: item.sectorId,
          sectorName:
              names[item.sectorId] ??
              localById[id]?.sectorName ??
              item.sectorId,
          description: item.description,
          createdAt: (item.clientCreatedAt ?? item.createdAt).toLocal(),
          status: status,
          history: _history(item, status),
        ),
      );
    }
    merged
      ..addAll(local.where((report) => !seen.contains(report.id)))
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return merged;
  }

  /// El historial del servidor. Un reporte anterior a ADR-0034 no lo trae:
  /// entonces se arma con lo que se sabe, "Recibido" y el estado actual.
  static List<ReportStatusChange> _history(
    ServerReport item,
    ReportStatus status,
  ) {
    final steps = [
      for (final step in item.history)
        if (_statusOrNull(step.status) case final status?)
          ReportStatusChange(status: status, at: step.at.toLocal()),
    ];
    final received = ReportStatusChange(
      status: ReportStatus.received,
      at: (item.clientCreatedAt ?? item.createdAt).toLocal(),
    );
    if (steps.isEmpty) return [received];
    return steps.first.status == ReportStatus.received
        ? steps
        : [received, ...steps];
  }

  static ReportStatus? _statusOrNull(String id) {
    try {
      return ReportStatus.fromId(id);
    } on ArgumentError {
      return null;
    }
  }

  /// Borra la copia del teléfono de los enviados que Firestore ya trae.
  Future<void> _forgetSynced(String uid, List<ServerReport> server) async {
    final synced = {for (final item in server) _clientId(uid, item.docId)};
    for (final report in _saved.read(uid)) {
      if (!report.pending && synced.contains(report.id)) {
        await _saved.remove(uid, report.id);
      }
    }
  }

  /// `reports/{uid}_{id}` → `id`.
  static String _clientId(String uid, String docId) =>
      docId.startsWith('${uid}_') ? docId.substring(uid.length + 1) : docId;

  void dispose() {
    _disposed = true;
    _retry?.cancel();
  }

  /// Envía los pendientes de [uid]. Devuelve los que la API rechazó.
  Future<Map<String, Failure>> _flush(String uid) {
    final outcome = _sending.then((_) => _sendPending(uid));
    _sending = outcome.then((_) {}, onError: (Object _) {});
    return outcome;
  }

  Future<Map<String, Failure>> _sendPending(String uid) async {
    final rejected = <String, Failure>{};
    if (_disposed || _session.currentUser.uid != uid) return rejected;
    // Del más viejo al más nuevo, como se hicieron.
    for (final report in _saved.read(uid).reversed.where((r) => r.pending)) {
      try {
        final photo = report.photoPath;
        final json = await _api.create(
          id: report.id,
          category: report.category.id,
          sectorId: report.sectorId,
          clientCreatedAt: report.createdAt,
          description: report.description,
          photoUrl: photo == null ? null : await _uploadPhoto(report.id, photo),
        );
        // Se conserva el ID del teléfono: las rutas abiertas lo siguen usando
        // (en el servidor es `{uid}_{id}`). Del servidor se toma el estado.
        await _saved.replace(
          uid,
          report.id,
          Report(
            id: report.id,
            category: report.category,
            sectorId: report.sectorId,
            sectorName: report.sectorName,
            description: report.description,
            createdAt: report.createdAt,
            status: ReportStatus.fromId(json['status'] as String),
          ),
        );
        if (photo != null) await _photos.discard(photo);
        _attempt = 0;
      } on ApiException catch (error) {
        if (error.isTemporary) {
          // Sin conexión o API dormida: este y los siguientes esperan.
          debugPrint('Reporte ${report.id} por enviar: $error');
          _scheduleRetry(uid);
          break;
        }
        await _saved.remove(uid, report.id);
        if (report.photoPath case final photo?) await _photos.discard(photo);
        rejected[report.id] = error.toFailure(); // CLAUDE.md, regla 10
        debugPrint('Reporte ${report.id} rechazado: $error');
      }
    }
    return rejected;
  }

  /// Sube la foto y devuelve su URL, o `null` si las fotos están apagadas en
  /// el servidor (el reporte va sin ella) o la copia ya no está.
  Future<String?> _uploadPhoto(String reportId, String path) async {
    final Map<String, dynamic> signature;
    try {
      signature = await _api.uploadSignature(reportId);
    } on ApiException catch (error) {
      if (_photosOff.contains(error.code)) {
        debugPrint('Fotos apagadas: el reporte $reportId va sin foto');
        return null;
      }
      rethrow;
    }
    try {
      return await _uploads.upload(signature: signature, path: path);
    } on MissingPhotoException {
      debugPrint('La foto del reporte $reportId ya no está: va sin ella');
      return null;
    }
  }

  static const _photosOff = {
    'photo_uploads_disabled',
    'photo_uploads_unconfigured',
  };

  void _scheduleRetry(String uid) {
    if (_disposed || (_retry?.isActive ?? false)) return;
    _retry = Timer(_retryDelay(_attempt++), () => unawaited(_flush(uid)));
  }

  static const _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

  /// 20 caracteres al azar: cabe en el patrón de la API (`[A-Za-z0-9_-]{8,64}`).
  String _newId() => String.fromCharCodes([
    for (var i = 0; i < 20; i++)
      _alphabet.codeUnitAt(_random.nextInt(_alphabet.length)),
  ]);

  /// 15 s, 30 s, 1 min… hasta 10 min.
  static Duration _backoff(int attempt) =>
      Duration(seconds: min(15 * (1 << min(attempt, 6)), 600));
}
