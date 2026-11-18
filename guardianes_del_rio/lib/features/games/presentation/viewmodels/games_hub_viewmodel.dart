import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/zone.dart';
import '../../domain/entities/game.dart';
import '../../games_providers.dart';

/// Actividades de una zona: una sección de la Zona de juegos.
final class GameSection {
  GameSection({required this.zone, required List<GameActivity> activities})
    : activities = List.unmodifiable(activities);

  final Zone zone;
  final List<GameActivity> activities;

  List<GameActivity> get playable => [
    for (final activity in activities)
      if (activity.isPlayable) activity,
  ];

  List<GameActivity> get comingSoon => [
    for (final activity in activities)
      if (!activity.isPlayable) activity,
  ];
}

/// ViewModel de la Zona de juegos: las actividades por zona, en el orden del
/// recorrido del río (Sur → Centro → Norte) y sin secciones vacías.
class GamesHubViewModel extends AsyncNotifier<List<GameSection>> {
  @override
  Future<List<GameSection>> build() async {
    final games = await ref.watch(getGamesUseCaseProvider)();
    return [
      for (final zone in Zone.values)
        if (_activitiesIn(zone, games) case final activities
            when activities.isNotEmpty)
          GameSection(zone: zone, activities: activities),
    ];
  }

  static List<GameActivity> _activitiesIn(Zone zone, List<Game> games) => [
    for (final game in games)
      if (game.zone == zone) ...game.hubActivities,
  ];
}

final gamesHubViewModelProvider =
    AsyncNotifierProvider.autoDispose<GamesHubViewModel, List<GameSection>>(
      GamesHubViewModel.new,
    );
