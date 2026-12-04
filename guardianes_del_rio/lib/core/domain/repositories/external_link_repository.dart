/// Abre fuera de la app un enlace: el marcador del teléfono o el navegador.
abstract interface class ExternalLinkRepository {
  /// `true` si el sistema lo abrió; `false` si no hay con qué abrirlo.
  Future<bool> open(Uri uri);
}
