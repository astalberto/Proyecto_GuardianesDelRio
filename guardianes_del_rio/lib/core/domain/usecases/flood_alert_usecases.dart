import 'dart:async';

import '../entities/flood_alert.dart';
import '../repositories/flood_alert_repository.dart';
import '../repositories/river_repository.dart';

/// Cuántos días atrás se muestran las alertas.
const recentAlertsWindow = Duration(days: 7);

/// Programa [callback] dentro de [delay]; las pruebas lo reemplazan.
typedef ScheduleTimer = Timer Function(
  Duration delay,
  void Function() callback,
);

/// Alertas de crecida de los últimos 7 días, la más nueva primero, con los
/// nombres de sus sectores y si siguen vigentes.
///
/// Vuelve a emitir cuando vence una alerta vigente, aunque Firestore no
/// cambie: así el aviso de Inicio y el resaltado del mapa se apagan a tiempo.
final class WatchRecentFloodAlertsUseCase {
  WatchRecentFloodAlertsUseCase(
    this._alerts,
    this._rivers, {
    DateTime Function()? now,
    ScheduleTimer? timer,
  }) : _now = now ?? DateTime.now,
       _timer = timer ?? Timer.new;

  final FloodAlertRepository _alerts;
  final RiverRepository _rivers;
  final DateTime Function() _now;
  final ScheduleTimer _timer;

  Stream<List<FloodAlert>> call() {
    late final StreamController<List<FloodAlert>> controller;
    StreamSubscription<List<FloodAlert>>? source;
    Timer? expiry;
    var cancelled = false;
    var names = const <String, String>{};
    var latest = const <FloodAlert>[];

    void emit() {
      expiry?.cancel();
      if (cancelled) return;
      final now = _now();
      controller.add([
        for (final alert in latest)
          alert.annotated([
            for (final id in alert.sectorIds) names[id] ?? id,
          ], now),
      ]);
      DateTime? next;
      for (final alert in latest) {
        final at = alert.expiresAt;
        if (at.isAfter(now) && (next == null || at.isBefore(next))) next = at;
      }
      if (next != null) expiry = _timer(next.difference(now), emit);
    }

    controller = StreamController<List<FloodAlert>>(
      onListen: () async {
        names = await _sectorNames();
        if (cancelled) return;
        source = _alerts
            .watchSince(_now().subtract(recentAlertsWindow))
            .listen(
              (alerts) {
                latest = [...alerts]
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
                emit();
              },
              onError: controller.addError,
              onDone: controller.close,
            );
      },
      onCancel: () {
        cancelled = true;
        expiry?.cancel();
        return source?.cancel();
      },
    );
    return controller.stream;
  }

  /// Sin los nombres, la alerta se muestra igual con los IDs.
  Future<Map<String, String>> _sectorNames() async {
    try {
      return {
        for (final sector in await _rivers.getSectors())
          sector.id: sector.shortName,
      };
    } on Object {
      return const {};
    }
  }
}

/// Los sectores que cubre alguna alerta vigente: el mapa los resalta con el
/// filtro "Inundación" (ADR-0037).
Set<String> activeFloodSectorIds(List<FloodAlert> alerts) => {
  for (final alert in alerts)
    if (alert.active) ...alert.sectorIds,
};
