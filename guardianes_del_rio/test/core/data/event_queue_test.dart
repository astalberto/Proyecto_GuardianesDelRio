import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/local/event_queue.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:shared_preferences/shared_preferences.dart';

QueuedEvent _quiz(String uid, {String lesson = 'leccion-a'}) => QueuedEvent.of(
  ProgressEvent.create(
    uid: uid,
    type: ProgressEventType.quizCompleted,
    refId: lesson,
    payload: {
      'answers': [
        {'questionId': 'p1', 'selectedIndex': 2},
      ],
    },
    clientCreatedAt: DateTime(2026, 11, 18, 10),
  ),
);

void main() {
  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  test('cada usuario tiene su propia cola (D6)', () async {
    final queue = EventQueue(preferences);

    await queue.add(_quiz('u1'));
    await queue.add(_quiz('u2'));

    expect([for (final event in queue.pending('u1')) event.uid], ['u1']);
    expect([for (final event in queue.pending('u2')) event.uid], ['u2']);
  });

  test('el mismo evento no se encola dos veces', () async {
    final queue = EventQueue(preferences);

    await queue.add(_quiz('u1'));
    await queue.add(_quiz('u1'));
    await queue.add(_quiz('u1', lesson: 'leccion-b'));

    expect(queue.pending('u1'), hasLength(2));
  });

  test('sobrevive a cerrar la app y se vacía al enviarse', () async {
    await EventQueue(preferences).add(_quiz('u1'));

    final reopened = EventQueue(preferences);
    final event = reopened.pending('u1').single;
    expect(event.toBody(), {
      'id': 'u1_leccion-a_quiz_completed_20261118',
      'type': 'quiz_completed',
      'refId': 'leccion-a',
      'payload': {
        'answers': [
          {'questionId': 'p1', 'selectedIndex': 2},
        ],
      },
      'clientCreatedAt': DateTime(2026, 11, 18, 10).toUtc().toIso8601String(),
    });

    await reopened.remove('u1', event.id);
    expect(EventQueue(preferences).pending('u1'), isEmpty);
  });

  test('una cola ilegible no traba la app', () async {
    SharedPreferences.setMockInitialValues({'event_queue_v1_u1': '{roto'});
    final queue = EventQueue(await SharedPreferences.getInstance());

    expect(queue.pending('u1'), isEmpty);
    await queue.add(_quiz('u1'));
    expect(queue.pending('u1'), hasLength(1));
  });
}
