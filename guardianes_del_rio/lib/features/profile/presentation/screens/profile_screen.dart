import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/app_user.dart';
import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/domain/usecases/account_usecases.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/badge_tile.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/player_hero_card.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/account_viewmodel.dart';
import '../viewmodels/delete_account_viewmodel.dart';
import '../viewmodels/sign_out_viewmodel.dart';

/// Perfil y progreso (patrón Colección / Perfil, estándar §9). Muestra el
/// avance y, con cuenta, su alias, la verificación del correo, el cambio de
/// contraseña y "Eliminar mi cuenta" (ADR-0026). Un invitado ve cómo crear su
/// cuenta.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProgressProvider);
    final user = ref.watch(currentUserProvider);
    final savedOnServer = ref.watch(serverProgressProvider);
    final access = ref.watch(accountAccessProvider(false));
    return GdrScreen(
      children: [
        const ScreenHeader(overline: 'Tu espacio', title: 'Perfil y progreso'),
        AsyncValueView(
          value: progress,
          onRetry: () => ref.invalidate(playerProgressProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (progress) => access == AccountAccess.guest
              ? _GuestBody(user: user, progress: progress)
              : _ProfileBody(
                  user: user,
                  progress: progress,
                  savedOnServer: savedOnServer,
                ),
        ),
      ],
    );
  }
}

/// Invitado en el modo servidor: no suma nada, así que en vez del álbum ve
/// cómo crear su cuenta.
class _GuestBody extends StatelessWidget {
  const _GuestBody({required this.user, required this.progress});

  final AppUser user;
  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerHeroCard(
          user: user,
          progress: progress,
          title: user.alias,
          subtitle: 'Exploras sin cuenta',
          onTap: () => context.go(AppRoutes.levels),
        ),
        const SizedBox(height: AppSpace.block),
        const InfoBox(
          title: 'Crea tu cuenta',
          message:
              'Con una cuenta puedes reportar lo que ves en el río, jugar, '
              'hacer misiones y ganar Gotas XP. Toma un minuto, con tu correo '
              'o con tu cuenta de Google.',
        ),
        const SizedBox(height: AppSpace.md),
        GdrButton(
          label: 'Crear cuenta',
          arrow: true,
          onPressed: () => context.go(AppRoutes.accountRegister),
        ),
        const SizedBox(height: AppSpace.sm),
        GdrButton.secondary(
          label: 'Ya tengo cuenta',
          onPressed: () => context.go(AppRoutes.account),
        ),
        const SizedBox(height: AppSpace.block),
        GdrNavList(items: [_floodAlertsItem(context)]),
        const SizedBox(height: AppSpace.block),
        const InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Tu privacidad',
          message:
              'Sin cuenta no guardamos nada tuyo. Con cuenta, solo tu alias y '
              'tu avance: nunca mostramos tu correo ni tu nombre.',
        ),
        const SizedBox(height: AppSpace.block),
        const _SignOutButton(),
      ],
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.user,
    required this.progress,
    required this.savedOnServer,
  });

  final AppUser user;
  final PlayerProgress progress;

  /// Modo servidor: el avance se guarda con la cuenta, no en el teléfono.
  final bool savedOnServer;

  @override
  Widget build(BuildContext context) {
    final badges = progress.badges;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerHeroCard(
          user: user,
          progress: progress,
          title: user.alias,
          subtitle: user.isGuest ? 'Perfil de invitado' : 'Tu cuenta',
          onTap: () => context.go(AppRoutes.levels),
        ),
        const SizedBox(height: AppSpace.block),
        GdrRow(
          children: [
            GdrMetric(
              value: '${progress.quizzesCompleted}',
              label: 'trivias hechas',
            ),
            GdrMetric(
              value: '${progress.lessonsCompleted}',
              label: 'lecciones',
            ),
            GdrMetric(
              value: '${progress.missionsCompleted}',
              label: 'misiones',
            ),
          ],
        ),
        const SizedBox(height: AppSpace.block),
        SectionTitle(
          'Álbum de insignias',
          count: '${progress.unlockedBadges} de ${badges.length}',
        ),
        BadgeGrid(badges),
        const SizedBox(height: AppSpace.md),
        GdrNavList(
          items: [
            GdrNavItem(
              label: 'Ver niveles',
              icon: AppIcons.waves,
              onTap: () => context.go(AppRoutes.levels),
            ),
            GdrNavItem(
              label: 'Ver todas las insignias',
              icon: AppIcons.medal,
              onTap: () => context.go(AppRoutes.badges),
            ),
            GdrNavItem(
              label: 'Ver misiones',
              icon: AppIcons.target,
              onTap: () => context.go(AppRoutes.missions),
            ),
            _floodAlertsItem(context),
          ],
        ),
        if (!user.isGuest) ...[
          const SizedBox(height: AppSpace.block),
          _AccountSection(user: user),
          const _AdminLink(),
        ],
        const SizedBox(height: AppSpace.block),
        InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Tu privacidad',
          message: savedOnServer
              ? 'Tu avance se guarda con tu cuenta y solo tú lo ves. Nunca '
                    'mostramos tu correo ni tu nombre, y no pedimos tu '
                    'ubicación.'
              : 'Tu avance se guarda solo en este teléfono. No pedimos tu '
                    'nombre, tu foto ni tu ubicación.',
        ),
        const SizedBox(height: AppSpace.block),
        const _SignOutButton(),
        if (!user.isGuest) ...[
          const SizedBox(height: AppSpace.md),
          const _DeleteAccountButton(),
        ],
      ],
    );
  }
}

/// Alertas de crecida (ADR-0031): para todos, con cuenta o sin ella.
GdrNavItem _floodAlertsItem(BuildContext context) => GdrNavItem(
  label: 'Alertas de crecida',
  icon: AppIcons.flood,
  onTap: () => context.go(AppRoutes.floodAlerts),
);

/// Acceso al panel de administración, solo para una cuenta con el rol `admin`
/// (ADR-0029). Para las demás no ocupa lugar.
class _AdminLink extends ConsumerWidget {
  const _AdminLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(myAccountProvider).value?.isAdmin ?? false;
    if (!isAdmin) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.block),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Administración'),
          GdrNavList(
            items: [
              GdrNavItem(
                label: 'Panel de administración',
                icon: AppIcons.shield,
                onTap: () => context.go(AppRoutes.admin),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Alias, verificación del correo y contraseña de la cuenta.
class _AccountSection extends ConsumerWidget {
  const _AccountSection({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accountViewModelProvider);
    final viewModel = ref.read(accountViewModelProvider.notifier);
    final (notice, error, photo) = (state.notice, state.error, user.photoUrl);
    // Sin perfil por un error (sin conexión, API dormida): se muestra el
    // apodo de relleno, así que se avisa en vez de callarlo.
    final profileFailed = ref.watch(
      myAccountProvider.select(
        (account) => account.hasError && account.value == null,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Tu cuenta'),
        if (profileFailed) ...[
          Semantics(
            liveRegion: true,
            child: InfoBox(
              tone: InfoBoxTone.warning,
              title: 'No pudimos cargar tu apodo',
              message:
                  'Revisa el wifi o los datos. Mientras tanto te llamamos '
                  '"${user.alias}".',
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          GdrButton.secondary(
            label: 'Intentar otra vez',
            onPressed: viewModel.retryProfile,
          ),
          const SizedBox(height: AppSpace.md),
        ],
        Row(
          children: [
            if (photo != null) ...[
              Semantics(
                image: true,
                label: 'Tu foto de Google',
                child: CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.border,
                  foregroundImage: NetworkImage(photo),
                ),
              ),
              const SizedBox(width: AppSpace.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tu alias', style: AppText.helper),
                  Text(user.alias, style: AppText.titleCard),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        GdrButton.secondary(
          label: 'Cambiar alias',
          onPressed: state.busy ? null : () => _editAlias(context, ref),
        ),
        if (!user.isEmailVerified) ...[
          const SizedBox(height: AppSpace.md),
          const InfoBox(
            tone: InfoBoxTone.warning,
            title: 'Verifica tu correo',
            message:
                'Te enviamos un enlace al crear tu cuenta. Ábrelo para poder '
                'reportar.',
          ),
          const SizedBox(height: AppSpace.sm),
          GdrButton.secondary(
            label: 'Ya lo verifiqué',
            onPressed: state.busy ? null : viewModel.checkVerification,
          ),
          const SizedBox(height: AppSpace.sm),
          GdrButton.secondary(
            label: 'Reenviar el correo',
            onPressed: state.busy ? null : viewModel.resendVerification,
          ),
        ],
        if (user.hasPassword) ...[
          const SizedBox(height: AppSpace.sm),
          GdrButton.secondary(
            label: 'Cambiar contraseña',
            onPressed: state.busy ? null : viewModel.changePassword,
          ),
        ],
        if (notice != null || error != null) ...[
          const SizedBox(height: AppSpace.md),
          Semantics(
            liveRegion: true,
            child: InfoBox(
              tone: error == null ? InfoBoxTone.success : InfoBoxTone.warning,
              message: notice ?? friendlyError(error!).message,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _editAlias(BuildContext context, WidgetRef ref) async {
    ref.read(accountViewModelProvider.notifier).clear();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _AliasSheet(initial: user.alias),
    );
  }
}

/// Hoja para escribir el alias nuevo. Las reglas las aplica la API; aquí se
/// explican y, si no se cumplen, se dice qué pasó.
class _AliasSheet extends ConsumerStatefulWidget {
  const _AliasSheet({required this.initial});

  final String initial;

  @override
  ConsumerState<_AliasSheet> createState() => _AliasSheetState();
}

class _AliasSheetState extends ConsumerState<_AliasSheet> {
  late final _alias = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _alias.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final saved = await ref
        .read(accountViewModelProvider.notifier)
        .updateAlias(_alias.text.trim());
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountViewModelProvider);
    final error = state.error;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpace.xxxl,
          0,
          AppSpace.xxxl,
          AppSpace.xxxl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Cambia tu alias', style: AppText.titleCard),
            const SizedBox(height: AppSpace.xs),
            Text(
              'Es el nombre que verán otras personas. No uses tu nombre real, '
              'tu correo ni tu teléfono.',
              style: AppText.bodyLead,
            ),
            const SizedBox(height: AppSpace.md),
            const GdrFieldLabel(
              'Alias',
              help: 'De 3 a 20 letras o números; también espacios, _ y -.',
            ),
            TextField(
              controller: _alias,
              maxLength: 20,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              onSubmitted: (_) => _save(),
              decoration: gdrInputDecoration(),
            ),
            if (error != null) ...[
              const SizedBox(height: AppSpace.sm),
              Semantics(
                liveRegion: true,
                child: InfoBox(
                  tone: InfoBoxTone.warning,
                  title: 'No pudimos guardarlo',
                  message: aliasErrorMessage(error),
                ),
              ),
            ],
            const SizedBox(height: AppSpace.xxl),
            GdrButton(
              label: state.busy ? 'Guardando…' : 'Guardar alias',
              onPressed: state.busy ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// Mensaje para un alias que no se pudo guardar.
String aliasErrorMessage(Failure error) => switch (error) {
  ValidationFailure() =>
    'Ese alias no está permitido. Usa de 3 a 20 letras o números, sin '
        'correos, teléfonos, páginas web ni palabras ofensivas.',
  _ => friendlyError(error).message,
};

/// Cerrar sesión, con una confirmación que dice qué pasa con el avance.
class _SignOutButton extends ConsumerWidget {
  const _SignOutButton();

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final viewModel = ref.read(signOutViewModelProvider.notifier);
    final unsent = await viewModel.unsentEvents();
    if (!context.mounted) return;
    final confirmed = await _confirmSheet(
      context,
      title: '¿Cerrar sesión?',
      message: _leaveMessage(isGuest: viewModel.isGuest, unsent: unsent),
      confirmLabel: 'Cerrar sesión',
      cancelLabel: 'Quedarme',
    );
    if (confirmed != true) return;
    final signedOut = await viewModel.signOut();
    if (!signedOut && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pudimos cerrar la sesión. Inténtalo otra vez.'),
        ),
      );
    }
  }

  /// Qué pasa con el avance al salir. Si quedaron avances sin enviar (sin
  /// internet), lo dice primero (decisión D6).
  static String _leaveMessage({required bool isGuest, required int unsent}) {
    if (unsent > 0) {
      final one = unsent == 1;
      final pending = one
          ? 'Tienes un avance que todavía no se envió'
          : 'Tienes $unsent avances que todavía no se enviaron';
      return isGuest
          ? '$pending porque no hay internet. Si sales ahora sin cuenta, '
                '${one ? 'se pierde' : 'se pierden'}.'
          : '$pending porque no hay internet. '
                '${one ? 'Se enviará' : 'Se enviarán'} cuando vuelvas a '
                'entrar con tu cuenta en este teléfono.';
    }
    return isGuest
        ? 'Entraste sin cuenta: si sales, lo que hiciste aquí no se puede '
              'recuperar. Podrás volver a explorar cuando quieras.'
        : 'Podrás volver a entrar con tu cuenta cuando quieras.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaving = ref.watch(signOutViewModelProvider).isLoading;
    return GdrButton.secondary(
      label: leaving ? 'Saliendo…' : 'Cerrar sesión',
      onPressed: leaving ? null : () => _confirm(context, ref),
    );
  }
}

/// "Eliminar mi cuenta", con dos confirmaciones: qué se borra, y que no se
/// puede deshacer.
class _DeleteAccountButton extends ConsumerWidget {
  const _DeleteAccountButton();

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final first = await _confirmSheet(
      context,
      title: '¿Eliminar tu cuenta?',
      message:
          'Se borran tu alias, tus Gotas XP, tus insignias, tus misiones y '
          'tus reportes, y ya no podrás entrar con esta cuenta.',
      confirmLabel: 'Sí, continuar',
      cancelLabel: 'No, volver',
    );
    if (first != true || !context.mounted) return;
    final second = await _confirmSheet(
      context,
      title: 'Esto no se puede deshacer',
      message:
          'Si eliminas tu cuenta, no podremos recuperar nada. Puedes crear '
          'otra cuando quieras, pero empezará de cero.',
      confirmLabel: 'Eliminar mi cuenta para siempre',
      cancelLabel: 'Mejor no',
    );
    if (second != true) return;
    final deleted = await ref
        .read(deleteAccountViewModelProvider.notifier)
        .delete();
    if (!deleted && context.mounted) {
      final error = ref.read(deleteAccountViewModelProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No pudimos eliminar tu cuenta. '
            '${error == null ? '' : friendlyError(error).message}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deleting = ref.watch(deleteAccountViewModelProvider).isLoading;
    return GdrTextLink(
      label: deleting ? 'Eliminando tu cuenta…' : 'Eliminar mi cuenta',
      color: AppColors.textMuted,
      alignment: MainAxisAlignment.center,
      onPressed: deleting ? null : () => _confirm(context, ref),
    );
  }
}

/// Hoja de confirmación con la acción arriba y "quedarse" abajo.
Future<bool?> _confirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  builder: (sheetContext) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.xxxl,
        0,
        AppSpace.xxxl,
        AppSpace.xxxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppText.titleCard),
          const SizedBox(height: AppSpace.xs),
          Text(message, style: AppText.bodyLead),
          const SizedBox(height: AppSpace.xxl),
          GdrButton(
            label: confirmLabel,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
          const SizedBox(height: AppSpace.sm),
          GdrButton.secondary(
            label: cancelLabel,
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      ),
    ),
  ),
);
