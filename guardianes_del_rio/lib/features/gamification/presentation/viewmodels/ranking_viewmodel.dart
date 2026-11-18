import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ranking.dart';
import '../../gamification_providers.dart';

class RankingViewModel extends AsyncNotifier<Ranking> {
  @override
  Future<Ranking> build() => ref.watch(getRankingUseCaseProvider)();
}

final rankingViewModelProvider =
    AsyncNotifierProvider.autoDispose<RankingViewModel, Ranking>(
      RankingViewModel.new,
    );
