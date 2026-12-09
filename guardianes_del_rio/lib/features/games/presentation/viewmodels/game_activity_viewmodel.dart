import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/events/event_result.dart';
import '../../../../core/domain/events/reward_summary.dart';
import '../../../../core/error/failure.dart';
import '../../domain/usecases/game_activity_usecases.dart';
import '../../games_providers.dart';

/// Cómo terminó la partida, según el backend.
final class GameOutcome {
  const GameOutcome({required this.rewards, required EventStatus this.status});

  /// El servidor rechazó `game_completed` (422): la partida terminó, pero no
  /// se registró ni sumó. Reintentar enviaría el mismo evento.
  const GameOutcome.rejected()
    : rewards = const RewardSummary.empty(),
      status = null;

  final RewardSummary rewards;

  /// `null` si el servidor rechazó el evento.
  final EventStatus? status;

  bool get pending => status == EventStatus.pending;
  bool get rejected => status == null;
}

final class GameActivityState {
  const GameActivityState({
    required this.content,
    this.outcome,
    this.saving = false,
    this.saveFailed = false,
  });

  final GameActivityContent content;

  /// `null` mientras se juega.
  final GameOutcome? outcome;

  /// Se está enviando `game_completed`.
  final bool saving;

  /// El último envío falló: la partida quedó terminada pero sin guardar.
  final bool saveFailed;

  bool get isFinished => outcome != null;

  GameActivityState copyWith({
    GameOutcome? outcome,
    bool? saving,
    bool? saveFailed,
    bool clearOutcome = false,
  }) => GameActivityState(
    content: content,
    outcome: clearOutcome ? null : outcome ?? this.outcome,
    saving: saving ?? this.saving,
    saveFailed: saveFailed ?? this.saveFailed,
  );
}

/// ViewModel de un minijuego: carga la actividad y, al ganar, registra
/// `game_completed`. La mecánica de cada juego tiene su propio ViewModel
/// (`game_play_viewmodels.dart`).
class GameActivityViewModel extends AsyncNotifier<GameActivityState> {
  GameActivityViewModel(this.activityId);

  final String activityId;

  @override
  Future<GameActivityState> build() async => GameActivityState(
    content: await ref.watch(getGameActivityUseCaseProvider)(activityId),
  );

  /// Guarda el final de la partida. Devuelve `false` si no se pudo enviar y
  /// vale la pena reintentar (la pantalla lo ofrece). Si el servidor la
  /// rechaza (422), la partida termina igual, sin Gotas XP.
  Future<bool> complete() async {
    final ready = state.value;
    if (ready == null || ready.isFinished || ready.saving) {
      return ready?.isFinished ?? false;
    }
    state = AsyncData(ready.copyWith(saving: true, saveFailed: false));
    try {
      final result = await ref.read(completeGameActivityUseCaseProvider)(
        ready.content,
      );
      if (!ref.mounted) return false;
      state = AsyncData(
        ready.copyWith(
          saving: false,
          saveFailed: false,
          outcome: GameOutcome(
            rewards: const RewardSummary.empty().addEvent(result),
            status: result.status,
          ),
        ),
      );
      return true;
    } on ValidationFailure {
      if (!ref.mounted) return false;
      state = AsyncData(
        ready.copyWith(
          saving: false,
          saveFailed: false,
          outcome: const GameOutcome.rejected(),
        ),
      );
      return true;
    } on Failure {
      if (!ref.mounted) return false;
      state = AsyncData(ready.copyWith(saving: false, saveFailed: true));
      return false;
    }
  }

  /// Otra partida de la misma actividad. Hoy ya no suma (ID diario), y la
  /// pantalla lo explica al terminar.
  void playAgain() {
    final ready = state.value;
    if (ready == null) return;
    state = AsyncData(ready.copyWith(clearOutcome: true, saveFailed: false));
  }
}

final gameActivityViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<GameActivityViewModel, GameActivityState, String>(
      GameActivityViewModel.new,
    );
