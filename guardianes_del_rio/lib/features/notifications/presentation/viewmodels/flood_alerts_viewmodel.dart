import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/zone.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/flood_alert_settings.dart';
import '../../notifications_providers.dart';

/// Aviso que la pantalla muestra después de tocar un botón.
enum FloodAlertsNotice { permissionDenied, failed }

final class FloodAlertsState {
  const FloodAlertsState({
    required this.settings,
    this.busy = false,
    this.notice,
  });

  final FloodAlertSettings settings;
  final bool busy;
  final FloodAlertsNotice? notice;
}

/// ViewModel de los avisos de crecida: si llegan al teléfono, de qué zona y
/// cómo activarlos (ADR-0031 y ADR-0036).
class FloodAlertsViewModel extends AsyncNotifier<FloodAlertsState> {
  @override
  Future<FloodAlertsState> build() async => FloodAlertsState(
    settings: await ref.watch(getFloodAlertSettingsUseCaseProvider)(),
  );

  Future<void> setEnabled(bool enabled) async {
    final current = state.value;
    if (current == null || current.busy) return;
    final zone = current.settings.zone;
    state = AsyncData(FloodAlertsState(settings: current.settings, busy: true));
    try {
      final result = await ref.read(setFloodAlertsEnabledUseCaseProvider)(
        enabled: enabled,
      );
      state = AsyncData(switch (result) {
        AlertSubscriptionResult.enabled => FloodAlertsState(
          settings: FloodAlertSettings(
            supported: true,
            enabled: true,
            zone: zone,
          ),
        ),
        AlertSubscriptionResult.disabled => FloodAlertsState(
          settings: FloodAlertSettings(
            supported: true,
            enabled: false,
            zone: zone,
          ),
        ),
        AlertSubscriptionResult.permissionDenied => FloodAlertsState(
          settings: FloodAlertSettings(
            supported: true,
            enabled: false,
            zone: zone,
          ),
          notice: FloodAlertsNotice.permissionDenied,
        ),
        AlertSubscriptionResult.unavailable => FloodAlertsState(
          settings: FloodAlertSettings(
            supported: false,
            enabled: false,
            zone: zone,
          ),
        ),
      });
    } on Failure {
      state = AsyncData(
        FloodAlertsState(
          settings: current.settings,
          notice: FloodAlertsNotice.failed,
        ),
      );
    }
  }

  /// Cambia la zona (`null` = toda Loja). Si falla, se queda la de antes.
  Future<void> setZone(Zone? zone) async {
    final current = state.value;
    if (current == null || current.busy || current.settings.zone == zone) {
      return;
    }
    final settings = current.settings;
    state = AsyncData(FloodAlertsState(settings: settings, busy: true));
    try {
      await ref.read(setFloodAlertZoneUseCaseProvider)(zone);
      state = AsyncData(
        FloodAlertsState(
          settings: FloodAlertSettings(
            supported: settings.supported,
            enabled: settings.enabled,
            zone: zone,
          ),
        ),
      );
    } on Failure {
      state = AsyncData(
        FloodAlertsState(settings: settings, notice: FloodAlertsNotice.failed),
      );
    }
  }
}

final floodAlertsViewModelProvider =
    AsyncNotifierProvider.autoDispose<FloodAlertsViewModel, FloodAlertsState>(
      FloodAlertsViewModel.new,
    );
