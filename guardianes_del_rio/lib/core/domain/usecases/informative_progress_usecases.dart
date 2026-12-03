import '../events/event_result.dart';
import '../events/progress_event.dart';
import '../repositories/progress_event_repository.dart';
import '../repositories/session_repository.dart';

// Gotas XP por actividad informativa (ADR-0027). Viven en `core/` porque los
// emiten Inicio, las fichas de ríos y sectores, y Eco-Datos (regla 4). El
// cliente solo cuenta el hecho: los puntos los decide el backend, que además
// solo acepta el contenido marcado con `priority: high`.

/// Registra el ingreso del día (`daily_login`, uno por día). Recuerda el
/// último día enviado para no repetir la petición cada vez que se vuelve a
/// Inicio; si la repitiera, el ID diario la dejaría como `duplicate`.
final class RecordDailyVisitUseCase {
  RecordDailyVisitUseCase(
    this._events,
    this._session, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ProgressEventRepository _events;
  final SessionRepository _session;
  final DateTime Function() _clock;
  String? _lastSent;

  /// `null` si ya se envió hoy en esta ejecución.
  Future<EventResult?> call() async {
    final event = ProgressEvent.create(
      uid: _session.currentUser.uid,
      type: ProgressEventType.dailyLogin,
      refId: ProgressEvent.dailyLoginRefId,
      clientCreatedAt: _clock(),
    );
    if (event.id == _lastSent) return null;
    final result = await _events.submit(event);
    _lastSent = event.id;
    return result;
  }
}

/// Registra la primera consulta de un contenido (`content_viewed`, una vez en
/// la vida por contenido). Solo lo emite para lo marcado como de alta
/// prioridad, y una vez por ejecución.
final class RecordContentViewUseCase {
  RecordContentViewUseCase(
    this._events,
    this._session, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ProgressEventRepository _events;
  final SessionRepository _session;
  final DateTime Function() _clock;
  final Set<String> _sent = {};

  /// `null` si el contenido no da Gotas XP o ya se envió en esta ejecución.
  Future<EventResult?> call({
    required String contentId,
    required ViewedContentType type,
    required bool highPriority,
  }) async {
    if (!highPriority) return null;
    final event = ProgressEvent.create(
      uid: _session.currentUser.uid,
      type: ProgressEventType.contentViewed,
      refId: contentId,
      payload: {'contentType': type.wireName},
      clientCreatedAt: _clock(),
    );
    if (_sent.contains(event.id)) return null;
    final result = await _events.submit(event);
    _sent.add(event.id);
    return result;
  }
}
