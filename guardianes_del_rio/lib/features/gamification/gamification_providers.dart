import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'data/repositories/sample_ranking_repository.dart';
import 'domain/repositories/ranking_repository.dart';
import 'domain/usecases/get_ranking_usecase.dart';

// Composición de dependencias de gamification (ADR-0012).

final rankingRepositoryProvider = Provider<RankingRepository>(
  (ref) => SampleRankingRepository(
    loadRules: () => ref.read(progressRulesProvider.future),
    events: ref.watch(progressEventRepositoryProvider),
    session: ref.watch(sessionRepositoryProvider),
  ),
);

final getRankingUseCaseProvider = Provider<GetRankingUseCase>(
  (ref) => GetRankingUseCase(ref.watch(rankingRepositoryProvider)),
);
