import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/zone.dart';
import '../../domain/entities/game.dart';
import '../../games_providers.dart';

/// Los juegos del periódico de una zona: una sección de los Retos.
final class GameSection {
  GameSection({required this.zone, required List<GameActivity> activities})
    : activities = List.unmodifiable(activities);

  final Zone zone;
  final List<GameActivity> activities;
}

/// Lo que muestran los Retos (patrón Listado / Hub, estándar §9; ADR-0028).
final class GamesHub {
  GamesHub({
    required this.highlight,
    required List<GameActivity> challenges,
    required List<GameSection> sections,
  }) : challenges = List.unmodifiable(challenges),
       sections = List.unmodifiable(sections);

  /// El reto destacado, en la tarjeta héroe: el primero de los propios de la
  /// app (¿Esto se reporta?).
  final GameActivity? highlight;

  /// El resto de los retos propios de la app.
  final List<GameActivity> challenges;

  /// Juegos del periódico por zona, en el orden del recorrido del río.
  final List<GameSection> sections;

  bool get isEmpty => highlight == null && sections.isEmpty;

  int get playableCount =>
      (highlight == null ? 0 : 1) +
      challenges.length +
      sections.fold(0, (count, section) => count + section.activities.length);
}

/// ViewModel de los Retos: lo propio de la app arriba y los juegos del
/// periódico por zona (Sur → Centro → Norte), sin secciones vacías.
class GamesHubViewModel extends AsyncNotifier<GamesHub> {
  @override
  Future<GamesHub> build() async {
    final games = await ref.watch(getGamesUseCaseProvider)();
    final featured = [
      for (final game in games)
        if (game.featured) ...game.hubActivities,
    ];
    return GamesHub(
      highlight: featured.firstOrNull,
      challenges: featured.skip(1).toList(),
      sections: [
        for (final zone in Zone.values)
          if (_activitiesIn(zone, games) case final activities
              when activities.isNotEmpty)
            GameSection(zone: zone, activities: activities),
      ],
    );
  }

  static List<GameActivity> _activitiesIn(Zone zone, List<Game> games) => [
    for (final game in games)
      if (game.zone == zone) ...game.hubActivities,
  ];
}

final gamesHubViewModelProvider =
    AsyncNotifierProvider.autoDispose<GamesHubViewModel, GamesHub>(
      GamesHubViewModel.new,
    );
