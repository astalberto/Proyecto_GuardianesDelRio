import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';

/// Contenedor de las 4 secciones con la barra inferior del estándar (§8.2):
/// Inicio · Mapa · [Escanear] · Jugar · Perfil.
///
/// PROVISIONAL: usa el `NavigationBar` de Material hasta que exista la barra
/// del sistema de diseño en `core/widgets/` (F0.2, Alberto). Al reemplazarla
/// se mantiene esta lógica: Escanear abre el escáner y nunca queda activo.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// Posición de Escanear en la barra; no corresponde a ninguna rama.
  static const _scanIndex = 2;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _barIndexFor(navigationShell.currentIndex),
        onDestinationSelected: (barIndex) => _onSelected(context, barIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Inicio',
          ),
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Mapa'),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Escanear',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_esports_outlined),
            label: 'Jugar',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  /// Las ramas son 0..3 y la barra tiene 5 destinos: desde Jugar se corre uno.
  static int _barIndexFor(int branchIndex) =>
      branchIndex < _scanIndex ? branchIndex : branchIndex + 1;

  void _onSelected(BuildContext context, int barIndex) {
    if (barIndex == _scanIndex) {
      context.go(AppRoutes.scanner);
      return;
    }
    final branchIndex = barIndex < _scanIndex ? barIndex : barIndex - 1;
    // Tocar la pestaña actual vuelve a la raíz de su sección.
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }
}
