import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/explore_section.dart';
import '../../learning_providers.dart';

/// ViewModel de Explora: las lecciones publicadas, por zona de la ciudad.
class ExploreViewModel extends AsyncNotifier<List<ExploreSection>> {
  @override
  Future<List<ExploreSection>> build() =>
      ref.watch(getExploreSectionsUseCaseProvider)();
}

final exploreViewModelProvider =
    AsyncNotifierProvider.autoDispose<ExploreViewModel, List<ExploreSection>>(
      ExploreViewModel.new,
    );
