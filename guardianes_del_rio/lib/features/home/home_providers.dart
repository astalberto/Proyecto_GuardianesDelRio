import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'domain/get_home_content_usecase.dart';

final getHomeContentUseCaseProvider = Provider<GetHomeContentUseCase>(
  (ref) => GetHomeContentUseCase(ref.watch(riverRepositoryProvider)),
);

/// ViewModel de Inicio: el contenido de los ríos. El avance del jugador llega
/// aparte, por `playerProgressProvider`.
class HomeViewModel extends AsyncNotifier<HomeContent> {
  @override
  Future<HomeContent> build() => ref.watch(getHomeContentUseCaseProvider)();
}

final homeViewModelProvider =
    AsyncNotifierProvider.autoDispose<HomeViewModel, HomeContent>(
      HomeViewModel.new,
    );
