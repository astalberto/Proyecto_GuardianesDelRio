import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/features/games/data/datasources/best_score_local_source.dart';
import 'package:guardianes_del_rio/features/games/data/repositories/best_score_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/fake_session.dart';

void main() {
  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  BestScoreRepositoryImpl repositoryFor(String uid) => BestScoreRepositoryImpl(
    BestScoreLocalSource(preferences),
    FakeSession(uid: uid),
  );

  test('guarda y lee el récord de la cuenta', () async {
    final scores = repositoryFor('u1');

    expect(await scores.bestScore('GDR-limpiador'), isNull);
    await scores.saveBestScore('GDR-limpiador', 14);

    expect(await scores.bestScore('GDR-limpiador'), 14);
    expect(preferences.getInt('best_score.u1.GDR-limpiador'), 14);
  });

  test('en un teléfono compartido cada cuenta tiene su récord', () async {
    await repositoryFor('u1').saveBestScore('GDR-limpiador', 14);

    expect(await repositoryFor('u2').bestScore('GDR-limpiador'), isNull);
  });
}
