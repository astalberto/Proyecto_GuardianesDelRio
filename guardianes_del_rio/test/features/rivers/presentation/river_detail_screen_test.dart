import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/content_photo_view.dart';
import 'package:guardianes_del_rio/features/rivers/presentation/widgets/river_photo_gallery.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

FakeRiverRepository _withPhotos() => FakeRiverRepository(
  rivers: [
    testRiver(
      'malacatos',
      'Río Malacatos',
      photos: [
        testPhoto(),
        testPhoto(n: 2, author: 'Thayne Tuason', changes: 'Recortada'),
      ],
    ),
    testRiver('zamora', 'Río Zamora', order: 2, lng: -79.19),
  ],
);

void main() {
  group('Fotos en la ficha del río (ADR-0033)', () {
    testWidgets('muestra la galería con el crédito y la posición en texto', (
      tester,
    ) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.river('malacatos'),
        rivers: _withPhotos(),
      );

      expect(find.byType(RiverPhotoGallery), findsOneWidget);
      expect(find.text('Foto: Martín Vasco · CC BY-SA 4.0'), findsOneWidget);
      expect(find.text('1 de 2'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Foto 1 del río entre muros y árboles.'),
        findsOneWidget,
      );

      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await tester.pumpAndSettle();

      expect(find.text('2 de 2'), findsOneWidget);
      expect(find.text('Foto: Thayne Tuason · CC BY-SA 4.0'), findsOneWidget);
    });

    testWidgets('tocar una foto abre el visor con licencia, fuente y cambios', (
      tester,
    ) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.river('malacatos'),
        rivers: _withPhotos(),
      );

      await tester.tap(find.byType(ContentPhotoView).first);
      await tester.pumpAndSettle();

      expect(find.text('Foto 1 de 2'), findsOneWidget);
      expect(find.text('Foto: Martín Vasco'), findsOneWidget);
      expect(
        find.text(
          'Licencia: CC BY-SA 4.0 '
          '(https://creativecommons.org/licenses/by-sa/4.0/)',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Fuente: https://commons.wikimedia.org/wiki/File:Rio_1.jpg'),
        findsOneWidget,
      );
      expect(find.text('Cambios: Reducida para la app'), findsOneWidget);

      await tester.drag(find.byType(PageView).last, const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('Foto 2 de 2'), findsOneWidget);
      expect(
        find.text('Cambios: Recortada y reducida para la app'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.text('Foto 2 de 2'), findsNothing);
      expect(find.byType(RiverPhotoGallery), findsOneWidget);
    });

    testWidgets('un río sin fotos no muestra galería ni nota de fotos', (
      tester,
    ) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.river('zamora'),
        rivers: _withPhotos(),
      );

      expect(find.byType(RiverPhotoGallery), findsNothing);
      expect(
        find.textContaining('Las fotos tienen licencia libre'),
        findsNothing,
      );
    });
  });
}
