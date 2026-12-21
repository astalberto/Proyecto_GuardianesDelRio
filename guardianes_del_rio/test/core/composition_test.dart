import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/data/api/api_client.dart';
import 'package:guardianes_del_rio/core/data/firebase/firebase_providers.dart';
import 'package:guardianes_del_rio/core/data/progress/api_progress_event_repository.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_session.dart';
import '../helpers/test_session.dart';

class _MockAuth extends Mock implements FirebaseAuth {}

/// Qué progreso elige la raíz de composición (ADR-0020): el del servidor solo
/// con API y Firebase; si falta cualquiera, el simulado del teléfono.
void main() {
  late SharedPreferences preferences;
  late List<String> requests;

  setUp(() async {
    requests = [];
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  ProviderContainer container({
    required String apiBaseUrl,
    required bool firebase,
    SessionRepository session = const FakeSession(),
  }) {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        apiBaseUrlProvider.overrideWithValue(apiBaseUrl),
        firebaseAvailableProvider.overrideWithValue(firebase),
        firebaseAuthProvider.overrideWithValue(_MockAuth()),
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        sessionRepositoryProvider.overrideWithValue(session),
        apiClientProvider.overrideWithValue(
          ApiClient(
            baseUrl: apiBaseUrl,
            idToken: ({required refresh}) async => 'token',
            client: MockClient((request) async {
              requests.add('${request.method} ${request.url.path}');
              return http.Response('{"status":"ok"}', 200);
            }),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  for (final (apiBaseUrl, firebase, server) in [
    ('http://10.0.2.2:8000', true, true),
    ('', true, false),
    ('http://10.0.2.2:8000', false, false),
    ('', false, false),
  ]) {
    test('API "${apiBaseUrl.isEmpty ? '-' : 'sí'}" y Firebase '
        '"${firebase ? 'sí' : 'no'}": ${server ? 'servidor' : 'local'}', () {
      final app = container(apiBaseUrl: apiBaseUrl, firebase: firebase);

      expect(app.read(serverProgressProvider), server);
      expect(
        app.read(progressEventRepositoryProvider),
        server
            ? isA<ApiProgressEventRepository>()
            : isA<SimulatedProgressRepository>(),
      );
    });

    test('API "${apiBaseUrl.isEmpty ? '-' : 'sí'}" y Firebase '
        '"${firebase ? 'sí' : 'no'}": al abrir, la app '
        '${server ? 'despierta la API' : 'no llama a nadie'}', () async {
      final app = container(apiBaseUrl: apiBaseUrl, firebase: firebase);

      await app.read(apiWakeUpProvider.future);

      expect(requests, server ? ['GET /healthz'] : isEmpty);
    });
  }

  test(
    'al vincular un invitado se pide su resumen sin reiniciar la app',
    () async {
      final session = TestSession(status: SessionStatus.signedIn);
      final app = container(
        apiBaseUrl: 'http://10.0.2.2:8000',
        firebase: true,
        session: session,
      );
      final progress = app.listen(playerProgressProvider, (_, _) {});
      addTearDown(progress.close);
      await pumpEventQueue();
      expect(requests, isNot(contains('POST /progress/refresh')));

      await session.registerWithEmail(email: 'a@b.ec', password: 'secreta');
      await pumpEventQueue();

      expect(requests, contains('POST /progress/refresh'));
    },
  );
}
