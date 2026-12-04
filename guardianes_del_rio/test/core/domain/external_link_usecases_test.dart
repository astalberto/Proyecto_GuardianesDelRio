import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/repositories/external_link_repository.dart';
import 'package:guardianes_del_rio/core/domain/usecases/external_link_usecases.dart';

final class _Links implements ExternalLinkRepository {
  _Links({this.result = true, this.fails = false});

  final bool result;
  final bool fails;
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    if (fails) throw StateError('sin marcador');
    opened.add(uri);
    return result;
  }
}

void main() {
  test('abre el 911 y una página https', () async {
    final links = _Links();
    final open = OpenExternalLinkUseCase(links);

    expect(await open(emergencyPhoneUri), isTrue);
    expect(await open(inamhiHomeUri), isTrue);
    expect(links.opened.map((uri) => '$uri'), [
      'tel:911',
      'https://www.inamhi.gob.ec/',
    ]);
  });

  test('no abre otro esquema y un error queda en false', () async {
    final links = _Links();
    final open = OpenExternalLinkUseCase(links);

    expect(await open(Uri.parse('http://ejemplo.com')), isFalse);
    expect(await open(Uri.parse('javascript:alert(1)')), isFalse);
    expect(links.opened, isEmpty);
    expect(
      await OpenExternalLinkUseCase(_Links(fails: true))(emergencyPhoneUri),
      isFalse,
    );
    expect(
      await OpenExternalLinkUseCase(_Links(result: false))(emergencyPhoneUri),
      isFalse,
    );
  });
}
