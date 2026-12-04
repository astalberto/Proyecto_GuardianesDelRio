import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/flood_alert.dart';
import '../../notifications_providers.dart';

/// Aviso que la pantalla muestra después de tocar el botón.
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

/// ViewModel de los avisos de crecida: si llegan al teléfono y cómo
/// activarlos (ADR-0031).
class FloodAlertsViewModel extends AsyncNotifier<FloodAlertsState> {
  @override
  Future<FloodAlertsState> build() async => FloodAlertsState(
    settings: await ref.watch(getFloodAlertSettingsUseCaseProvider)(),
  );

  Future<void> setEnabled(bool enabled) async {
    final current = state.value;
    if (current == null || current.busy) return;
    state = AsyncData(FloodAlertsState(settings: current.settings, busy: true));
    try {
      final result = await ref.read(setFloodAlertsEnabledUseCaseProvider)(
        enabled: enabled,
      );
      state = AsyncData(switch (result) {
        AlertSubscriptionResult.enabled => const FloodAlertsState(
          settings: FloodAlertSettings(supported: true, enabled: true),
        ),
        AlertSubscriptionResult.disabled => const FloodAlertsState(
          settings: FloodAlertSettings(supported: true, enabled: false),
        ),
        AlertSubscriptionResult.permissionDenied => const FloodAlertsState(
          settings: FloodAlertSettings(supported: true, enabled: false),
          notice: FloodAlertsNotice.permissionDenied,
        ),
        AlertSubscriptionResult.unavailable => const FloodAlertsState(
          settings: FloodAlertSettings(supported: false, enabled: false),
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
}

final floodAlertsViewModelProvider =
    AsyncNotifierProvider.autoDispose<FloodAlertsViewModel, FloodAlertsState>(
      FloodAlertsViewModel.new,
    );

/// Alertas de crecida de los últimos 7 días, en vivo.
class RecentFloodAlertsViewModel extends StreamNotifier<List<FloodAlert>> {
  @override
  Stream<List<FloodAlert>> build() =>
      ref.watch(watchRecentFloodAlertsUseCaseProvider)();
}

final recentFloodAlertsViewModelProvider =
    StreamNotifierProvider.autoDispose<
      RecentFloodAlertsViewModel,
      List<FloodAlert>
    >(RecentFloodAlertsViewModel.new);
