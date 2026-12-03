import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/admin/admin_providers.dart';
import 'package:guardianes_del_rio/features/admin/domain/entities/admin_entities.dart';
import 'package:guardianes_del_rio/features/admin/presentation/viewmodels/admin_viewmodels.dart';

import '../../helpers/fake_admin_repository.dart';
import '../../helpers/fake_session.dart';

void main() {
  late FakeAdminRepository admin;
  late ProviderContainer container;

  setUp(() {
    admin = FakeAdminRepository();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        adminRepositoryProvider.overrideWithValue(admin),
        sessionRepositoryProvider.overrideWithValue(
          const FakeSession(uid: 'cuenta-1'),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  /// Mantiene vivo un provider `autoDispose` y espera su primer valor.
  Future<T> load<T>(ProviderListenable<AsyncValue<T>> provider) async {
    container.listen(provider, (_, _) {});
    while (!container.read(provider).hasValue) {
      await Future<void>.delayed(Duration.zero);
    }
    return container.read(provider).requireValue;
  }

  test('borrar un reporte lo saca de la lista', () async {
    final provider = adminReportsViewModelProvider(null);
    expect(await load(provider), hasLength(2));

    final failure = await container
        .read(provider.notifier)
        .delete('cuenta-2_r1');

    expect(failure, isNull);
    expect(container.read(provider).requireValue.map((r) => r.id), [
      'cuenta-1_r1',
    ]);
  });

  test('si borrar falla, la lista queda igual y devuelve el error', () async {
    admin.failure = const NetworkFailure();
    final provider = adminReportsViewModelProvider(null);
    await load(provider);

    final failure = await container
        .read(provider.notifier)
        .delete('cuenta-2_r1');

    expect(failure, isA<NetworkFailure>());
    expect(container.read(provider).requireValue, hasLength(2));
  });

  test('moderar pone en la lista el reporte con su estado nuevo', () async {
    final provider = adminReportsViewModelProvider(null);
    await load(provider);

    final failure = await container
        .read(provider.notifier)
        .moderate('cuenta-1_r1', 'in_review');

    expect(failure, isNull);
    final reports = container.read(provider).requireValue;
    expect(reports.map((r) => r.id), ['cuenta-2_r1', 'cuenta-1_r1']);
    expect(reports.last.status, 'in_review');
  });

  test(
    'con el filtro de otro estado, el reporte moderado sale de la lista',
    () async {
      final provider = adminReportsViewModelProvider('received');
      expect(await load(provider), hasLength(1));

      await container
          .read(provider.notifier)
          .moderate('cuenta-1_r1', 'rejected');

      expect(container.read(provider).requireValue, isEmpty);
    },
  );

  test('si moderar falla, recarga la lista y devuelve el error', () async {
    final provider = adminReportsViewModelProvider(null);
    await load(provider);
    admin.failure = const ServerFailure();

    final failure = await container
        .read(provider.notifier)
        .moderate('cuenta-1_r1', 'approved');

    expect(failure, isA<ServerFailure>());
    final reloaded = await load(provider);
    expect(reloaded.last.status, 'received');
  });

  test('el admin no se borra a sí mismo desde la lista', () async {
    await load(adminUsersViewModelProvider);

    final failure = await container
        .read(adminUsersViewModelProvider.notifier)
        .delete('cuenta-1');

    expect(failure, isA<ValidationFailure>());
    expect(
      container.read(adminUsersViewModelProvider).requireValue,
      hasLength(2),
    );
  });

  test('guardar una pregunta la reemplaza en su quiz', () async {
    await load(adminQuizzesViewModelProvider);

    await container
        .read(adminQuizzesViewModelProvider.notifier)
        .save(
          'leccion-malacatos-1',
          'q1',
          const QuestionEdit(
            text: '¿Por dónde entra el Malacatos?',
            options: ['Por el sur', 'Por el norte'],
            correctIndex: 0,
          ),
        );

    final question = container
        .read(adminQuizzesViewModelProvider)
        .requireValue
        .single
        .questions
        .single;
    expect(question.text, '¿Por dónde entra el Malacatos?');
    expect(question.correctIndex, 0);
  });

  test('el interruptor vuelve a como estaba si la API falla', () async {
    await load(adminGamesViewModelProvider);
    admin.failure = const ServerFailure();

    final failure = await container
        .read(adminGamesViewModelProvider.notifier)
        .setEnabled('A5-wordsearch', enabled: false);

    expect(failure, isA<ServerFailure>());
    final activity = container
        .read(adminGamesViewModelProvider)
        .requireValue
        .firstWhere((a) => a.activityId == 'A5-wordsearch');
    expect(activity.enabled, isTrue);
  });

  test('deshabilitar un juego lo marca así en la lista', () async {
    await load(adminGamesViewModelProvider);

    await container
        .read(adminGamesViewModelProvider.notifier)
        .setEnabled('A5-wordsearch', enabled: false);

    final activity = container
        .read(adminGamesViewModelProvider)
        .requireValue
        .firstWhere((a) => a.activityId == 'A5-wordsearch');
    expect(activity.enabled, isFalse);
  });
}
