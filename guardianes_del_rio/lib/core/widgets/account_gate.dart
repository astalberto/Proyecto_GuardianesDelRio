import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core_providers.dart';
import '../domain/usecases/account_usecases.dart';
import '../error/failure.dart';
import '../navigation/app_routes.dart';
import 'gdr_common.dart';
import 'state_views.dart';

/// Pantallas que piden cuenta (ADR-0026, decisión 3): reportar (con el
/// correo verificado), jugar, las misiones y las insignias. Si a la sesión le
/// falta algo, muestra [AccountRequiredView] en lugar de [child].
///
/// Ocultarlo aquí no protege nada: la API rechaza a un invitado con 403
/// (SECURITY.md). Esto solo explica qué hacer. En el modo local no hay
/// cuentas y siempre muestra [child].
class AccountGate extends ConsumerWidget {
  const AccountGate({
    super.key,
    required this.purpose,
    required this.child,
    this.needsVerifiedEmail = false,
  });

  /// Para qué hace falta la cuenta, en minúscula ("jugar y ganar Gotas XP").
  final String purpose;
  final bool needsVerifiedEmail;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(accountAccessProvider(needsVerifiedEmail));
    if (access == AccountAccess.allowed) return child;
    final state = ref.watch(accountGateViewModelProvider);
    final viewModel = ref.read(accountGateViewModelProvider.notifier);
    return GdrScreen(
      children: [
        if (access == AccountAccess.guest)
          AccountRequiredView.guest(
            purpose: purpose,
            busy: state.busy,
            notice: state.notice,
            onCreateAccount: () => context.go(AppRoutes.accountRegister),
            onSignIn: () => context.go(AppRoutes.account),
            onGoogle: viewModel.googleAvailable ? viewModel.google : null,
          )
        else
          AccountRequiredView.unverified(
            purpose: purpose,
            busy: state.busy,
            notice: state.notice,
            onCheck: viewModel.check,
            onResend: viewModel.resend,
          ),
      ],
    );
  }
}

/// Lo que pasó con la última acción del aviso.
final class AccountGateState {
  const AccountGateState({this.busy = false, this.notice});

  final bool busy;
  final String? notice;
}

/// ViewModel del aviso: entrar con Google, o reenviar y comprobar la
/// verificación del correo.
class AccountGateViewModel extends Notifier<AccountGateState> {
  @override
  AccountGateState build() => const AccountGateState();

  bool get googleAvailable =>
      ref.read(signInWithGoogleUseCaseProvider).isAvailable;

  /// Al entrar, el aviso desaparece solo y queda la pantalla de detrás.
  Future<void> google() => _run(() async {
    await ref.read(signInWithGoogleUseCaseProvider)();
    return null;
  });

  Future<void> resend() => _run(() async {
    await ref.read(verifyEmailUseCaseProvider).resend();
    return 'Te lo enviamos otra vez. Si no lo ves, revisa la carpeta de '
        'correo no deseado.';
  });

  Future<void> check() => _run(() async {
    final verified = await ref.read(verifyEmailUseCaseProvider).check();
    return verified
        ? null
        : 'Todavía no aparece verificado. Abre el enlace del correo y '
              'vuelve a intentarlo.';
  });

  Future<void> _run(Future<String?> Function() action) async {
    if (state.busy) return;
    state = const AccountGateState(busy: true);
    try {
      final notice = await action();
      if (ref.mounted) state = AccountGateState(notice: notice);
    } on CancelledFailure {
      if (ref.mounted) state = const AccountGateState();
    } on Failure catch (failure) {
      if (ref.mounted) {
        state = AccountGateState(notice: friendlyError(failure).message);
      }
    }
  }
}

final accountGateViewModelProvider =
    NotifierProvider.autoDispose<AccountGateViewModel, AccountGateState>(
      AccountGateViewModel.new,
    );
