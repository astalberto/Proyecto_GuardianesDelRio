import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/domain/usecases/informative_progress_usecases.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_session.dart';

class _MockEvents extends Mock implements ProgressEventRepository {}

final _processed = EventResult(
  status: EventStatus.processed,
  pointsAwarded: 5,
  totalPoints: 5,
  level: 1,
);

void main() {
  var now = DateTime(2026, 12, 3, 9);
  late _MockEvents events;

  setUpAll(() {
    registerFallbackValue(
      ProgressEvent.create(
        uid: 'x',
        type: ProgressEventType.lessonCompleted,
        refId: 'x',
        clientCreatedAt: now,
      ),
    );
  });

  setUp(() {
    now = DateTime(2026, 12, 3, 9);
    events = _MockEvents();
    when(() => events.submit(any())).thenAnswer((_) async => _processed);
  });

  List<ProgressEvent> submitted() =>
      verify(() => events.submit(captureAny())).captured.cast<ProgressEvent>();

  group('RecordDailyVisitUseCase', () {
    test('emite daily_login del día y no lo repite el mismo día', () async {
      final record = RecordDailyVisitUseCase(
        events,
        const FakeSession(),
        clock: () => now,
      );

      expect(await record(), _processed);
      now = DateTime(2026, 12, 3, 20);
      expect(await record(), isNull);
      now = DateTime(2026, 12, 4, 8);
      await record();

      expect(submitted().map((event) => event.id), [
        'u1_app_daily_login_20261203',
        'u1_app_daily_login_20261204',
      ]);
    });

    test(
      'si el envío falla, devuelve el Failure y lo reintenta la próxima vez',
      () async {
        final record = RecordDailyVisitUseCase(
          events,
          const FakeSession(),
          clock: () => now,
        );
        when(() => events.submit(any()))
            .thenThrow(const ValidationFailure('invalid_event'));

        await expectLater(record(), throwsA(isA<ValidationFailure>()));
        when(() => events.submit(any())).thenAnswer((_) async => _processed);
        expect(await record(), _processed);
      },
    );
  });

  group('RecordContentViewUseCase', () {
    test(
      'emite content_viewed con su contentType una vez por contenido',
      () async {
        final record = RecordContentViewUseCase(
          events,
          const FakeSession(),
          clock: () => now,
        );

        await record(
          contentId: 'A1',
          type: ViewedContentType.riverStory,
          highPriority: true,
        );
        final again = await record(
          contentId: 'A1',
          type: ViewedContentType.riverStory,
          highPriority: true,
        );
        await record(
          contentId: 'eco-zamora',
          type: ViewedContentType.ecoReport,
          highPriority: true,
        );

        expect(again, isNull);
        final sent = submitted();
        expect(sent.map((event) => event.id), [
          'u1_A1_content_viewed',
          'u1_eco-zamora_content_viewed',
        ]);
        expect(sent.last.payload, {'contentType': 'eco_report'});
      },
    );

    test('el contenido sin prioridad alta no emite nada', () async {
      final result =
          await RecordContentViewUseCase(events, const FakeSession())(
            contentId: 'A2',
            type: ViewedContentType.riverStory,
            highPriority: false,
          );

      expect(result, isNull);
      verifyNever(() => events.submit(any()));
    });
  });
}
