import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/login_viewmodel.dart';

/// Ingreso con cuenta escolar (patrón Formulario, estándar §9). La cuenta la
/// crea un admin y la entrega el docente: aquí no hay registro (D3).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final entered = await ref
        .read(loginViewModelProvider.notifier)
        .submit(email: _email.text, password: _password.text);
    if (entered && mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginViewModelProvider);
    final error = state.error;
    return Scaffold(
      body: SafeArea(
        child: GdrScreen(
          children: [
            const ScreenHeader(
              backLabel: 'Bienvenida',
              backLocation: AppRoutes.welcome,
              overline: 'Cuenta escolar',
              title: 'Entra con tu cuenta',
              description:
                  'Usa el correo y la contraseña que te dio tu docente.',
            ),
            AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const GdrFieldLabel('Correo'),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    decoration: gdrInputDecoration(
                      hint: 'tucorreo@escuela.edu.ec',
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  const GdrFieldLabel('Contraseña'),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _submit(),
                    decoration: gdrInputDecoration(),
                  ),
                ],
              ),
            ),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: InfoBox(
                  title: 'No pudimos entrar',
                  message: loginErrorMessage(error),
                ),
              ),
            GdrButton(
              label: state.submitting ? 'Entrando…' : 'Entrar',
              onPressed: state.submitting ? null : _submit,
            ),
            const InfoBox(
              tone: InfoBoxTone.safety,
              title: 'Tu privacidad',
              message:
                  'Tu cuenta solo guarda tu alias y tu avance. Nunca pedimos '
                  'tu nombre real, tu foto ni tu ubicación.',
            ),
          ],
        ),
      ),
    );
  }
}

/// Mensaje amable para cada motivo, sin detalles técnicos (plan §2.1).
String loginErrorMessage(Failure error) => switch (error) {
  ValidationFailure() => 'Escribe tu correo completo, con @, y tu contraseña.',
  AuthFailure() =>
    'El correo o la contraseña no coinciden. Si no los recuerdas, pídeselos '
        'a tu docente.',
  _ => friendlyError(error).message,
};
