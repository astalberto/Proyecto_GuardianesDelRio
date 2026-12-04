import 'dart:async';

import '../../../../core/error/failure.dart';
import '../../domain/entities/flood_alert.dart';
import '../../domain/repositories/flood_alert_repository.dart';
import '../datasources/flood_alert_firestore_datasource.dart';

/// Alertas de crecida desde Firestore. Un nivel desconocido se salta.
final class FirestoreFloodAlertRepository implements FloodAlertRepository {
  const FirestoreFloodAlertRepository(this._source);

  final FloodAlertFirestoreDataSource _source;

  @override
  Stream<List<FloodAlert>> watchSince(DateTime since) => _source
      .watchSince(since)
      .map((alerts) => [for (final alert in alerts) ?_toAlert(alert)])
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (error, stackTrace, sink) => sink.addError(
            error is Failure ? error : NetworkFailure('$error'),
            stackTrace,
          ),
        ),
      );

  static FloodAlert? _toAlert(ServerFloodAlert alert) {
    final level = switch (alert.level) {
      'watch' => FloodLevel.watch,
      'warning' => FloodLevel.warning,
      _ => null,
    };
    if (level == null) return null;
    return FloodAlert(
      id: alert.id,
      riverId: alert.riverId,
      label: alert.label,
      level: level,
      peakFlow: alert.peakFlow,
      peakAt: alert.peakAt,
      createdAt: alert.createdAt,
      expiresAt: alert.expiresAt,
      sectorIds: alert.sectorIds,
    );
  }
}

/// Sin Firebase (web de desarrollo, pruebas): no hay alertas que leer.
final class EmptyFloodAlertRepository implements FloodAlertRepository {
  const EmptyFloodAlertRepository();

  @override
  Stream<List<FloodAlert>> watchSince(DateTime since) => Stream.value(const []);
}
