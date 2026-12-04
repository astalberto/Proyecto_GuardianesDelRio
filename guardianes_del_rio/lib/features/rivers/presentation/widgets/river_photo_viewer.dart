import 'package:flutter/material.dart';

import '../../../../core/domain/entities/content_photo.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/content_photo_view.dart';

/// Abre las fotos a pantalla completa, con zoom, y muestra el crédito que
/// pide su licencia: autor, licencia, fuente y cambios (ADR-0033).
Future<void> showRiverPhotoViewer(
  BuildContext context, {
  required List<ContentPhoto> photos,
  int initialIndex = 0,
}) => showDialog<void>(
  context: context,
  useSafeArea: false,
  builder: (_) => _RiverPhotoViewer(photos: photos, initialIndex: initialIndex),
);

class _RiverPhotoViewer extends StatefulWidget {
  const _RiverPhotoViewer({required this.photos, required this.initialIndex});

  final List<ContentPhoto> photos;
  final int initialIndex;

  @override
  State<_RiverPhotoViewer> createState() => _RiverPhotoViewerState();
}

class _RiverPhotoViewerState extends State<_RiverPhotoViewer> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final maxCaption = MediaQuery.sizeOf(context).height * 0.4;
    return Dialog.fullscreen(
      backgroundColor: AppColors.navyDeep,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.screen,
                AppSpace.xs,
                AppSpace.xs,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      photos.length > 1
                          ? 'Foto ${_index + 1} de ${photos.length}'
                          : 'Foto',
                      style: AppText.label.copyWith(color: AppColors.onDark),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Cerrar',
                    icon: const Icon(AppIcons.close),
                    color: AppColors.onDark,
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: photos.length,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) => InteractiveViewer(
                  maxScale: 4,
                  child: Image.asset(
                    photos[index].asset,
                    fit: BoxFit.contain,
                    semanticLabel: photos[index].alt,
                    errorBuilder: (_, _, _) => const PhotoPlaceholder(),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxCaption),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.screen,
                  AppSpace.md,
                  AppSpace.screen,
                  AppSpace.lg,
                ),
                child: _PhotoAttribution(photos[_index]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lo que pide la licencia CC: autor, licencia con su enlace, fuente y cambios.
class _PhotoAttribution extends StatelessWidget {
  const _PhotoAttribution(this.photo);

  final ContentPhoto photo;

  @override
  Widget build(BuildContext context) {
    final muted = AppText.helper.copyWith(color: AppColors.onDarkMuted);
    final changes = photo.changes == null
        ? 'Reducida para la app'
        : '${photo.changes} y reducida para la app';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(photo.alt, style: AppText.body.copyWith(color: AppColors.onDark)),
        const SizedBox(height: AppSpace.sm),
        Text('Foto: ${photo.author}', style: muted),
        SelectableText(
          'Licencia: ${photo.license} (${photo.licenseUrl})',
          style: muted,
        ),
        SelectableText('Fuente: ${photo.sourceUrl}', style: muted),
        Text('Cambios: $changes', style: muted),
      ],
    );
  }
}
