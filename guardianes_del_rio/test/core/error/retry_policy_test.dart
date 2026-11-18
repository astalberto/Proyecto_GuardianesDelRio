import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/error/retry_policy.dart';

void main() {
  test('reintenta los fallos pasajeros 2 veces: a 1 s y a 2 s', () {
    for (final failure in const [NetworkFailure(), ServerFailure()]) {
      expect(appRetryPolicy(0, failure), const Duration(seconds: 1));
      expect(appRetryPolicy(1, failure), const Duration(seconds: 2));
      expect(appRetryPolicy(2, failure), isNull);
    }
  });

  test('no reintenta lo que no se arregla solo', () {
    for (final error in [
      const NotFoundFailure('x'),
      const ValidationFailure('x'),
      const AuthFailure(),
      StateError('error de programación'),
    ]) {
      expect(appRetryPolicy(0, error), isNull, reason: '$error');
    }
  });
}
