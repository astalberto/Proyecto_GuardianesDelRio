import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/data/firebase/firebase_providers.dart';
import 'package:guardianes_del_rio/core/data/progress/api_progress_event_repository.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_session.dart';

class _MockAuth extends Mock implements FirebaseAuth {}

/// Qué progreso elige la raíz de composición (ADR-0020): el del servidor solo
/// con API y Firebase; si falta cualquiera, el simulado del teléfono.
void main() {
  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  ProviderContainer container({
    required String apiBaseUrl,
    required bool firebase,
  }) {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        apiBaseUrlProvider.overrideWithValue(apiBaseUrl),
        firebaseAvailableProvider.overrideWithValue(firebase),
        firebaseAuthProvider.overrideWithValue(_MockAuth()),
        firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        sessionRepositoryProvider.overrideWithValue(const FakeSession()),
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
  }
}
