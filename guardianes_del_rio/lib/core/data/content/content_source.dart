/// De dónde sale el contenido de la app: el empaquetado en `assets/content/`
/// o, con Firebase, Firestore (ADR-0021). Los repositorios no saben cuál.
abstract interface class ContentSource {
  /// El JSON de [name] (`sectors`, `games`, `rivers`, `gamification`), ya
  /// decodificado.
  Future<Object?> load(String name);
}
