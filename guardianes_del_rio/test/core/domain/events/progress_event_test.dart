import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';

void main() {
  final morning = DateTime(2026, 11, 14, 10, 33);
  final evening = DateTime(2026, 11, 14, 22, 5);

  group('ProgressEvent.create', () {
    test('lesson_completed: ID sin fecha, puntúa una vez en la vida', () {
      final event = ProgressEvent.create(
        uid: 'u123',
        type: ProgressEventType.lessonCompleted,
        refId: 'leccion-malacatos-1',
        clientCreatedAt: morning,
      );

      expect(event.id, 'u123_leccion-malacatos-1_lesson_completed');
      expect(event.type.wireName, 'lesson_completed');
      expect(event.payload, isEmpty);
    });

    test('eventos diarios llevan _yyyymmdd y repiten ID el mismo día', () {
      ProgressEvent quizAt(DateTime moment) => ProgressEvent.create(
        uid: 'u123',
        type: ProgressEventType.quizCompleted,
        refId: 'leccion-malacatos-1',
        payload: const {'answers': []},
        clientCreatedAt: moment,
      );

      expect(
        quizAt(morning).id,
        'u123_leccion-malacatos-1_quiz_completed_20261114',
      );
      expect(quizAt(evening).id, quizAt(morning).id);
      expect(quizAt(DateTime(2026, 11, 15, 0, 1)).id, endsWith('_20261115'));
    });

    test('rechaza tipos que solo emite el backend', () {
      expect(
        () => ProgressEvent.create(
          uid: 'u123',
          type: ProgressEventType.missionCompleted,
          refId: 'daily_20261114',
          clientCreatedAt: morning,
        ),
        throwsArgumentError,
      );
    });

    test('rechaza segmentos vacíos o con "/"', () {
      for (final (uid, refId) in [('', 'x'), ('u1', ''), ('u1', 'a/b')]) {
        expect(
          () => ProgressEvent.buildId(
            uid: uid,
            type: ProgressEventType.gameCompleted,
            refId: refId,
            date: morning,
          ),
          throwsArgumentError,
          reason: 'uid="$uid" refId="$refId"',
        );
      }
    });

    test('el payload no se puede modificar después de crear el evento', () {
      final event = ProgressEvent.create(
        uid: 'u123',
        type: ProgressEventType.questionAnswered,
        refId: 'q-sauce',
        payload: {'selectedIndex': 0},
        clientCreatedAt: morning,
      );

      expect(() => event.payload['selectedIndex'] = 2, throwsUnsupportedError);
    });
  });

  group('game_completed por actividad', () {
    ProgressEvent completed(String activityId, {DateTime? at}) =>
        ProgressEvent.gameActivityCompleted(
          uid: 'u123',
          gameId: 'A5',
          activityId: activityId,
          payload: const {'resultRaw': <String, Object?>{}},
          clientCreatedAt: at ?? morning,
        );

    test('el ID lleva el juego y la actividad', () {
      final event = completed('A5-wordsearch');

      expect(event.refId, 'A5-wordsearch');
      expect(event.id, 'u123_A5-wordsearch_game_completed_20261114');
      expect(event.type, ProgressEventType.gameCompleted);
    });

    test('dos actividades del mismo juego no chocan', () {
      expect(completed('A5-wordsearch').id, isNot(completed('A5-joke').id));
    });

    test('la misma actividad en dos juegos tampoco', () {
      expect(
        ProgressEvent.gameActivityRefId(gameId: 'A5', activityId: 'quiz'),
        isNot(
          ProgressEvent.gameActivityRefId(gameId: 'C7', activityId: 'quiz'),
        ),
      );
    });

    test('no repite el prefijo del juego', () {
      expect(
        ProgressEvent.gameActivityRefId(gameId: 'A5', activityId: 'wordsearch'),
        'A5-wordsearch',
      );
      expect(
        ProgressEvent.gameActivityRefId(
          gameId: 'A5',
          activityId: 'A5-wordsearch',
        ),
        'A5-wordsearch',
      );
    });

    test('repetir la actividad el mismo día da el mismo ID', () {
      expect(
        completed('A5-maze', at: evening).id,
        completed('A5-maze', at: morning).id,
      );
      expect(
        completed('A5-maze', at: DateTime(2026, 11, 15)).id,
        endsWith('_20261115'),
      );
    });

    test('rechaza juego o actividad vacíos o con "/"', () {
      for (final (gameId, activityId) in [
        ('', 'A5-maze'),
        ('A5', ''),
        ('A/5', 'maze'),
        ('A5', 'a/b'),
      ]) {
        expect(
          () => ProgressEvent.gameActivityRefId(
            gameId: gameId,
            activityId: activityId,
          ),
          throwsArgumentError,
          reason: 'gameId="$gameId" activityId="$activityId"',
        );
      }
    });

    test('no se puede emitir por juego completo', () {
      expect(
        () => ProgressEvent.create(
          uid: 'u123',
          type: ProgressEventType.gameCompleted,
          refId: 'A5',
          clientCreatedAt: morning,
        ),
        throwsArgumentError,
      );
    });
  });
}
