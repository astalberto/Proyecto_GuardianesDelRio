import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/best_score_repository.dart';
import 'package:guardianes_del_rio/features/games/domain/usecases/best_score_usecases.dart';

final class _MemoryScores implements BestScoreRepository {
  final scores = <String, int>{};
  var failSaving = false;

  @override
  Future<int?> bestScore(String activityId) async => scores[activityId];

  @override
  Future<void> saveBestScore(String activityId, int score) async {
    if (failSaving) throw const ServerFailure('No pudimos guardar tu récord');
    scores[activityId] = score;
  }
}

void main() {
  late _MemoryScores scores;
  late RecordScoreUseCase record;

  setUp(() {
    scores = _MemoryScores();
    record = RecordScoreUseCase(scores);
  });

  test('la primera partida con puntaje es récord', () async {
    final result = await record('GDR-limpiador', 12);

    expect(result.isNewRecord, isTrue);
    expect(result.best, 12);
    expect(await GetBestScoreUseCase(scores)('GDR-limpiador'), 12);
  });

  test('solo se guarda si supera el récord', () async {
    await record('GDR-limpiador', 12);

    final lower = await record('GDR-limpiador', 9);
    final same = await record('GDR-limpiador', 12);
    final higher = await record('GDR-limpiador', 15);

    expect(lower.isNewRecord, isFalse);
    expect(lower.best, 12);
    expect(same.isNewRecord, isFalse);
    expect(higher.isNewRecord, isTrue);
    expect(scores.scores['GDR-limpiador'], 15);
  });

  test('una partida en cero no es récord ni se guarda', () async {
    final result = await record('GDR-limpiador', 0);

    expect(result.isNewRecord, isFalse);
    expect(result.best, 0);
    expect(scores.scores, isEmpty);
  });

  test('si el teléfono no lo guarda, el error llega a quien llama', () async {
    scores.failSaving = true;

    await expectLater(
      record('GDR-limpiador', 12),
      throwsA(isA<ServerFailure>()),
    );
  });
}
