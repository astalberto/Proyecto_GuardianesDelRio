import '../../domain/events/event_result.dart';
import '../local/event_queue.dart';
import 'api_client.dart';

/// `POST /events` y `POST /progress/refresh` (API_CONTRACTS.md §3.4 y §4).
/// Lanza [ApiException].
final class ProgressApi {
  const ProgressApi(this._client);

  final ApiClient _client;

  Future<EventResult> submit(QueuedEvent event) async =>
      eventResultFromJson(await _client.post('/events', body: event.toBody()));

  /// Pide al backend recalcular `progress/{uid}` con la hora actual: las
  /// misiones diarias y semanales cambian de vigencia.
  Future<void> refresh() => _client.post('/progress/refresh');
}

EventResult eventResultFromJson(Map<String, dynamic> json) => EventResult(
  status: switch (json['status']) {
    'duplicate' => EventStatus.duplicate,
    _ => EventStatus.processed,
  },
  pointsAwarded: (json['pointsAwarded'] as num).toInt(),
  totalPoints: (json['totalPoints'] as num).toInt(),
  level: (json['level'] as num).toInt(),
  newBadgeIds: (json['newBadges'] as List? ?? const []).cast<String>(),
  completedMissionIds: (json['completedMissions'] as List? ?? const [])
      .cast<String>(),
);
