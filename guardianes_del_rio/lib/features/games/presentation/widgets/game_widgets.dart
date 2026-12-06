import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../domain/entities/game.dart';

// Piezas comunes de los retos (patrón Pregunta / Juego, estándar §9): chips de
// progreso y recompensa, barra de progreso, retroalimentación, la fuente del
// dato y el cierre con "Ver mi resultado".

/// Ícono de cada tipo de actividad (tarjetas de los Retos).
IconData activityTypeIcon(GameActivityType type) => switch (type) {
  GameActivityType.quiz || GameActivityType.trueFalse => AppIcons.help,
  GameActivityType.wordSearch => AppIcons.wordSearch,
  GameActivityType.crossword => AppIcons.crossword,
  GameActivityType.riverCleaner => AppIcons.riverCleaner,
  GameActivityType.reportCheck => AppIcons.report,
  GameActivityType.mythOrFact => AppIcons.mythOrFact,
  GameActivityType.estimate => AppIcons.estimate,
  GameActivityType.bridgeUnclog => AppIcons.bridge,
  GameActivityType.hazardDrain => AppIcons.hazardDrain,
  GameActivityType.riverbank => AppIcons.riverbank,
  GameActivityType.comic ||
  GameActivityType.story ||
  GameActivityType.joke ||
  GameActivityType.funFact => AppIcons.book,
};

/// Ícono que nombra el contenido; sin nombre, una estrella.
IconData contentIcon(String? name) =>
    name == null ? AppIcons.star : AppIcons.byName(name);

/// Chips de progreso y recompensa, y la barra de avance.
class GameProgressHeader extends StatelessWidget {
  const GameProgressHeader({
    super.key,
    required this.progressLabel,
    required this.completed,
    required this.total,
    required this.reward,
    this.extraChip,
  });

  /// "3 de 12 palabras": se lee igual con lector de pantalla.
  final String progressLabel;
  final int completed;
  final int total;
  final int? reward;
  final String? extraChip;

  @override
  Widget build(BuildContext context) {
    final reward = this.reward;
    final extraChip = this.extraChip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            if (extraChip != null) GdrChip(extraChip),
            GdrChip(progressLabel),
            if (reward != null && reward > 0)
              GdrChip(
                '${formatReward(reward)} al terminar',
                variant: GdrChipVariant.reward,
                icon: AppIcons.drop,
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        GdrProgressBar(
          value: total == 0 ? 0 : completed / total,
          semanticLabel: progressLabel,
        ),
      ],
    );
  }
}

/// Tarjeta héroe con la consigna del reto.
class GamePromptCard extends StatelessWidget {
  const GamePromptCard({super.key, required this.prompt, this.overline});

  final String prompt;
  final String? overline;

  @override
  Widget build(BuildContext context) {
    final overline = this.overline;
    return GdrCard.hero(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (overline != null) ...[
              Text(
                overline.toUpperCase(),
                style: AppText.overline.copyWith(color: AppColors.lime),
              ),
              const SizedBox(height: AppSpace.xs),
            ],
            Semantics(
              header: true,
              child: Text(
                prompt,
                style: AppText.titleCard.copyWith(color: AppColors.onDark),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum FeedbackTone { neutral, good, hint }

/// Lo que pasó con la última jugada. Se anuncia al lector de pantalla y
/// nunca usa rojo: equivocarse es parte de jugar (checklist §2.1).
class GameFeedback extends StatelessWidget {
  const GameFeedback(
    this.message, {
    super.key,
    this.tone = FeedbackTone.neutral,
  });

  final String message;
  final FeedbackTone tone;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (tone) {
      FeedbackTone.good => (AppIcons.checkCircle, AppColors.success),
      FeedbackTone.hint => (AppIcons.idea, AppColors.warning),
      FeedbackTone.neutral => (AppIcons.info, AppColors.teal),
    };
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppSpace.xs),
          Expanded(
            child: Text(message, style: AppText.label.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// El reto está resuelto: el dato del periódico y el botón para guardar.
class GameSolvedPanel extends StatelessWidget {
  const GameSolvedPanel({
    super.key,
    required this.message,
    required this.onFinish,
    required this.saving,
    this.explanation,
  });

  final String message;
  final String? explanation;
  final VoidCallback onFinish;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final explanation = this.explanation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBox(
          tone: InfoBoxTone.success,
          title: '¡Lo lograste!',
          message: explanation == null ? message : '$message $explanation',
        ),
        const SizedBox(height: AppSpace.block),
        GdrButton(
          label: saving ? 'Guardando…' : 'Ver mi resultado',
          arrow: !saving,
          onPressed: saving ? null : onFinish,
        ),
      ],
    );
  }
}

/// Fuente del dato, debajo de la explicación: una sección del periódico
/// (ADR-0028) o una fuente oficial con su página (ADR-0038).
class SourceNote extends ConsumerWidget {
  const SourceNote(this.sourceLabel, {super.key, this.url});

  final String sourceLabel;

  /// Solo en las fuentes oficiales: la página que respalda el dato.
  final String? url;

  Future<void> _open(BuildContext context, WidgetRef ref, String url) async {
    final opened = await ref.read(openExternalLinkUseCaseProvider)(
      Uri.parse(url),
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No pudimos abrir la fuente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = this.url;
    final official = url != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              official ? AppIcons.shield : AppIcons.book,
              size: 16,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              child: Text(
                official
                    ? 'Fuente oficial: $sourceLabel'
                    : 'Fuente: periódico del taller · $sourceLabel',
                style: AppText.helper.copyWith(color: AppColors.textMuted),
              ),
            ),
          ],
        ),
        if (official)
          GdrTextLink(
            label: 'Ver la fuente',
            arrow: true,
            onPressed: () => _open(context, ref, url),
          ),
      ],
    );
  }
}

/// Un botón por categoría, uno debajo del otro: los textos largos ("Aléjate y
/// luego repórtalo") no se cortan con el texto al 130 %.
class CategoryButtons extends StatelessWidget {
  const CategoryButtons({
    super.key,
    required this.categories,
    required this.onChoose,
  });

  final List<ClassifyCategory> categories;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, category) in categories.indexed) ...[
        if (index > 0) const SizedBox(height: AppSpace.sm),
        GdrButton.secondary(
          label: category.label,
          icon: contentIcon(category.iconName),
          onPressed: () => onChoose(category.id),
        ),
      ],
    ],
  );
}

/// Elegir cómo jugar antes de empezar: contra reloj o sin tiempo.
class GameModeButtons extends StatelessWidget {
  const GameModeButtons({
    super.key,
    required this.timedLabel,
    required this.onTimed,
    required this.onRelaxed,
  });

  final String timedLabel;
  final VoidCallback onTimed;
  final VoidCallback onRelaxed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      GdrButton(label: timedLabel, onPressed: onTimed),
      const SizedBox(height: AppSpace.md),
      GdrButton.secondary(label: 'Sin tiempo', onPressed: onRelaxed),
    ],
  );
}

/// Recordatorio de que el reto no tiene tiempo ni vidas.
class NoRushBox extends StatelessWidget {
  const NoRushBox({super.key});

  @override
  Widget build(BuildContext context) => const InfoBox(
    title: 'Sin prisa',
    message:
        'No hay tiempo límite ni vidas. Si te equivocas, prueba otra vez: '
        'así también se aprende del río.',
  );
}
