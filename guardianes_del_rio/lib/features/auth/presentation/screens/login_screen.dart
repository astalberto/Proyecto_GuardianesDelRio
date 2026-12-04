import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/gdr_segmented_filters.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/login_viewmodel.dart';

/// "Entrar / Crear cuenta" (patrón Formulario, estándar §9; ADR-0026): con
/// correo y contraseña o con Google, y "Olvidé mi contraseña". Un invitado
/// llega aquí desde "Necesitas una cuenta" y, al registrarse, conserva su
/// sesión.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.startRegistering = false});

  /// Se abre en "Crear cuenta" (`?modo=crear`).
  final bool startRegistering;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _alias = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  AccountMode get _initialMode =>
      widget.startRegistering ? AccountMode.register : AccountMode.signIn;

  @override
  void dispose() {
    _alias.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  LoginViewModel get _viewModel =>
      ref.read(loginViewModelProvider(_initialMode).notifier);

  Future<void> _submit() async {
    final entered = await _viewModel.submit(
      alias: _alias.text,
      email: _email.text,
      password: _password.text,
    );
    if (entered && mounted) context.go(AppRoutes.home);
  }

  Future<void> _google() async {
    final entered = await _viewModel.google(alias: _alias.text);
    if (entered && mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginViewModelProvider(_initialMode));
    final registering = state.mode == AccountMode.register;
    final error = state.error;
    final fromGuest = _viewModel.hasGuestSession;
    return Scaffold(
      body: SafeArea(
        child: GdrScreen(
          children: [
            ScreenHeader(
              backLabel: fromGuest ? 'Inicio' : 'Bienvenida',
              backLocation: fromGuest ? AppRoutes.home : AppRoutes.welcome,
              overline: 'Tu cuenta',
              title: registering ? 'Crea tu cuenta' : 'Entra con tu cuenta',
              description: registering
                  ? 'Con tu cuenta puedes reportar, jugar y ganar Gotas XP.'
                  : 'Usa tu correo y tu contraseña, o tu cuenta de Google.',
            ),
            GdrSegmentedFilters<AccountMode>(
              padding: EdgeInsets.zero,
              options: const [
                GdrFilterOption(AccountMode.signIn, 'Entrar'),
                GdrFilterOption(AccountMode.register, 'Crear cuenta'),
              ],
              selected: state.mode,
              onSelected: _viewModel.setMode,
            ),
            AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (registering) ...[
                    const GdrFieldLabel(
                      'Tu apodo',
                      help:
                          'Así te verán en la app. De '
                          '${LoginViewModel.minAliasLength} a '
                          '${LoginViewModel.maxAliasLength} letras o números. '
                          'No uses tu nombre completo.',
                    ),
                    TextField(
                      controller: _alias,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autocorrect: false,
                      maxLength: LoginViewModel.maxAliasLength,
                      autofillHints: const [AutofillHints.nickname],
                      decoration: gdrInputDecoration(hint: 'Colibrí Veloz'),
                    ),
                    const SizedBox(height: AppSpace.md),
                  ],
                  const GdrFieldLabel('Correo'),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    decoration: gdrInputDecoration(
                      hint: 'tucorreo@ejemplo.com',
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  GdrFieldLabel(
                    'Contraseña',
                    help: registering
                        ? 'Al menos '
                              '${LoginViewModel.minPasswordLength} '
                              'caracteres.'
                        : null,
                  ),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: [
                      registering
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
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
                  tone: InfoBoxTone.warning,
                  title: registering
                      ? 'No pudimos crear tu cuenta'
                      : 'No pudimos entrar',
                  message: loginErrorMessage(error, registering: registering),
                ),
              ),
            if (state.resetSent)
              Semantics(
                liveRegion: true,
                child: const InfoBox(
                  tone: InfoBoxTone.success,
                  title: 'Revisa tu correo',
                  message:
                      'Si hay una cuenta con ese correo, te enviamos un '
                      'enlace para elegir una contraseña nueva.',
                ),
              ),
            GdrButton(
              label: state.submitting
                  ? (registering ? 'Creando tu cuenta…' : 'Entrando…')
                  : (registering ? 'Crear cuenta' : 'Entrar'),
              onPressed: state.submitting ? null : _submit,
            ),
            if (!registering)
              GdrTextLink(
                label: 'Olvidé mi contraseña',
                alignment: MainAxisAlignment.center,
                onPressed: state.submitting
                    ? null
                    : () => _viewModel.resetPassword(_email.text),
              ),
            if (_viewModel.googleAvailable) ...[
              Text('o', textAlign: TextAlign.center, style: AppText.helper),
              GdrButton.secondary(
                label: 'Continuar con Google',
                onPressed: state.submitting ? null : _google,
              ),
            ],
            InfoBox(
              tone: InfoBoxTone.safety,
              title: 'Tu privacidad',
              message: registering
                  ? 'Los demás solo ven tu apodo, y puedes cambiarlo en '
                        'Perfil. Nadie más ve tu correo. Te enviaremos un '
                        'correo para verificar tu cuenta: hace falta para '
                        'reportar.'
                  : 'Tu cuenta solo guarda tu alias y tu avance. Nunca '
                        'mostramos tu correo ni tu nombre.',
            ),
          ],
        ),
      ),
    );
  }
}

/// Mensaje amable para cada motivo, sin detalles técnicos (plan §2.1).
String loginErrorMessage(Failure error, {bool registering = false}) =>
    switch (error) {
      ValidationFailure(field: 'alias') =>
        'Elige un apodo de ${LoginViewModel.minAliasLength} a '
            '${LoginViewModel.maxAliasLength} caracteres, solo con letras, '
            'números, espacios, guion o guion bajo.',
      ValidationFailure() =>
        registering
            ? 'Escribe tu correo completo, con @, y una contraseña de al '
                  'menos ${LoginViewModel.minPasswordLength} '
                  'caracteres.'
            : 'Escribe tu correo completo, con @, y tu contraseña.',
      AccountExistsFailure() =>
        'Ya hay una cuenta con ese correo. Toca "Entrar" y usa tu contraseña '
            'o tu cuenta de Google.',
      AuthFailure() =>
        'El correo o la contraseña no coinciden. Si no la recuerdas, toca '
            '"Olvidé mi contraseña".',
      _ => friendlyError(error).message,
    };
