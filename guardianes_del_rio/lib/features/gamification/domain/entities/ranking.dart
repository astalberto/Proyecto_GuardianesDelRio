/// Fila del ranking: solo alias y Gotas XP, **nunca uid ni datos personales**
/// (DATA_MODEL.md, Ranking; regla 7).
final class RankingEntry {
  const RankingEntry({
    required this.position,
    required this.alias,
    required this.points,
    this.isCurrentPlayer = false,
  });

  final int position;
  final String alias;
  final int points;
  final bool isCurrentPlayer;
}

/// Tabla de posiciones seudonimizada.
final class Ranking {
  Ranking._(List<RankingEntry> entries, {required this.isSample})
    : entries = List.unmodifiable(entries);

  /// Ordena por Gotas XP (y por alias si empatan) y numera desde 1. Quienes
  /// empatan comparten la posición.
  factory Ranking.rank(
    Iterable<({String alias, int points, bool isCurrentPlayer})> scores, {
    required bool isSample,
  }) {
    final sorted = [...scores]
      ..sort((a, b) {
        final byPoints = b.points.compareTo(a.points);
        return byPoints != 0 ? byPoints : a.alias.compareTo(b.alias);
      });
    final entries = <RankingEntry>[];
    for (final (index, score) in sorted.indexed) {
      final tied = index > 0 && sorted[index - 1].points == score.points;
      entries.add(
        RankingEntry(
          position: tied ? entries.last.position : index + 1,
          alias: score.alias,
          points: score.points,
          isCurrentPlayer: score.isCurrentPlayer,
        ),
      );
    }
    return Ranking._(entries, isSample: isSample);
  }

  final List<RankingEntry> entries;

  /// Los demás guardianes son de muestra hasta que existan las cuentas
  /// escolares: la pantalla lo dice (estándar §10, vistas de ejemplo).
  final bool isSample;

  RankingEntry? get currentPlayer {
    for (final entry in entries) {
      if (entry.isCurrentPlayer) return entry;
    }
    return null;
  }
}
