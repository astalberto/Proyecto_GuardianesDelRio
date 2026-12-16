import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/river_today.dart';
import '../../water_quality_providers.dart';

/// ViewModel de "Los ríos hoy" (Inicio, ADR-0041): cada río con su caudal
/// estimado y su peligro. No registra consultas de Eco-Datos: mirar Inicio no
/// es abrir la ficha de datos de un río.
class RiversTodayViewModel extends StreamNotifier<List<RiverToday>> {
  @override
  Stream<List<RiverToday>> build() =>
      ref.watch(watchRiversTodayUseCaseProvider)();
}

final riversTodayViewModelProvider =
    StreamNotifierProvider.autoDispose<RiversTodayViewModel, List<RiverToday>>(
      RiversTodayViewModel.new,
    );
