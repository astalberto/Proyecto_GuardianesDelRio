import 'package:google_sign_in/google_sign_in.dart';

import '../../error/failure.dart';

/// Google Sign-In en Android e iOS (ADR-0026): pide la cuenta y entrega su ID
/// token para Firebase Auth. Es lo único de la app que importa
/// `google_sign_in`. En la web de desarrollo no se usa: Firebase abre su
/// propia ventana (`signInWithPopup`).
///
/// [serverClientId] es el ID de cliente web del proyecto (`client_type: 3` de
/// `google-services.json`), en `.env` como `GOOGLE_SERVER_CLIENT_ID`.
class GoogleSignInSource {
  GoogleSignInSource(this.serverClientId);

  final String serverClientId;
  Future<void>? _initialized;

  /// ID token de la cuenta elegida. Si la persona cierra la ventana,
  /// [CancelledFailure].
  Future<String> idToken() async {
    final signIn = GoogleSignIn.instance;
    await (_initialized ??= signIn.initialize(serverClientId: serverClientId));
    try {
      final account = await signIn.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw const ServerFailure('Google no devolvió token');
      return token;
    } on GoogleSignInException catch (error) {
      throw switch (error.code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted => const CancelledFailure(),
        _ => ServerFailure('google_sign_in: ${error.code.name}'),
      };
    }
  }

  /// Olvida la cuenta elegida, para que la próxima vez se pueda elegir otra
  /// (teléfonos compartidos, plan §2.5).
  Future<void> signOut() async {
    if (_initialized == null) return;
    await GoogleSignIn.instance.signOut();
  }
}
