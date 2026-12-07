import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/bridge_play.dart';
import '../../domain/entities/classify_play.dart';
import '../../domain/entities/crossword_play.dart';
import '../../domain/entities/drain_play.dart';
import '../../domain/entities/estimate_play.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/grid_cell.dart';
import '../../domain/entities/river_cleaner_play.dart';
import '../../domain/entities/riverbank_play.dart';
import '../../domain/entities/word_search_play.dart';
import '../../games_providers.dart';

// Un ViewModel por mecánica. Cada uno guarda la partida (las clases `…Play`
// del dominio, donde vive la lógica) y devuelve el resultado de cada jugada
// para que la pantalla lo cuente. El argumento es la configuración de la
// actividad: la misma instancia mientras el contenido no se recargue.

class WordSearchViewModel extends Notifier<WordSearchPlay> {
  WordSearchViewModel(this.config);

  final WordSearchConfig config;

  @override
  WordSearchPlay build() => WordSearchPlay.start(config);

  WordSearchMove select(GridCell start, GridCell end) {
    final move = state.select(start, end);
    state = move.play;
    return move;
  }
}

final wordSearchViewModelProvider = NotifierProvider.autoDispose
    .family<WordSearchViewModel, WordSearchPlay, WordSearchConfig>(
      WordSearchViewModel.new,
    );

class CrosswordViewModel extends Notifier<CrosswordPlay> {
  CrosswordViewModel(this.config);

  final CrosswordConfig config;

  @override
  CrosswordPlay build() => CrosswordPlay.start(config);

  CrosswordAnswerResult answer(int entryIndex, String text) {
    final (play, result) = state.answer(entryIndex, text);
    state = play;
    return result;
  }
}

final crosswordViewModelProvider = NotifierProvider.autoDispose
    .family<CrosswordViewModel, CrosswordPlay, CrosswordConfig>(
      CrosswordViewModel.new,
    );

class ClassifyViewModel extends Notifier<ClassifyPlay> {
  ClassifyViewModel(this.config);

  final ClassifyConfig config;

  @override
  ClassifyPlay build() => ClassifyPlay.start(config);

  ClassifyResult choose(String categoryId) {
    final (play, result) = state.choose(categoryId);
    state = play;
    return result;
  }

  void next() => state = state.next();
}

final classifyViewModelProvider = NotifierProvider.autoDispose
    .family<ClassifyViewModel, ClassifyPlay, ClassifyConfig>(
      ClassifyViewModel.new,
    );

class EstimateViewModel extends Notifier<EstimatePlay> {
  EstimateViewModel(this.config);

  final EstimateConfig config;

  @override
  EstimatePlay build() => EstimatePlay.start(config);

  Closeness check(double value) {
    final (play, closeness) = state.check(value);
    state = play;
    return closeness;
  }

  void next() => state = state.next();
}

final estimateViewModelProvider = NotifierProvider.autoDispose
    .family<EstimateViewModel, EstimatePlay, EstimateConfig>(
      EstimateViewModel.new,
    );

class RiverCleanerViewModel extends Notifier<RiverCleanerPlay> {
  RiverCleanerViewModel(this.config);

  final RiverCleanerConfig config;

  @override
  RiverCleanerPlay build() => RiverCleanerPlay.start(config);

  /// Empieza una partida nueva en [mode] (o la reinicia).
  void start(CleanerMode mode) =>
      state = RiverCleanerPlay.start(config, mode: mode);

  CleanerTapResult tap(int slot) {
    final (play, result) = state.tap(slot);
    state = play;
    return result;
  }

  void tick(Duration elapsed) => state = state.tick(elapsed);
}

final riverCleanerViewModelProvider = NotifierProvider.autoDispose
    .family<RiverCleanerViewModel, RiverCleanerPlay, RiverCleanerConfig>(
      RiverCleanerViewModel.new,
    );

class BridgeViewModel extends Notifier<BridgePlay> {
  BridgeViewModel(this.config);

  final BridgeConfig config;

  @override
  BridgePlay build() => BridgePlay.start(config);

  /// Empieza una partida nueva en [mode] (o la reinicia).
  void start(BridgeMode mode) => state = BridgePlay.start(config, mode: mode);

  BridgeTapResult tap(int index) {
    final (play, result) = state.tap(index);
    state = play;
    return result;
  }

  void tick(Duration elapsed) => state = state.tick(elapsed);
}

final bridgeViewModelProvider = NotifierProvider.autoDispose
    .family<BridgeViewModel, BridgePlay, BridgeConfig>(BridgeViewModel.new);

class DrainViewModel extends Notifier<DrainPlay> {
  DrainViewModel(this.config);

  final DrainConfig config;

  @override
  DrainPlay build() => DrainPlay.start(config);

  void start(DrainMode mode) => state = DrainPlay.start(config, mode: mode);

  DrainOutcome? choose(String categoryId) {
    final (play, outcome) = state.choose(categoryId);
    state = play;
    return outcome;
  }

  void tick(Duration elapsed) => state = state.tick(elapsed);

  void next() => state = state.next();
}

final drainViewModelProvider = NotifierProvider.autoDispose
    .family<DrainViewModel, DrainPlay, DrainConfig>(DrainViewModel.new);

class RiverbankViewModel extends Notifier<RiverbankPlay> {
  RiverbankViewModel(this.config);

  final RiverbankConfig config;

  @override
  RiverbankPlay build() => RiverbankPlay.start(config);

  RiverbankResult choose(int choiceIndex) {
    final (play, result) = state.choose(choiceIndex);
    state = play;
    return result;
  }

  void next() => state = state.next();
}

final riverbankViewModelProvider = NotifierProvider.autoDispose
    .family<RiverbankViewModel, RiverbankPlay, RiverbankConfig>(
      RiverbankViewModel.new,
    );

/// Récord del contrarreloj de una actividad, guardado en el teléfono
/// (ADR-0028). `null` si todavía no hay.
class CleanerRecordViewModel extends AsyncNotifier<int?> {
  CleanerRecordViewModel(this.activityId);

  final String activityId;

  @override
  Future<int?> build() => ref.watch(getBestScoreUseCaseProvider)(activityId);

  /// Guarda [score] si es récord y dice si lo fue. Si no se pudo guardar, la
  /// partida sigue valiendo: solo se pierde el récord.
  Future<bool> submit(int score) async {
    try {
      final result = await ref.read(recordScoreUseCaseProvider)(
        activityId,
        score,
      );
      if (ref.mounted && result.isNewRecord) state = AsyncData(result.best);
      return result.isNewRecord;
    } on Failure {
      return false;
    }
  }
}

final cleanerRecordViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<CleanerRecordViewModel, int?, String>(CleanerRecordViewModel.new);

/// Vuelve a empezar la mecánica de [config] (botón "Jugar otra vez").
void restartGamePlay(WidgetRef ref, GameConfig config) => switch (config) {
  WordSearchConfig() => ref.invalidate(wordSearchViewModelProvider(config)),
  CrosswordConfig() => ref.invalidate(crosswordViewModelProvider(config)),
  ClassifyConfig() => ref.invalidate(classifyViewModelProvider(config)),
  EstimateConfig() => ref.invalidate(estimateViewModelProvider(config)),
  RiverCleanerConfig() => ref.invalidate(riverCleanerViewModelProvider(config)),
  BridgeConfig() => ref.invalidate(bridgeViewModelProvider(config)),
  DrainConfig() => ref.invalidate(drainViewModelProvider(config)),
  RiverbankConfig() => ref.invalidate(riverbankViewModelProvider(config)),
  TriviaConfig() => null,
};
