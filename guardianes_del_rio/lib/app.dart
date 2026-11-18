import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/navigation/app_router.dart';

class GuardianesApp extends ConsumerWidget {
  const GuardianesApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Guardianes del Río',
      debugShowCheckedModeBanner: false,
      // PROVISIONAL: semilla navy del estándar (§3.1) hasta que exista
      // core/theme/ (F0.2, Alberto).
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00376F)),
      ),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
