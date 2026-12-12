import 'dart:async';

import '../../../../core/error/failure.dart';
import '../../domain/entities/river_flow.dart';
import '../../domain/repositories/river_flow_repository.dart';
import '../datasources/river_flow_firestore_datasource.dart';

/// El caudal que guarda el backend en `riverFlows/` (modo servidor, ADR-0039).
final class FirestoreRiverFlowRepository implements RiverFlowRepository {
  const FirestoreRiverFlowRepository(this._source);

  final RiverFlowFirestoreDataSource _source;

  @override
  Stream<List<ReachForecast>> watchForecasts() => _source
      .watchAll()
      .map((reaches) => [for (final reach in reaches) _toForecast(reach)])
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (error, stackTrace, sink) => sink.addError(
            error is Failure ? error : NetworkFailure('$error'),
            stackTrace,
          ),
        ),
      );

  static ReachForecast _toForecast(ServerRiverFlow reach) => ReachForecast(
    id: reach.id,
    riverId: reach.riverId,
    label: reach.label,
    sectorIds: reach.sectorIds,
    points: [
      for (final (index, at) in reach.times.indexed)
        FlowPoint(at, reach.flows[index]),
    ],
    watchFlow: reach.watch,
    warningFlow: reach.warning,
    updatedAt: reach.updatedAt,
  );
}
