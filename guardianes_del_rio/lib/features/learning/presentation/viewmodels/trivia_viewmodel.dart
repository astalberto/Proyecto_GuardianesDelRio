import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/question.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/entities/quiz_rewards.dart';
import '../../../../core/domain/events/reward_summary.dart';
import '../../learning_providers.dart';

/// Estado de una trivia en curso. Las respuestas se corrigen al instante con
/// `Question.isCorrect` (retroalimentación); los puntos solo los da el backend.
final class TriviaState {
  const TriviaState({
    required this.quiz,
    this.index = 0,
    this.selected,
    this.confirmed = false,
    this.answers = const {},
    this.rewards = const RewardSummary.empty(),
    this.finishing = false,
  });

  final Quiz quiz;

  /// Pregunta actual (desde 0).
  final int index;

  /// Opción elegida y aún no confirmada en la pregunta actual.
  final int? selected;

  /// La pregunta actual ya se confirmó y muestra su retroalimentación.
  final bool confirmed;

  /// Respuestas confirmadas: ID de pregunta → opción elegida.
  final Map<String, int> answers;
  final RewardSummary rewards;
  final bool finishing;

  Question get current => quiz.questions[index];
  int get total => quiz.questions.length;
  bool get isLast => index == total - 1;
  bool get isComplete => confirmed && answers.length == total;

  int get correctCount => countCorrect(quiz.questions, answers);

  TriviaState _copy({
    int? index,
    int? selected,
    bool clearSelected = false,
    bool? confirmed,
    Map<String, int>? answers,
    RewardSummary? rewards,
    bool? finishing,
  }) => TriviaState(
    quiz: quiz,
    index: index ?? this.index,
    selected: clearSelected ? null : selected ?? this.selected,
    confirmed: confirmed ?? this.confirmed,
    answers: answers ?? this.answers,
    rewards: rewards ?? this.rewards,
    finishing: finishing ?? this.finishing,
  );
}

/// Aciertos de [answers] sobre [questions].
int countCorrect(List<Question> questions, Map<String, int> answers) => [
  for (final question in questions)
    if (answers[question.id] case final selected?
        when question.isCorrect(selected))
      question,
].length;

/// Trivia terminada, para la pantalla de resultado.
final class QuizOutcome {
  const QuizOutcome({
    required this.quiz,
    required this.answers,
    required this.rewards,
    required this.status,
  });

  final Quiz quiz;
  final Map<String, int> answers;
  final RewardSummary rewards;
  final QuizSubmissionStatus status;

  int get correct => countCorrect(quiz.questions, answers);
  int get total => quiz.questions.length;
}

/// Último resultado de trivia. Vive mientras la app esté abierta: si se abre
/// la ruta del resultado sin haber jugado, la pantalla invita a jugar.
class LastQuizOutcome extends Notifier<QuizOutcome?> {
  @override
  QuizOutcome? build() => null;

  void record(QuizOutcome outcome) => state = outcome;
}

final lastQuizOutcomeProvider = NotifierProvider<LastQuizOutcome, QuizOutcome?>(
  LastQuizOutcome.new,
);

/// ViewModel de una trivia: avanza pregunta por pregunta y emite
/// `question_answered` al confirmar y `quiz_completed` al terminar.
class TriviaViewModel extends AsyncNotifier<TriviaState> {
  TriviaViewModel(this.lessonId);

  final String lessonId;

  /// Respuesta enviándose: `finish` la espera para no perder sus puntos.
  Future<void>? _pendingAnswer;

  @override
  Future<TriviaState> build() async =>
      TriviaState(quiz: await ref.watch(getQuizUseCaseProvider)(lessonId));

  void select(int option) {
    final current = state.value;
    if (current == null || current.confirmed) return;
    state = AsyncData(current._copy(selected: option));
  }

  Future<void> confirm() async {
    final current = state.value;
    final selected = current?.selected;
    if (current == null || selected == null || current.confirmed) return;
    final question = current.current;
    state = AsyncData(
      current._copy(
        confirmed: true,
        answers: {...current.answers, question.id: selected},
      ),
    );
    final pending = _sendAnswer(question, selected);
    _pendingAnswer = pending;
    await pending;
  }

  Future<void> _sendAnswer(Question question, int selected) async {
    try {
      final result = await ref.read(answerQuestionUseCaseProvider)(
        question,
        selected,
      );
      final latest = state.value;
      if (!ref.mounted || latest == null) return;
      state = AsyncData(latest._copy(rewards: latest.rewards.addEvent(result)));
    } on Failure {
      // Sin backend la partida sigue: con la cola offline (Sprint 4) el
      // evento se reenviará solo.
    }
  }

  void next() {
    final current = state.value;
    if (current == null || !current.confirmed || current.isLast) return;
    state = AsyncData(
      current._copy(
        index: current.index + 1,
        clearSelected: true,
        confirmed: false,
      ),
    );
  }

  /// Envía la trivia y guarda el resultado en [lastQuizOutcomeProvider].
  /// Devuelve `false` si no se pudo enviar y vale la pena reintentar: la
  /// persona no pierde sus respuestas. Si el servidor la rechaza (422), el
  /// resultado se muestra igual, sin las Gotas XP de terminarla.
  Future<bool> finish() async {
    final current = state.value;
    if (current == null || !current.isComplete || current.finishing) {
      return false;
    }
    state = AsyncData(current._copy(finishing: true));
    await _pendingAnswer;
    if (!ref.mounted) return false;
    final ready = state.value!;
    try {
      final result = await ref.read(submitQuizUseCaseProvider)(
        lessonId,
        ready.answers,
      );
      if (!ref.mounted) return false;
      ref
          .read(lastQuizOutcomeProvider.notifier)
          .record(
            QuizOutcome(
              quiz: ready.quiz,
              answers: ready.answers,
              rewards: ready.rewards.addQuiz(result),
              status: result.status,
            ),
          );
      return true;
    } on ValidationFailure {
      if (!ref.mounted) return false;
      ref
          .read(lastQuizOutcomeProvider.notifier)
          .record(
            QuizOutcome(
              quiz: ready.quiz,
              answers: ready.answers,
              rewards: ready.rewards,
              status: QuizSubmissionStatus.rejected,
            ),
          );
      return true;
    } on Failure {
      if (ref.mounted) state = AsyncData(ready._copy(finishing: false));
      return false;
    }
  }
}

final triviaViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<TriviaViewModel, TriviaState, String>(TriviaViewModel.new);
