/// Decide cuándo celebrar una subida de nivel (ADR-0036).
///
/// Recuerda el último nivel visto de la sesión: la primera lectura solo lo
/// anota (abrir la app en el nivel 4 no es subir al 4) y otra cuenta empieza
/// de cero. No calcula niveles: los recibe del backend (regla 5).
final class LevelUpTracker {
  String? _uid;
  int? _level;

  /// El nivel al que se acaba de subir, o `null` si no hay nada que celebrar.
  int? observe({required String uid, required int level}) {
    final previous = uid == _uid ? _level : null;
    _uid = uid;
    _level = level;
    return previous != null && level > previous ? level : null;
  }
}
