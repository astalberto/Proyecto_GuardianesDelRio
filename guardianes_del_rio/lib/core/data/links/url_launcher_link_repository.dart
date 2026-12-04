import 'package:url_launcher/url_launcher.dart';

import '../../domain/repositories/external_link_repository.dart';

/// `url_launcher`: el marcador para `tel:` y el navegador para `https:`.
/// En web (solo desarrollo) abre una pestaña nueva.
final class UrlLauncherLinkRepository implements ExternalLinkRepository {
  const UrlLauncherLinkRepository();

  @override
  Future<bool> open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}
