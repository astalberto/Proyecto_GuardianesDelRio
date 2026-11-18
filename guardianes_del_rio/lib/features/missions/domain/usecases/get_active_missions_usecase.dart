import '../entities/mission.dart';
import '../repositories/mission_repository.dart';

/// Misiones vigentes en el orden en que se muestran: primero el reto diario,
/// luego las semanales, las especiales y las jornadas de limpieza; dentro de
/// cada tipo, primero la que vence antes.
final class GetActiveMissionsUseCase {
  const GetActiveMissionsUseCase(this._repository);

  final MissionRepository _repository;

  Future<List<Mission>> call() async {
    final missions = await _repository.getActiveMissions();
    return [...missions]..sort(_byKindThenEnd);
  }

  static int _byKindThenEnd(Mission a, Mission b) {
    final byKind = a.kind.index.compareTo(b.kind.index);
    if (byKind != 0) return byKind;
    final byEnd = a.endsAt.compareTo(b.endsAt);
    return byEnd != 0 ? byEnd : a.id.compareTo(b.id);
  }
}
