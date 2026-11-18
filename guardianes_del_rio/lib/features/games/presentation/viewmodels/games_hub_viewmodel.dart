import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/zone.dart';
import '../../domain/entities/game.dart';
import '../../games_providers.dart';

/// Juegos de una zona: una sección de la Zona de juegos.
final class GameSection {
  GameSection({required this.zone, required List<Game> games})
    : games = List.unmodifiable(games);

  /// `null` para los juegos que no pertenecen a una zona.
  final Zone? zone;
  final List<Game> games;
}

/// ViewModel de la Zona de juegos: los juegos agrupados por zona en el orden
/// del recorrido del río (Sur → Centro → Norte), sin secciones vacías. Los
/// juegos sin zona van al final.
class GamesHubViewModel extends AsyncNotifier<List<GameSection>> {
  @override
  Future<List<GameSection>> build() async {
    final games = await ref.watch(getGamesUseCaseProvider)();
    return [
      for (final zone in <Zone?>[...Zone.values, null])
        if (_gamesIn(zone, games) case final zoneGames
            when zoneGames.isNotEmpty)
          GameSection(zone: zone, games: zoneGames),
    ];
  }

  static List<Game> _gamesIn(Zone? zone, List<Game> games) => [
    for (final game in games)
      if (game.zone == zone) game,
  ];
}

final gamesHubViewModelProvider =
    AsyncNotifierProvider.autoDispose<GamesHubViewModel, List<GameSection>>(
      GamesHubViewModel.new,
    );
