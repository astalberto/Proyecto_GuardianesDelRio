import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/welcome_viewmodel.dart';

/// Bienvenida (patrón Onboarding, estándar §9): ilustración a sangre y panel
/// navy con una sola acción principal, "Crear cuenta" (ADR-0026). También se
/// entra con Google, con una cuenta que ya existe o sin cuenta, solo para
/// explorar.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  /// Si falla (sin conexión la primera vez no se puede crear el invitado), el
  /// panel lo explica y se puede reintentar (plan §2.1).
  Future<void> _enter(BuildContext context, WidgetRef ref) async {
    final entered = await ref.read(welcomeViewModelProvider.notifier).enter();
    if (entered && context.mounted) context.go(AppRoutes.home);
  }

  Future<void> _google(BuildContext context, WidgetRef ref) async {
    final entered = await ref.read(welcomeViewModelProvider.notifier).google();
    if (entered && context.mounted) context.go(AppRoutes.home);
  }

  void _openAccount(
    BuildContext context,
    WidgetRef ref, {
    required bool create,
  }) {
    if (ref.read(welcomeViewModelProvider.notifier).accountsAvailable) {
      context.go(create ? AppRoutes.accountRegister : AppRoutes.account);
    } else {
      _explainNoAccounts(context, ref);
    }
  }

  /// El modo local no tiene cuentas (ADR-0020): se explica en vez de abrir un
  /// formulario que no puede funcionar.
  void _explainNoAccounts(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      // Con texto grande la hoja crece y se desplaza: el botón siempre se alcanza.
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Esta versión no tiene cuentas', style: AppText.titleCard),
              const SizedBox(height: AppSpace.xs),
              Text(
                'Funciona sin servidor, así que puedes usarla sin cuenta. Tu '
                'avance se guarda solo en este teléfono y no te pedimos datos '
                'personales.',
                style: AppText.bodyLead,
              ),
              const SizedBox(height: AppSpace.xxl),
              GdrButton(
                label: 'Explorar sin cuenta',
                arrow: true,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _enter(context, ref);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final welcome = ref.watch(welcomeViewModelProvider);
    final viewModel = ref.read(welcomeViewModelProvider.notifier);
    final entering = welcome.isLoading;
    final error = welcome.hasError ? welcome.error : null;
    final height = MediaQuery.sizeOf(context).height;
    final heroHeight = (height * 0.42).clamp(250.0, 420.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayDark,
      child: Scaffold(
        backgroundColor: AppColors.navyDeep,
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: heroHeight, child: const _WelcomeHero()),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.xxxl,
                    AppSpace.xxxl,
                    AppSpace.xxxl,
                    AppSpace.xxl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Tu río. Tu ciudad.\nTu próxima misión.',
                          style: AppText.hero.copyWith(color: AppColors.onDark),
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      Text(
                        'Somos Guardianes del Río. Explora las cuencas de '
                        'Loja, aprende jugando y reporta lo que ves para '
                        'cuidar el agua, desde un lugar seguro.',
                        style: AppText.bodyLead.copyWith(
                          fontSize: 15,
                          color: AppColors.onDarkMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxl),
                      const GdrRow(
                        children: [
                          _Pillar(icon: AppIcons.map, label: 'Explora'),
                          _Pillar(icon: AppIcons.play, label: 'Aprende'),
                          _Pillar(icon: AppIcons.report, label: 'Reporta'),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xxl),
                      if (error != null) ...[
                        Semantics(
                          liveRegion: true,
                          child: InfoBox(
                            tone: InfoBoxTone.onDark,
                            title: friendlyError(error).title,
                            message: friendlyError(error).message,
                          ),
                        ),
                        const SizedBox(height: AppSpace.md),
                      ],
                      GdrButton(
                        label: 'Crear cuenta',
                        arrow: true,
                        onPressed: entering
                            ? null
                            : () => _openAccount(context, ref, create: true),
                      ),
                      if (viewModel.googleAvailable) ...[
                        const SizedBox(height: AppSpace.sm),
                        GdrButton(
                          label: 'Continuar con Google',
                          variant: GdrButtonVariant.onDark,
                          onPressed: entering
                              ? null
                              : () => _google(context, ref),
                        ),
                      ],
                      const SizedBox(height: AppSpace.xxs),
                      GdrTextLink(
                        label: 'Ya tengo cuenta',
                        color: AppColors.onDark,
                        alignment: MainAxisAlignment.center,
                        onPressed: entering
                            ? null
                            : () => _openAccount(context, ref, create: false),
                      ),
                      GdrTextLink(
                        label: entering
                            ? 'Entrando…'
                            : error != null
                            ? 'Intentar otra vez sin cuenta'
                            : 'Explorar sin cuenta',
                        color: AppColors.lime,
                        alignment: MainAxisAlignment.center,
                        onPressed: entering ? null : () => _enter(context, ref),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        'Sin cuenta puedes leer sobre los ríos y ver el '
                        'mapa. Para reportar, jugar y ganar Gotas XP, crea '
                        'tu cuenta.',
                        textAlign: TextAlign.center,
                        style: AppText.helper.copyWith(
                          color: AppColors.onDarkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeHero extends StatelessWidget {
  const _WelcomeHero();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          image: true,
          label:
              'Dos jóvenes miran un río de Loja desde un sendero seguro, '
              'entre montañas y árboles.',
          child: Image.asset(
            'assets/images/img_welcome_rio.webp',
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
          ),
        ),
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.xxxl, 16, 0, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _TerritoryChip(),
                const SizedBox(height: AppSpace.md),
                const _Emblem(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TerritoryChip extends StatelessWidget {
  const _TerritoryChip();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.navyDeep,
        borderRadius: AppRadius.brPill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(
          'LOJA, ECUADOR · TU TERRITORIO',
          semanticsLabel: 'Loja, Ecuador. Tu territorio',
          style: AppText.chip.copyWith(color: AppColors.lime),
        ),
      ),
    );
  }
}

class _Emblem extends StatelessWidget {
  const _Emblem();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 84,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lime.withValues(alpha: 0.28),
              ),
            ),
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.riverZamora,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.lime, width: 8),
                ),
                child: const Icon(
                  AppIcons.drop,
                  size: 24,
                  color: AppColors.onDark,
                ),
              ),
            ),
            Positioned(
              top: 2,
              right: 2,
              child: Container(
                width: 20,
                height: 20,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.star,
                  size: 12,
                  color: AppColors.navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pillar extends StatelessWidget {
  const _Pillar({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xxs,
        vertical: AppSpace.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.onNavyDeepSurface,
        borderRadius: AppRadius.brLg,
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: AppColors.lime),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppText.label.copyWith(
              color: AppColors.onDark,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
