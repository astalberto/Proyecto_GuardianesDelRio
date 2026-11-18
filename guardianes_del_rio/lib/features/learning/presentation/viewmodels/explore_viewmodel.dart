import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/lesson.dart';
import '../../learning_providers.dart';

/// ViewModel de Explora: las lecciones publicadas, en orden.
class ExploreViewModel extends AsyncNotifier<List<LessonSummary>> {
  @override
  Future<List<LessonSummary>> build() => ref.watch(getLessonsUseCaseProvider)();
}

final exploreViewModelProvider =
    AsyncNotifierProvider.autoDispose<ExploreViewModel, List<LessonSummary>>(
      ExploreViewModel.new,
    );
