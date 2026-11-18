import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/question.dart';

/// Letra de una opción: A, B, C, D.
String optionLetter(int index) => String.fromCharCode(65 + index);

/// Opciones de respuesta de selección única (estándar §8.10). Al confirmar,
/// marcan la correcta y la elegida con ícono y texto, no solo con color (§12).
/// Cada opción mide al menos 52 de alto: más que el mínimo de 48 para juegos
/// (plan §2.1).
class AnswerOptions extends StatelessWidget {
  const AnswerOptions({
    super.key,
    required this.question,
    required this.selected,
    required this.confirmed,
    required this.onSelect,
  });

  final Question question;
  final int? selected;
  final bool confirmed;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (index, option) in question.options.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpace.sm),
          _AnswerOption(
            letter: optionLetter(index),
            text: option,
            state: _stateOf(index),
            onTap: confirmed ? null : () => onSelect(index),
          ),
        ],
      ],
    );
  }

  _OptionState _stateOf(int index) {
    if (!confirmed) {
      return index == selected ? _OptionState.selected : _OptionState.idle;
    }
    if (question.isCorrect(index)) return _OptionState.correct;
    return index == selected ? _OptionState.wrong : _OptionState.dimmed;
  }
}

enum _OptionState { idle, selected, correct, wrong, dimmed }

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String text;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (
      background,
      border,
      letterBackground,
      letterForeground,
    ) = switch (state) {
      _OptionState.idle => (
        AppColors.surface,
        AppColors.border,
        AppColors.tint,
        AppColors.navy,
      ),
      _OptionState.selected => (
        AppColors.tint,
        AppColors.teal,
        AppColors.navy,
        AppColors.onDark,
      ),
      _OptionState.correct => (
        AppColors.successBackground,
        AppColors.success,
        AppColors.success,
        AppColors.onDark,
      ),
      _OptionState.wrong => (
        AppColors.warningBackground,
        AppColors.warning,
        AppColors.warning,
        AppColors.onDark,
      ),
      _OptionState.dimmed => (
        AppColors.surface,
        AppColors.border,
        AppColors.lockedBackground,
        AppColors.locked,
      ),
    };
    final (icon, tag) = switch (state) {
      _OptionState.correct => (AppIcons.checkCircle, 'Correcta'),
      _OptionState.wrong => (AppIcons.wrongCircle, 'Tu respuesta'),
      _ => (null, null),
    };
    final emphasized =
        state == _OptionState.selected || state == _OptionState.correct;
    return GdrPressable(
      onTap: onTap,
      borderRadius: AppRadius.brLg,
      selected: state == _OptionState.selected,
      semanticLabel: ['Opción $letter: $text', ?tag].join(', '),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.brLg,
        border: Border.all(
          color: border,
          width: state == _OptionState.idle || state == _OptionState.dimmed
              ? 1
              : 2,
        ),
      ),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: letterBackground,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    letter,
                    style: AppText.label.copyWith(color: letterForeground),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Text(
                    text,
                    style: AppText.titleTile.copyWith(
                      fontSize: 15,
                      fontWeight: emphasized
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: state == _OptionState.dimmed
                          ? AppColors.textMuted
                          : AppColors.textBody,
                    ),
                  ),
                ),
                if (icon != null && tag != null) ...[
                  const SizedBox(width: AppSpace.xs),
                  Icon(icon, size: 20, color: border),
                  const SizedBox(width: AppSpace.xxs),
                  Text(tag, style: AppText.chip.copyWith(color: border)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Línea de estado bajo las opciones (§8.10): qué eligió y que falta confirmar.
class SelectionStatus extends StatelessWidget {
  const SelectionStatus(this.selected, {super.key});

  final int selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(
        'Opción ${optionLetter(selected)} seleccionada · Aún no confirmada',
        style: AppText.label.copyWith(color: AppColors.teal),
      ),
    );
  }
}

/// Retroalimentación inmediata: celebra el acierto y, si falló, muestra cuál
/// era la correcta sin regañar (plan §2.1, "error amable").
class AnswerFeedback extends StatelessWidget {
  const AnswerFeedback({
    super.key,
    required this.question,
    required this.selected,
  });

  final Question question;
  final int selected;

  @override
  Widget build(BuildContext context) {
    final correct = question.isCorrect(selected);
    final rightIndex = question.correctIndex;
    return Semantics(
      liveRegion: true,
      child: correct
          ? InfoBox(
              tone: InfoBoxTone.success,
              title: '¡Correcto!',
              message: question.feedbackCorrect,
            )
          : InfoBox(
              tone: InfoBoxTone.warning,
              icon: AppIcons.idea,
              title:
                  'Era la ${optionLetter(rightIndex)}: '
                  '${question.options[rightIndex]}',
              message: question.feedbackWrong,
            ),
    );
  }
}
