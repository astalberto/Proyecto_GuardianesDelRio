import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/google_services.dart';

void main() {
  const env = {
    'FIREBASE_PROJECT_ID': 'demo-guardianes',
    'FIREBASE_MESSAGING_SENDER_ID': '123',
    'FIREBASE_STORAGE_BUCKET': 'demo-guardianes.firebasestorage.app',
    'FIREBASE_ANDROID_API_KEY': 'clave-de-prueba',
    'FIREBASE_ANDROID_APP_ID': '1:123:android:abc',
  };

  test('lee .env sin comentarios, espacios ni comillas', () {
    expect(
      parseEnv('''
# comentario=no
FIREBASE_PROJECT_ID=demo-guardianes

 MAPBOX_TOKEN = pk.a=b.c
CON_COMILLAS="uno dos"
SIMPLES='tres'
VACIA=
sin igual
'''),
      {
        'FIREBASE_PROJECT_ID': 'demo-guardianes',
        'MAPBOX_TOKEN': 'pk.a=b.c',
        'CON_COMILLAS': 'uno dos',
        'SIMPLES': 'tres',
        'VACIA': '',
      },
    );
  });

  test('dice qué falta, también lo que está vacío', () {
    expect(missingVariables(env), isEmpty);
    expect(missingVariables({...env, 'FIREBASE_ANDROID_API_KEY': ''}), [
      'FIREBASE_ANDROID_API_KEY',
    ]);
    expect(missingVariables(const {}), requiredVariables);
  });

  test('lleva la clave, el proyecto y la app de Android de .env', () {
    final json = googleServices(env);

    expect(json['project_info'], {
      'project_number': '123',
      'project_id': 'demo-guardianes',
      'storage_bucket': 'demo-guardianes.firebasestorage.app',
    });
    final client = (json['client']! as List).single as Map<String, Object?>;
    expect(client['client_info'], {
      'mobilesdk_app_id': '1:123:android:abc',
      'android_client_info': {'package_name': androidPackage},
    });
    expect(client['api_key'], [
      {'current_key': 'clave-de-prueba'},
    ]);
    expect(client['oauth_client'], isEmpty);
  });

  test('con GOOGLE_SERVER_CLIENT_ID agrega el cliente web de Google', () {
    final json = googleServices({
      ...env,
      'GOOGLE_SERVER_CLIENT_ID': 'web.apps.googleusercontent.com',
    });

    final client = (json['client']! as List).single as Map<String, Object?>;
    expect(client['oauth_client'], [
      {'client_id': 'web.apps.googleusercontent.com', 'client_type': 3},
    ]);
  });

  test('el paquete es el de Gradle', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();

    expect(gradle, contains('applicationId = "$androidPackage"'));
  });

  test('.env.example trae todas las variables obligatorias', () {
    final example = parseEnv(File('.env.example').readAsStringSync());

    expect(example.keys, containsAll(requiredVariables));
  });
}
