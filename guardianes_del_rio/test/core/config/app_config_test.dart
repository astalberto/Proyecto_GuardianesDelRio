import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/config/app_config.dart';

void main() {
  test('reconoce un token público de Mapbox', () {
    expect(AppConfig.looksLikeMapboxToken('pk.carga.firma'), isTrue);
  });

  test('avisa de los tokens mal copiados', () {
    for (final token in [
      '',
      'pk.carga',
      'pk.pk.carga.firma.firma',
      'sk.carga.firma',
      ' pk.carga.firma',
      'pk.carga.fir ma',
    ]) {
      expect(AppConfig.looksLikeMapboxToken(token), isFalse, reason: token);
    }
  });
}
