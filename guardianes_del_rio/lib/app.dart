import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/core_providers.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/notifications_providers.dart';

class GuardianesApp extends ConsumerWidget {
  const GuardianesApp({super.key});

  /// Español de Ecuador. Los textos del sistema que no escribe la app, como el
  /// contador de caracteres o el cierre de una hoja inferior, también se leen
  /// en español con el lector de pantalla (RNF-05 y RNF-06). En Flutter,
  /// `es_EC` usa los mismos textos que el español de Latinoamérica (`es_419`).
  static const locale = Locale('es', 'EC');
  static const supportedLocales = [locale];
  static const localizationsDelegates = GlobalMaterialLocalizations.delegates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El aviso de los reportes sigue la sesión (ADR-0034); no redibuja la app.
    ref.listen(reportPushSyncProvider, (_, _) {});
    ref.listen(apiWakeUpProvider, (_, _) {});
    return MaterialApp.router(
      title: 'Guardianes del Río',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: locale,
      supportedLocales: supportedLocales,
      localizationsDelegates: localizationsDelegates,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
