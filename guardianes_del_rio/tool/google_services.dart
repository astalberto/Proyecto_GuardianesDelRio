// Arma `android/app/google-services.json` con los valores de `.env`:
//
//   dart tool/google_services.dart
//
// El plugin de Gradle exige ese archivo, y tiene que llevar la misma clave de
// Android que `.env`: si no coinciden, Firebase no arranca (`duplicate-app`). El
// que descarga Firebase Console trae una clave que ya no sirve (`API key
// expired`), así que se arma desde `.env` y queda una sola fuente (ADR-0043).
//
// Nunca muestra los valores: solo los nombres de lo que falta.
import 'dart:convert';
import 'dart:io';

/// El `applicationId` de `android/app/build.gradle.kts`.
const androidPackage = 'ec.edu.guardianesdelrio';

const requiredVariables = [
  'FIREBASE_PROJECT_ID',
  'FIREBASE_MESSAGING_SENDER_ID',
  'FIREBASE_STORAGE_BUCKET',
  'FIREBASE_ANDROID_API_KEY',
  'FIREBASE_ANDROID_APP_ID',
];

/// Las variables de un `.env`: una por línea, `NOMBRE=valor`, con o sin
/// comillas. Las líneas vacías y los comentarios no cuentan.
Map<String, String> parseEnv(String text) {
  final variables = <String, String>{};
  for (final line in const LineSplitter().convert(text)) {
    final clean = line.trim();
    final equals = clean.indexOf('=');
    if (clean.startsWith('#') || equals < 1) continue;
    final value = clean.substring(equals + 1).trim();
    final quoted = RegExp(r'''^(["'])(.*)\1$''').firstMatch(value);
    variables[clean.substring(0, equals).trim()] = quoted?.group(2) ?? value;
  }
  return variables;
}

/// Los nombres de las variables obligatorias que faltan o están vacías.
List<String> missingVariables(Map<String, String> env) => [
  for (final name in requiredVariables)
    if ((env[name] ?? '').isEmpty) name,
];

/// El contenido de `google-services.json`: lo que lee el plugin de Gradle.
Map<String, Object?> googleServices(Map<String, String> env) {
  final webClientId = env['GOOGLE_SERVER_CLIENT_ID'] ?? '';
  return {
    'project_info': {
      'project_number': env['FIREBASE_MESSAGING_SENDER_ID'],
      'project_id': env['FIREBASE_PROJECT_ID'],
      'storage_bucket': env['FIREBASE_STORAGE_BUCKET'],
    },
    'client': [
      {
        'client_info': {
          'mobilesdk_app_id': env['FIREBASE_ANDROID_APP_ID'],
          'android_client_info': {'package_name': androidPackage},
        },
        'oauth_client': [
          // El cliente web, para Google Sign-In.
          if (webClientId.isNotEmpty)
            {'client_id': webClientId, 'client_type': 3},
        ],
        'api_key': [
          {'current_key': env['FIREBASE_ANDROID_API_KEY']},
        ],
        'services': {
          'appinvite_service': {'other_platform_oauth_client': <Object>[]},
        },
      },
    ],
    'configuration_version': '1',
  };
}

void main() {
  final root = File.fromUri(Platform.script).parent.parent;
  final source = File('${root.path}/.env');
  if (!source.existsSync()) {
    stderr.writeln('Falta .env: cópialo de .env.example y complétalo.');
    exitCode = 1;
    return;
  }
  final env = parseEnv(source.readAsStringSync());
  final missing = missingVariables(env);
  if (missing.isNotEmpty) {
    stderr.writeln('Completa en .env: ${missing.join(', ')}');
    exitCode = 1;
    return;
  }
  const encoder = JsonEncoder.withIndent('  ');
  File('${root.path}/android/app/google-services.json')
      .writeAsStringSync('${encoder.convert(googleServices(env))}\n');
  stdout.writeln('Listo: android/app/google-services.json, desde .env.');
}
