import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/repositories/fake_lesson_repository.dart';
import 'data/repositories/fake_quiz_repository.dart';
import 'domain/repositories/lesson_repository.dart';
import 'domain/repositories/quiz_repository.dart';
import 'domain/usecases/get_lessons_usecase.dart';

// Composición de dependencias de learning (ARCHITECTURE.md §2.3). Por ahora
// sirven los fakes; en el Sprint 3 lessonRepositoryProvider pasa a
// LessonRepositoryImpl + FirebaseLessonDataSource. En tests se sobreescriben
// los providers de repositorio.

final lessonRepositoryProvider = Provider<LessonRepository>(
  (ref) => FakeLessonRepository(),
);

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => FakeQuizRepository(),
);

final getLessonsUseCaseProvider = Provider<GetLessonsUseCase>(
  (ref) => GetLessonsUseCase(ref.watch(lessonRepositoryProvider)),
);
