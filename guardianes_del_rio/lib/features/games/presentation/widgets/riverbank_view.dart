import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/riverbank_play.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Ribera viva (ADR-0038): la orilla tiene tramos dañados y en cada uno se
/// elige qué hacer. Lo que protege la orilla la restaura y trae de vuelta a
/// su fauna; lo que la daña queda descartado, con su explicación, y se
/// prueba otra opción. Sin tiempo ni movimiento.
class RiverbankView extends ConsumerWidget {
  const RiverbankView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final RiverbankConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final play = ref.watch(riverbankViewModelProvider(config));
    final viewModel = ref.read(riverbankViewModelProvider(config).notifier);
    final stretch = play.stretch;
    final last = play.lastChoiceMade;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel:
              '${play.restoredCount} de ${play.total} tramos restaurados',
          completed: play.restoredCount,
          total: play.total,
          reward: reward,
        ),
        const SizedBox(height: AppSpace.block),
        _BankStrip(play: play),
        const SizedBox(height: AppSpace.block),
        GamePromptCard(
          overline: 'Tramo ${play.index + 1} · ${stretch.place}',
          prompt: stretch.problem,
        ),
        const SizedBox(height: AppSpace.block),
        if (last != null) ...[
          _ChoicePanel(
            choice: last,
            visitor: play.isRestored ? stretch.visitor : null,
          ),
          const SizedBox(height: AppSpace.block),
        ],
        if (!play.isRestored)
          _Choices(play: play, onChoose: viewModel.choose)
        else if (play.isComplete)
          GameSolvedPanel(
            message: play.extraAttempts == 0
                ? 'Restauraste los ${play.total} tramos de la ribera sin '
                      'un solo error.'
                : 'Restauraste los ${play.total} tramos de la ribera. '
                      '${play.extraAttempts == 1 ? 'Descartaste 1 opción que la dañaba.' : 'Descartaste ${play.extraAttempts} opciones que la dañaban.'}',
            explanation: config.explanation,
            saving: saving,
            onFinish: onSolved,
          )
        else
          GdrButton(
            label: 'Siguiente tramo',
            arrow: true,
            onPressed: viewModel.next,
          ),
      ],
    );
  }
}

/// La orilla vista de arriba: un bloque por tramo, con su estado en texto
/// para el lector de pantalla.
class _BankStrip extends StatelessWidget {
  const _BankStrip({required this.play});

  final RiverbankPlay play;

  @override
  Widget build(BuildContext context) {
    final stretches = play.config.stretches;
    return Container(
      padding: const EdgeInsets.all(AppSpace.md),
      decoration: const BoxDecoration(
        color: AppColors.navy,
        borderRadius: AppRadius.brXl,
      ),
      child: Row(
        children: [
          for (final (index, stretch) in stretches.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpace.xs),
            Expanded(
              child: _BankSegment(
                number: index + 1,
                stretch: stretch,
                restored: play.restoredWith[index] != null,
                current: index == play.index,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BankSegment extends StatelessWidget {
  const _BankSegment({
    required this.number,
    required this.stretch,
    required this.restored,
    required this.current,
  });

  final int number;
  final RiverbankStretch stretch;
  final bool restored;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final state = restored
        ? 'restaurado. ${stretch.visitor.message}'
        : current
        ? 'el que estás restaurando'
        : 'por restaurar';
    // Un nodo por tramo: sin `container`, el lector leería los cuatro juntos.
    return Semantics(
      container: true,
      label: 'Tramo $number, ${stretch.place}: $state',
      child: ExcludeSemantics(
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: restored ? AppColors.lime : AppColors.navyDeep,
            borderRadius: AppRadius.brMd,
            border: Border.all(
              color: current ? AppColors.lime : AppColors.onNavySurface,
              width: current ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                restored ? AppIcons.tree : AppIcons.landslide,
                size: 22,
                color: restored ? AppColors.navy : AppColors.onDarkMuted,
              ),
              const SizedBox(height: AppSpace.xxs),
              if (restored)
                Icon(
                  contentIcon(stretch.visitor.iconName),
                  size: 16,
                  color: AppColors.navy,
                )
              else
                Text(
                  '$number',
                  style: AppText.helper.copyWith(color: AppColors.onDarkMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Las opciones del tramo: las descartadas quedan sin efecto y lo dicen en
/// texto, no solo con el color.
class _Choices extends StatelessWidget {
  const _Choices({required this.play, required this.onChoose});

  final RiverbankPlay play;
  final ValueChanged<int> onChoose;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('¿Qué haces en este tramo?', style: AppText.titleSection),
      const SizedBox(height: AppSpace.sm),
      for (final (index, choice) in play.stretch.choices.indexed) ...[
        if (index > 0) const SizedBox(height: AppSpace.sm),
        if (play.isRuledOut(index))
          GdrButton.secondary(
            label: '${choice.label} · Descartada',
            icon: AppIcons.wrongCircle,
            onPressed: null,
          )
        else
          GdrButton.secondary(
            label: choice.label,
            icon: contentIcon(choice.iconName),
            onPressed: () => onChoose(index),
          ),
      ],
    ],
  );
}

/// Lo que pasó con la última opción: por qué protege o daña la orilla, con
/// su fuente, y la fauna que volvió.
class _ChoicePanel extends StatelessWidget {
  const _ChoicePanel({required this.choice, required this.visitor});

  final RiverbankChoice choice;

  /// La fauna que volvió, si el tramo quedó restaurado.
  final RiverbankVisitor? visitor;

  @override
  Widget build(BuildContext context) {
    final visitor = this.visitor;
    final sourceLabel = choice.sourceLabel;
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameFeedback(
            visitor != null
                ? '¡Tramo restaurado! ${visitor.message}.'
                : '«${choice.label}» daña la orilla. Prueba otra opción.',
            tone: visitor != null ? FeedbackTone.good : FeedbackTone.hint,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(choice.explanation, style: AppText.body),
          if (sourceLabel != null) ...[
            const SizedBox(height: AppSpace.sm),
            SourceNote(sourceLabel, url: choice.sourceUrl),
          ],
        ],
      ),
    );
  }
}
