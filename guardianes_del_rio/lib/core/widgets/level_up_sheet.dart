import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core_providers.dart';
import '../domain/entities/player_progress.dart';
import '../domain/events/level_up_tracker.dart';
import '../navigation/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';
import 'gdr_button.dart';
import 'gdr_chip.dart';
import 'gdr_common.dart';

/// Celebra cada subida de nivel, venga de donde venga: una trivia, un reto, la
/// visita del día o un reporte aprobado (ADR-0036). Envuelve la estructura de
/// las pantallas internas ([child]) y observa el progreso que publica el
/// backend: no calcula nada (regla 5).
class LevelUpListener extends ConsumerStatefulWidget {
  const LevelUpListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LevelUpListener> createState() => _LevelUpListenerState();
}

class _LevelUpListenerState extends ConsumerState<LevelUpListener> {
  final _tracker = LevelUpTracker();
  bool _showing = false;

  void _observe(AsyncValue<PlayerProgress> value) {
    // Mientras carga (por ejemplo, al cambiar de cuenta) no hay nada que
    // comparar: solo cuenta un progreso ya leído.
    if (value is! AsyncData<PlayerProgress>) return;
    final progress = value.value;
    final uid = ref.read(currentUserProvider).uid;
    final reached = _tracker.observe(uid: uid, level: progress.level.number);
    if (reached == null || _showing) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _showing = true;
      await showLevelUpSheet(context, progress);
      _showing = false;
    });
  }

  @override
  void initState() {
    super.initState();
    // Desde el primer valor, para anotar el nivel de partida.
    ref.listenManual(
      playerProgressProvider,
      (_, next) => _observe(next),
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Hoja de "¡Subiste de nivel!": el nivel nuevo, qué significa y cuál sigue.
Future<void> showLevelUpSheet(BuildContext context, PlayerProgress progress) =>
    showModalBottomSheet<void>(
      context: context,
      // Con texto grande la hoja crece y se desplaza: los botones siempre se
      // alcanzan.
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.xxxl,
            AppSpace.xxxl,
            AppSpace.xxxl,
            AppSpace.xxxl,
          ),
          child: LevelUpContent(
            progress: progress,
            onContinue: () => Navigator.of(sheetContext).pop(),
            onSeeLevels: () {
              Navigator.of(sheetContext).pop();
              context.go(AppRoutes.levels);
            },
          ),
        ),
      ),
    );

/// Contenido de la hoja, separado para probarlo y para el catálogo.
class LevelUpContent extends StatelessWidget {
  const LevelUpContent({
    super.key,
    required this.progress,
    required this.onContinue,
    required this.onSeeLevels,
  });

  final PlayerProgress progress;
  final VoidCallback onContinue;
  final VoidCallback onSeeLevels;

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final next = progress.nextLevel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GdrIconBadge(
          icon: AppIcons.waves,
          size: 72,
          iconSize: 34,
          background: AppColors.lime,
        ),
        const SizedBox(height: AppSpace.lg),
        Semantics(
          header: true,
          child: Text(
            '¡Subiste de nivel!',
            textAlign: TextAlign.center,
            style: AppText.titlePage,
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        GdrChip(
          'Nivel ${level.number} · ${level.name}',
          variant: GdrChipVariant.reward,
        ),
        if (level.description.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          Text(
            level.description,
            textAlign: TextAlign.center,
            style: AppText.bodyLead,
          ),
        ],
        const SizedBox(height: AppSpace.md),
        Text(
          next == null
              ? 'Es el nivel más alto. Sigue sumando: tus Gotas XP cuentan '
                    'para las misiones y las insignias.'
              : 'El siguiente es el Nivel\u00A0${next.number} · ${next.name}, desde '
                    '${formatThousands(next.minPoints)} Gotas XP. Nada se '
                    'bloquea: todo sigue abierto.',
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpace.xxl),
        SizedBox(
          width: double.infinity,
          child: GdrButton(label: 'Seguir', onPressed: onContinue),
        ),
        const SizedBox(height: AppSpace.sm),
        SizedBox(
          width: double.infinity,
          child: GdrButton.secondary(
            label: 'Ver los niveles',
            onPressed: onSeeLevels,
          ),
        ),
      ],
    );
  }
}
