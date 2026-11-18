import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/screen_header.dart';

/// Destino de un enlace de la pantalla provisional.
final class PlaceholderLink {
  const PlaceholderLink(this.label, this.location);

  final String label;
  final String location;
}

/// Pantalla provisional para recorrer toda la navegación (F0.5) antes de que
/// exista la pantalla real. Cada dueño la reemplaza en `app_router.dart` por
/// la suya.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.section,
    required this.title,
    this.description = 'Pantalla en construcción.',
    this.parent,
    this.links = const [],
  });

  /// Sección de la barra inferior, se muestra como sobretítulo.
  final String section;
  final String title;
  final String description;
  final PlaceholderLink? parent;
  final List<PlaceholderLink> links;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            ScreenHeader(
              overline: section,
              title: title,
              description: description,
              backLabel: parent?.label,
              backLocation: parent?.location,
            ),
            const SizedBox(height: 20),
            for (final link in links)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: () => context.go(link.location),
                  child: Text('${link.label} →', textAlign: TextAlign.center),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
