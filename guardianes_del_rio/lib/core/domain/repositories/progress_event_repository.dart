import '../entities/player_progress.dart';
import '../events/event_result.dart';
import '../events/progress_event.dart';

/// Único "escritor" de eventos de progreso (API_CONTRACTS.md §2).
///
/// Los módulos emiten hechos y observan el resultado; nunca calculan puntos
/// (regla 5).
abstract interface class ProgressEventRepository {
  /// Envía un evento. Reenviarlo es seguro: llega como `duplicate`.
  Future<EventResult> submit(ProgressEvent event);

  /// Progreso del usuario: emite el estado actual y cada cambio.
  Stream<PlayerProgress> watchProgress(String uid);

  /// Intenta enviar ya los eventos de [uid] que esperan en el teléfono.
  Future<void> sendPending(String uid);

  /// Cuántos eventos de [uid] siguen sin enviarse (decisión D6).
  int pendingCount(String uid);
}
