import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'domain/get_home_content_usecase.dart';

final getHomeContentUseCaseProvider = Provider<GetHomeContentUseCase>(
  (ref) => GetHomeContentUseCase(ref.watch(riverRepositoryProvider)),
);

/// ViewModel de Inicio: el contenido de los ríos. El avance del jugador llega
/// aparte, por `playerProgressProvider`.
///
/// Al abrir Inicio registra el ingreso del día (`daily_login`, ADR-0027). Es
/// un extra: si falla, Inicio se muestra igual y la cola lo reintenta.
class HomeViewModel extends AsyncNotifier<HomeContent> {
  @override
  Future<HomeContent> build() {
    ref.read(recordDailyVisitUseCaseProvider)().ignore();
    return ref.watch(getHomeContentUseCaseProvider)();
  }
}

final homeViewModelProvider =
    AsyncNotifierProvider.autoDispose<HomeViewModel, HomeContent>(
      HomeViewModel.new,
    );
