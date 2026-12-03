import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'data/repositories/lesson_repository_impl.dart';
import 'data/repositories/quiz_repository_impl.dart';
import 'domain/repositories/lesson_repository.dart';
import 'domain/repositories/quiz_repository.dart';
import 'domain/usecases/get_lesson_usecase.dart';
import 'domain/usecases/get_explore_sections_usecase.dart';
import 'domain/usecases/get_quiz_usecase.dart';
import 'domain/usecases/progress_usecases.dart';

// Composición de dependencias de learning (ADR-0012). Las lecciones salen del
// contenido (empaquetado o Firestore, ADR-0019 y ADR-0021), Explora las agrupa
// por zona con los sectores del `RiverRepository` de core y los eventos van
// por el `ProgressEventRepository` de core (simulado o `POST /events`,
// ADR-0020). En tests se sobreescriben los providers de repositorio.

final lessonRepositoryProvider = Provider<LessonRepository>(
  (ref) => LessonRepositoryImpl(ref.watch(contentSourceProvider)),
);

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => QuizRepositoryImpl(
    ref.watch(progressEventRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

final getExploreSectionsUseCaseProvider = Provider<GetExploreSectionsUseCase>(
  (ref) => GetExploreSectionsUseCase(
    ref.watch(lessonRepositoryProvider),
    ref.watch(riverRepositoryProvider),
  ),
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
