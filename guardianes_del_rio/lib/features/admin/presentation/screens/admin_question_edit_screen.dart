import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/admin_entities.dart';
import '../../domain/usecases/admin_usecases.dart';
import '../viewmodels/admin_viewmodels.dart';
import '../widgets/admin_widgets.dart';

/// Editar una pregunta de quiz: texto, opciones, cuál es la correcta y los
/// comentarios que ve el jugador al responder.
class AdminQuestionEditScreen extends ConsumerWidget {
  const AdminQuestionEditScreen({
    super.key,
    required this.lessonId,
    required this.questionId,
  });

  final String lessonId;
  final String questionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Administración',
          title: 'Editar pregunta',
          backLabel: 'Preguntas',
          backLocation: AppRoutes.adminQuizzes,
        ),
        AdminGate(
          builder: (context) => AsyncValueView(
            value: ref.watch(adminQuizzesViewModelProvider),
            onRetry: () => ref.invalidate(adminQuizzesViewModelProvider),
            data: (quizzes) {
              final question = _find(quizzes);
              if (question == null) {
                return const EmptyView(
                  title: 'No encontramos esa pregunta',
                  actionLabel: 'Volver a las preguntas',
                  actionLocation: AppRoutes.adminQuizzes,
                );
              }
              return _QuestionForm(
                key: ValueKey('$lessonId/$questionId'),
                lessonId: lessonId,
                question: question,
              );
            },
          ),
        ),
      ],
    );
  }

  AdminQuestion? _find(List<AdminQuiz> quizzes) {
    for (final quiz in quizzes) {
      if (quiz.lessonId != lessonId) continue;
      for (final question in quiz.questions) {
        if (question.id == questionId) return question;
      }
    }
    return null;
  }
}

class _QuestionForm extends ConsumerStatefulWidget {
  const _QuestionForm({
    super.key,
    required this.lessonId,
    required this.question,
  });

  final String lessonId;
  final AdminQuestion question;

  @override
  ConsumerState<_QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends ConsumerState<_QuestionForm> {
  late final TextEditingController _text;
  late final List<TextEditingController> _options;
  late final TextEditingController _feedbackCorrect;
  late final TextEditingController _feedbackWrong;
  late int _correct;
  bool _saving = false;
  Failure? _error;

  @override
  void initState() {
    super.initState();
    final question = widget.question;
    _text = TextEditingController(text: question.text);
    _options = [
      for (final option in question.options)
        TextEditingController(text: option),
    ];
    _feedbackCorrect = TextEditingController(text: question.feedbackCorrect);
    _feedbackWrong = TextEditingController(text: question.feedbackWrong);
    _correct = question.correctIndex;
  }

  @override
  void dispose() {
    for (final controller in [
      _text,
      ..._options,
      _feedbackCorrect,
      _feedbackWrong,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addOption() => setState(() => _options.add(TextEditingController()));

  void _removeOption(int index) => setState(() {
    _options.removeAt(index).dispose();
    // La correcta sigue apuntando a la misma opción, o a la primera si era esta.
    if (_correct == index) {
      _correct = 0;
    } else if (_correct > index) {
      _correct--;
    }
  });

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(adminQuizzesViewModelProvider.notifier)
          .save(
            widget.lessonId,
            widget.question.id,
            QuestionEdit(
              text: _text.text,
              options: [for (final option in _options) option.text],
              correctIndex: _correct,
              feedbackCorrect: _feedbackCorrect.text,
              feedbackWrong: _feedbackWrong.text,
            ),
          );
    } on Failure catch (failure) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = failure;
        });
      }
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Pregunta guardada')));
    context.go(AppRoutes.adminQuizzes);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const GdrFieldLabel('Pregunta'),
        TextField(
          controller: _text,
          maxLength: maxQuestionText,
          minLines: 2,
          maxLines: 4,
          decoration: gdrInputDecoration(hint: 'Escribe la pregunta'),
        ),
        const SizedBox(height: AppSpace.md),
        const GdrFieldLabel(
          'Opciones',
          help: 'De 2 a 6. Toca "Correcta" en la que sea la respuesta.',
        ),
        for (final (index, controller) in _options.indexed) ...[
          TextField(
            controller: controller,
            decoration: gdrInputDecoration(hint: 'Opción ${index + 1}'),
          ),
          const SizedBox(height: AppSpace.xs),
          // Wrap y no Row: con el texto grande, "Quitar" baja de línea en vez
          // de desbordarse (360 de ancho al 130 %).
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.sm,
            runSpacing: AppSpace.xs,
            children: [
              GdrChoicePill(
                label: _correct == index ? 'Correcta' : 'Marcar correcta',
                selected: _correct == index,
                onTap: () => setState(() => _correct = index),
              ),
              if (_options.length > minQuestionOptions)
                GdrTextLink(
                  label: 'Quitar',
                  color: AppColors.textMuted,
                  onPressed: () => _removeOption(index),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
        ],
        if (_options.length < maxQuestionOptions)
          GdrButton.secondary(label: 'Agregar opción', onPressed: _addOption),
        const SizedBox(height: AppSpace.block),
        const GdrFieldLabel('Si acierta', required: false),
        TextField(
          controller: _feedbackCorrect,
          maxLength: maxQuestionText,
          maxLines: 2,
          decoration: gdrInputDecoration(hint: '¡Muy bien!…'),
        ),
        const SizedBox(height: AppSpace.md),
        const GdrFieldLabel('Si se equivoca', required: false),
        TextField(
          controller: _feedbackWrong,
          maxLength: maxQuestionText,
          maxLines: 2,
          decoration: gdrInputDecoration(hint: '¡Casi! Piensa en…'),
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpace.md),
          Semantics(
            liveRegion: true,
            child: InfoBox(
              tone: InfoBoxTone.warning,
              message: adminFailureMessage(error),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.block),
        GdrButton(
          label: _saving ? 'Guardando…' : 'Guardar cambios',
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}
