import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import '../widgets/brand_header.dart';
import '../widgets/gdr_bottom_bar.dart';
import '../widgets/level_up_sheet.dart';
import 'app_routes.dart';

/// Estructura común de las pantallas internas (estándar §2.6): cabecera de
/// marca, contenido y navegación inferior. Escanear abre el escáner y nunca
/// queda activo.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelected(int branchIndex) {
    // Tocar la pestaña actual vuelve a la raíz de su sección.
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemOverlayLight,
      // Las subidas de nivel se celebran desde cualquier pestaña (ADR-0036).
      child: LevelUpListener(
        child: Scaffold(
          appBar: const BrandHeader(),
          body: navigationShell,
          bottomNavigationBar: GdrBottomBar(
            currentIndex: navigationShell.currentIndex,
            onSelected: _onSelected,
            onScan: () => context.go(AppRoutes.scanner),
          ),
        ),
      ),
    );
  }
}
