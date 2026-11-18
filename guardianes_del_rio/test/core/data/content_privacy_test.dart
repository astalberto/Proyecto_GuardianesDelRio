import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_assets.dart';
import 'package:guardianes_del_rio/core/data/content/river_repository_impl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'ningún testimonio publica edad, autor completo ni datos internos',
    () async {
      final sectors = jsonDecode(
        await rootBundle.loadString('assets/content/sectors.json'),
      ) as List;

      for (final sector in sectors.cast<Map<String, dynamic>>()) {
        expect(
          sector,
          isNot(contains('dataQuality')),
          reason: '${sector['id']}',
        );
        for (final testimony in (sector['testimonies'] as List).cast<Map>()) {
          expect(
            {
              'quote',
              'speaker',
              'role',
              'sensitive',
            }.containsAll(testimony.keys),
            isTrue,
            reason: '${sector['id']}: ${testimony.keys}',
          );
        }
      }
    },
  );

  test('los testimonios de menores conservan su voz con un alias', () async {
    final repository = RiverRepositoryImpl(ContentAssets(rootBundle));

    final business = (await repository.getSector('B2')).testimonies.singleWhere(
      (testimony) => testimony.speaker == 'Joven que emprende en el barrio',
    );
    final child = (await repository.getSector('C3')).testimonies.singleWhere(
      (testimony) => testimony.speaker == 'Niña o niño del barrio',
    );

    expect(business.quote, contains('emprendedores'));
    expect(business.role, isNull);
    expect(child.quote, contains('columpios'));
    expect(child.role, isNull);
  });
}
