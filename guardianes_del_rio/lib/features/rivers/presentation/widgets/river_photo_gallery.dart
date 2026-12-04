import 'package:flutter/material.dart';

import '../../../../core/domain/entities/content_photo.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/content_photo_view.dart';
import '../../../../core/widgets/gdr_chip.dart';
import 'river_photo_viewer.dart';

/// Fotos del río (enmienda E-06). Con varias, se deslizan de lado y asoma la
/// siguiente; la posición se dice con texto ("1 de 3"), no solo con puntos.
/// Tocar una abre el visor con su autor, su licencia y su fuente.
class RiverPhotoGallery extends StatefulWidget {
  const RiverPhotoGallery({super.key, required this.photos});

  final List<ContentPhoto> photos;

  static const aspectRatio = 3 / 2;

  @override
  State<RiverPhotoGallery> createState() => _RiverPhotoGalleryState();
}

class _RiverPhotoGalleryState extends State<RiverPhotoGallery> {
  late final PageController _controller = PageController(
    viewportFraction: _many ? 0.92 : 1,
  );
  int _index = 0;

  bool get _many => widget.photos.length > 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(int index) =>
      showRiverPhotoViewer(context, photos: widget.photos, initialIndex: index);

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final photo = photos[_index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final pageWidth =
                constraints.maxWidth * _controller.viewportFraction;
            return SizedBox(
              height: pageWidth / RiverPhotoGallery.aspectRatio,
              child: PageView.builder(
                controller: _controller,
                padEnds: false,
                itemCount: photos.length,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) => Padding(
                  padding: EdgeInsets.only(right: _many ? AppSpace.sm : 0),
                  child: ContentPhotoView(
                    photo: photos[index],
                    tapHint: 'Ver la foto completa',
                    onTap: () => _open(index),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: PhotoCredit(photo)),
            if (_many) ...[
              const SizedBox(width: AppSpace.sm),
              GdrChip('${_index + 1} de ${photos.length}'),
            ],
          ],
        ),
      ],
    );
  }
}
