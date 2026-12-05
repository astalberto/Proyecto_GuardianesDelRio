import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/level_up_tracker.dart';

void main() {
  test('la primera lectura solo anota el nivel de partida', () {
    final tracker = LevelUpTracker();

    expect(tracker.observe(uid: 'u1', level: 4), isNull);
  });

  test('celebra al subir, y solo una vez por nivel', () {
    final tracker = LevelUpTracker()..observe(uid: 'u1', level: 1);

    expect(tracker.observe(uid: 'u1', level: 2), 2);
    expect(tracker.observe(uid: 'u1', level: 2), isNull);
  });

  test('si sube dos niveles de una vez, celebra el último', () {
    final tracker = LevelUpTracker()..observe(uid: 'u1', level: 1);

    expect(tracker.observe(uid: 'u1', level: 3), 3);
  });

  test('bajar no se celebra', () {
    final tracker = LevelUpTracker()..observe(uid: 'u1', level: 3);

    expect(tracker.observe(uid: 'u1', level: 2), isNull);
    expect(tracker.observe(uid: 'u1', level: 3), 3);
  });

  test('otra cuenta empieza de cero aunque tenga un nivel más alto', () {
    final tracker = LevelUpTracker()..observe(uid: 'u1', level: 1);

    expect(tracker.observe(uid: 'u2', level: 5), isNull);
    expect(tracker.observe(uid: 'u2', level: 6), 6);
  });
}
