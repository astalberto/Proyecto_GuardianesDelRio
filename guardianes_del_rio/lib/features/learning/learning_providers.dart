import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'data/repositories/fake_lesson_repository.dart';
import 'data/repositories/quiz_repository_impl.dart';
import 'domain/repositories/lesson_repository.dart';
import 'domain/repositories/quiz_repository.dart';
import 'domain/usecases/get_lesson_usecase.dart';
import 'domain/usecases/get_lessons_usecase.dart';
import 'domain/usecases/get_quiz_usecase.dart';
import 'domain/usecases/progress_usecases.dart';

// Composición de dependencias de learning (ADR-0012). Las lecciones siguen en
// el fake hasta que existan en Firestore (F1.4/F1.5); los eventos ya van por
// el `ProgressEventRepository` de core, hoy el backend simulado (ADR-0015).
// En tests se sobreescriben los providers de repositorio.

final lessonRepositoryProvider = Provider<LessonRepository>(
  (ref) => FakeLessonRepository(),
);

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => QuizRepositoryImpl(
    ref.watch(progressEventRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

final getLessonsUseCaseProvider = Provider<GetLessonsUseCase>(
  (ref) => GetLessonsUseCase(ref.watch(lessonRepositoryProvider)),
);

final getLessonUseCaseProvider = Provider<GetLessonUseCase>(
  (ref) => GetLessonUseCase(ref.watch(lessonRepositoryProvider)),
);

final getQuizUseCaseProvider = Provider<GetQuizUseCase>(
  (ref) => GetQuizUseCase(ref.watch(lessonRepositoryProvider)),
);

final answerQuestionUseCaseProvider = Provider<AnswerQuestionUseCase>(
  (ref) => AnswerQuestionUseCase(
    ref.watch(progressEventRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

final submitQuizUseCaseProvider = Provider<SubmitQuizUseCase>(
  (ref) => SubmitQuizUseCase(ref.watch(quizRepositoryProvider)),
);

final completeLessonUseCaseProvider = Provider<CompleteLessonUseCase>(
  (ref) => CompleteLessonUseCase(
    ref.watch(progressEventRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);
