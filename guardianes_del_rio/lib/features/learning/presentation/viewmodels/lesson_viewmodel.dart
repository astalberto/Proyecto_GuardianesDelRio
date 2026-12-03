import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/entities/question.dart';
import '../../../../core/domain/events/reward_summary.dart';
import '../../domain/usecases/get_lesson_usecase.dart';
import '../../learning_providers.dart';

/// Estado de una lección en curso (F1.4): paso actual, respuestas de los
/// bloques de preguntas y lo ganado al terminar.
final class LessonState {
  const LessonState({
    required this.content,
    this.step = 0,
    this.selections = const {},
    this.confirmed = const {},
    this.rewards = const RewardSummary.empty(),
    this.completing = false,
    this.completed = false,
  });

  final LessonContent content;
  final int step;

  /// Opción elegida por pregunta (confirmada o no).
  final Map<String, int> selections;

  /// Preguntas ya comprobadas.
  final Set<String> confirmed;
  final RewardSummary rewards;
  final bool completing;
  final bool completed;

  Lesson get lesson => content.lesson;
  int get stepCount => lesson.steps.length;
  LessonStep get current => lesson.steps[step];
  bool get isLast => step == stepCount - 1;

  /// Un bloque de preguntas se pasa cuando todas están comprobadas.
  bool get canAdvance => switch (current) {
    QuestionBlockStep(:final questionIds) => questionIds.every(
      confirmed.contains,
    ),
    _ => true,
  };

  Question? question(String id) => content.questions[id];

  LessonState _copy({
    int? step,
    Map<String, int>? selections,
    Set<String>? confirmed,
    RewardSummary? rewards,
    bool? completing,
    bool? completed,
  }) => LessonState(
    content: content,
    step: step ?? this.step,
    selections: selections ?? this.selections,
    confirmed: confirmed ?? this.confirmed,
    rewards: rewards ?? this.rewards,
    completing: completing ?? this.completing,
    completed: completed ?? this.completed,
  );
}

/// ViewModel de una lección: emite `question_answered` al comprobar cada
/// pregunta y `lesson_completed` al terminar.
class LessonViewModel extends AsyncNotifier<LessonState> {
  LessonViewModel(this.lessonId);

  final String lessonId;
  final _pendingAnswers = <Future<void>>[];

  @override
  Future<LessonState> build() async =>
      LessonState(content: await ref.watch(getLessonUseCaseProvider)(lessonId));

  void select(String questionId, int option) {
    final current = state.value;
    if (current == null || current.confirmed.contains(questionId)) return;
    state = AsyncData(
      current._copy(selections: {...current.selections, questionId: option}),
    );
  }

  Future<void> confirm(String questionId) async {
    final current = state.value;
    final question = current?.question(questionId);
    final selected = current?.selections[questionId];
    if (current == null ||
        question == null ||
        selected == null ||
        current.confirmed.contains(questionId)) {
      return;
    }
    state = AsyncData(
      current._copy(confirmed: {...current.confirmed, questionId}),
    );
    final pending = _sendAnswer(question, selected);
    _pendingAnswers.add(pending);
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
      // La lección sigue aunque el evento falle; la cola offline (Sprint 4)
      // lo reenviará.
    }
  }

  void next() {
    final current = state.value;
    if (current == null || current.isLast || !current.canAdvance) return;
    state = AsyncData(current._copy(step: current.step + 1));
  }

  void previous() {
    final current = state.value;
    if (current == null || current.step == 0) return;
    state = AsyncData(current._copy(step: current.step - 1));
  }

  /// Termina la lección. Devuelve `false` si no se pudo guardar: la
  /// persona puede reintentar sin perder nada.
  Future<bool> complete() async {
    final current = state.value;
    if (current == null ||
        !current.isLast ||
        !current.canAdvance ||
        current.completing ||
        current.completed) {
      return false;
    }
    state = AsyncData(current._copy(completing: true));
    await Future.wait(_pendingAnswers);
    if (!ref.mounted) return false;
    final ready = state.value!;
    try {
      final result = await ref.read(completeLessonUseCaseProvider)(lessonId);
      if (!ref.mounted) return false;
      state = AsyncData(
        ready._copy(
          completing: false,
          completed: true,
          rewards: ready.rewards.addEvent(result),
        ),
      );
      return true;
    } on Failure {
      if (ref.mounted) state = AsyncData(ready._copy(completing: false));
      return false;
    }
  }
}

final lessonViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<LessonViewModel, LessonState, String>(LessonViewModel.new);
