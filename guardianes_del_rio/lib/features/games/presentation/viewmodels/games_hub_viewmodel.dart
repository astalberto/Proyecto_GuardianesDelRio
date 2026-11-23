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

/// Lo que muestra la Zona de juegos (patrón Listado / Hub, estándar §9).
final class GamesHub {
  GamesHub({
    required List<GameActivity> featured,
    required List<GameSection> sections,
  }) : featured = List.unmodifiable(featured),
       sections = List.unmodifiable(sections);

  /// Juegos propios de la app (el Limpiador de Ríos): van en la tarjeta héroe.
  final List<GameActivity> featured;

  /// Juegos del periódico por zona, en el orden del recorrido del río.
  final List<GameSection> sections;

  bool get isEmpty => featured.isEmpty && sections.isEmpty;

  int get playableCount =>
      featured.where((activity) => activity.isPlayable).length +
      sections.fold(0, (count, section) => count + section.playable.length);
}

/// ViewModel de la Zona de juegos: lo destacado arriba y las actividades por
/// zona (Sur → Centro → Norte), sin secciones vacías.
class GamesHubViewModel extends AsyncNotifier<GamesHub> {
  @override
  Future<GamesHub> build() async {
    final games = await ref.watch(getGamesUseCaseProvider)();
    return GamesHub(
      featured: [
        for (final game in games)
          if (game.featured)
            for (final activity in game.hubActivities)
              if (activity.isPlayable) activity,
      ],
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
