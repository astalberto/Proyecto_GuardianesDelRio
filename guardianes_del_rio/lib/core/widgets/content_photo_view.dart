import 'package:flutter/material.dart';

import '../domain/entities/content_photo.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Foto del contenido editorial con esquinas redondeadas (enmienda E-06).
///
/// Decodifica la imagen al ancho en pantalla, no a su tamaño original, para
/// no gastar memoria en un teléfono de gama básica. Sin [aspectRatio], llena
/// el espacio que le dé su padre.
class ContentPhotoView extends StatelessWidget {
  const ContentPhotoView({
    super.key,
    required this.photo,
    this.aspectRatio,
    this.borderRadius = AppRadius.brXl,
    this.onTap,
    this.tapHint,
  });

  final ContentPhoto photo;
  final double? aspectRatio;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  /// Qué pasa al tocarla, para el lector de pantalla ("Ver la foto completa").
  final String? tapHint;

  @override
  Widget build(BuildContext context) {
    Widget child = ClipRRect(
      borderRadius: borderRadius,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final cacheWidth = width.isFinite
              ? (width * MediaQuery.devicePixelRatioOf(context)).round()
              : null;
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                photo.asset,
                fit: BoxFit.cover,
                cacheWidth: cacheWidth,
                semanticLabel: photo.alt,
                errorBuilder: (_, _, _) => const PhotoPlaceholder(),
              ),
              if (onTap != null)
                Material(
                  type: MaterialType.transparency,
                  child: Semantics(
                    button: true,
                    hint: tapHint,
                    child: InkWell(onTap: onTap),
                  ),
                ),
            ],
          );
        },
      ),
    );
    final ratio = aspectRatio;
    if (ratio != null) child = AspectRatio(aspectRatio: ratio, child: child);
    return child;
  }
}

/// Lo que se ve si la foto no carga: el fondo claro con un ícono.
class PhotoPlaceholder extends StatelessWidget {
  const PhotoPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.tint,
      child: Center(
        child: Icon(AppIcons.photo, color: AppColors.textMuted, size: 22),
      ),
    );
  }
}

/// Crédito corto de una foto: "Foto: autor · licencia".
class PhotoCredit extends StatelessWidget {
  const PhotoCredit(this.photo, {super.key});

  final ContentPhoto photo;

  @override
  Widget build(BuildContext context) {
    return Text(
      photo.credit,
      style: AppText.helper,
      semanticsLabel: 'Foto de ${photo.author}, licencia ${photo.license}',
    );
  }
}
