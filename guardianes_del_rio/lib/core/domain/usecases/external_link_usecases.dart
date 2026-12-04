import '../repositories/external_link_repository.dart';

/// El número de emergencias de Ecuador, que atiende el ECU 911.
final emergencyPhoneUri = Uri(scheme: 'tel', path: '911');

/// La portada del INAMHI, donde publica sus advertencias y boletines.
final inamhiHomeUri = Uri.parse('https://www.inamhi.gob.ec/');

/// Abre el marcador o una página oficial. Solo acepta `tel:` y `https:`: un
/// enlace que llegue del contenido con otro esquema no se abre.
final class OpenExternalLinkUseCase {
  const OpenExternalLinkUseCase(this._links);

  final ExternalLinkRepository _links;

  Future<bool> call(Uri uri) async {
    if (uri.scheme != 'tel' && uri.scheme != 'https') return false;
    try {
      return await _links.open(uri);
    } on Object {
      return false;
    }
  }
}
