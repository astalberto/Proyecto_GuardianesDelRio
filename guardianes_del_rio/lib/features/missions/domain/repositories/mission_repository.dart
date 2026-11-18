import '../entities/mission.dart';
import '../entities/mission_progress.dart';

/// Contrato de misiones (API_CONTRACTS.md §2). Lectura directa de Firestore.
///
/// Lanza un `Failure` si algo falla.
abstract interface class MissionRepository {
  /// Misiones publicadas y vigentes ahora.
  Future<List<Mission>> getActiveMissions();

  /// Avance del usuario [uid], actualizado en vivo.
  Stream<MissionProgress> watchMissionProgress(String uid);
}
