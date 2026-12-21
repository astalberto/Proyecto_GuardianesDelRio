import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';

/// ViewModel de Inicio. Al abrir Inicio registra el ingreso del día
/// (`daily_login`, ADR-0027). Es un extra: si falla, Inicio se muestra igual y
/// la cola lo reintenta. El avance del jugador llega por
/// `playerProgressProvider`, y los ríos, por "Los ríos hoy" de water_quality.
class HomeViewModel extends Notifier<void> {
  @override
  void build() => ref.read(recordDailyVisitUseCaseProvider)().ignore();
}

final homeViewModelProvider = NotifierProvider.autoDispose<HomeViewModel, void>(
  HomeViewModel.new,
);
