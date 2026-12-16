import 'package:flutter/material.dart';

import '../domain/entities/player_progress.dart';
import '../error/failure.dart';
import '../navigation/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'badge_tile.dart';
import 'gdr_button.dart';
import 'gdr_card.dart';
import 'gdr_chip.dart';
import 'gdr_common.dart';
import 'gdr_form.dart';
import 'gdr_progress_bar.dart';
import 'gdr_segmented_filters.dart';
import 'mascot.dart';
import 'screen_header.dart';
import 'section_title.dart';
import 'state_views.dart';

/// Pantalla de muestra del sistema de diseño (criterio de F0.2): todos los
/// tokens y componentes de `core/` en un solo lugar, para revisarlos contra el
/// estándar. Es una herramienta del equipo: no está en la barra inferior y se
/// abre con la ruta `/sistema-de-diseno`.
class DesignSystemScreen extends StatefulWidget {
  const DesignSystemScreen({super.key});

  @override
  State<DesignSystemScreen> createState() => _DesignSystemScreenState();
}

class _DesignSystemScreenState extends State<DesignSystemScreen> {
  var _filter = 'todos';
  var _pill = 'basura';
  var _checked = true;

  static const _colors = [
    ('brand.navy', AppColors.navy),
    ('brand.navy-deep', AppColors.navyDeep),
    ('brand.lime', AppColors.lime),
    ('brand.teal', AppColors.teal),
    ('bg.app', AppColors.background),
    ('surface.tint', AppColors.tint),
    ('border.default', AppColors.border),
    ('text.body', AppColors.textBody),
    ('text.muted', AppColors.textMuted),
    ('success', AppColors.success),
    ('warning', AppColors.warning),
    ('threshold', AppColors.threshold),
    ('water.malacatos', AppColors.riverMalacatos),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: GdrScreen(
          children: [
            const ScreenHeader(
              backLabel: 'Inicio',
              backLocation: AppRoutes.home,
              overline: 'Herramienta del equipo',
              title: 'Sistema de diseño',
              description:
                  'Tokens y componentes de core/ según ESTANDAR_DE_DISENO.md.',
            ),
            const SectionTitle('Color (§3)'),
            Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                for (final (name, color) in _colors) _Swatch(name, color),
              ],
            ),
            const SectionTitle('Tipografía (§4)'),
            GdrCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('display 44', style: AppText.display),
                  Text('hero 34', style: AppText.hero),
                  Text('title.page 27', style: AppText.titlePage),
                  Text('title.feature 23', style: AppText.titleFeature),
                  Text('title.card 19', style: AppText.titleCard),
                  Text('title.section 18', style: AppText.titleSection),
                  Text('title.tile 16', style: AppText.titleTile),
                  Text('reading 16 (propuesta D4)', style: AppText.reading),
                  Text('body.lead 14', style: AppText.bodyLead),
                  Text('body 13', style: AppText.body),
                  Text('label 12', style: AppText.label),
                  Text('chip 11', style: AppText.chip),
                  Text('OVERLINE 10', style: AppText.overline),
                  Text('footnote 10', style: AppText.footnote),
                ],
              ),
            ),
            const SectionTitle('Botones (§8.5)'),
            Column(
              children: [
                GdrButton(label: 'Primario', arrow: true, onPressed: () {}),
                const SizedBox(height: AppSpace.md),
                GdrButton.secondary(label: 'Secundario', onPressed: () {}),
                const SizedBox(height: AppSpace.md),
                const GdrButton(label: 'Deshabilitado', onPressed: null),
                GdrTextLink(
                  label: 'Enlace de texto',
                  arrow: true,
                  onPressed: () {},
                ),
              ],
            ),
            const SectionTitle('Chips (§8.6)'),
            const Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              children: [
                GdrChip('Informativo'),
                GdrChip('+50 Gotas XP', variant: GdrChipVariant.reward),
                GdrChip('Fácil', variant: GdrChipVariant.success),
                GdrChip('Media', variant: GdrChipVariant.warning),
                GdrChip(
                  'Bloqueada',
                  variant: GdrChipVariant.locked,
                  icon: AppIcons.lock,
                ),
                GdrChip('Superficie', variant: GdrChipVariant.surface),
              ],
            ),
            const SectionTitle('Tarjetas (§8.4)'),
            const GdrCard(child: Text('Estándar: borde y sombra')),
            GdrCard.hero(
              child: Text(
                'Héroe: una sola por pantalla',
                style: AppText.titleTile.copyWith(color: AppColors.onDark),
              ),
            ),
            const GdrCard.compact(child: Text('Compacta: retículas y listas')),
            const GdrCard(
              variant: GdrCardVariant.highlighted,
              child: Text('Resaltada: lo elegido o propio'),
            ),
            const SectionTitle('Progreso y filtros (§8.7, §8.8)'),
            const GdrProgressBar(value: 0.6, semanticLabel: '6 de 10'),
            const GdrSegmentedProgress(
              total: 4,
              completed: 2,
              semanticLabel: '2 de 4 pasos',
            ),
            GdrSegmentedFilters<String>(
              options: const [
                GdrFilterOption('todos', 'Todos'),
                GdrFilterOption('sur', 'Sur'),
                GdrFilterOption('norte', 'Norte'),
              ],
              selected: _filter,
              onSelected: (value) => setState(() => _filter = value),
              padding: EdgeInsets.zero,
            ),
            const GdrRow(
              children: [
                GdrMetric(
                  value: '14.2',
                  unit: 'm³/s',
                  label: 'caudal (ejemplo)',
                ),
                GdrMetric(value: '1.240', unit: 'XP', label: 'Gotas XP'),
              ],
            ),
            const SectionTitle('Cajas de información'),
            const InfoBox(title: 'Información', message: 'Contexto o ayuda.'),
            const InfoBox(
              tone: InfoBoxTone.safety,
              title: 'Seguridad',
              message: 'Desde un lugar seguro y con una persona adulta.',
            ),
            const InfoBox(
              tone: InfoBoxTone.success,
              title: '¡Correcto!',
              message: 'Retroalimentación de acierto.',
            ),
            const InfoBox(
              tone: InfoBoxTone.warning,
              title: 'Atención',
              message: 'Retroalimentación amable.',
            ),
            const MoreInfo(child: Text('Nivel 2 de lectura (plan §2.2).')),
            const SectionTitle('Formulario (§8.9)'),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const GdrFieldLabel('Campo obligatorio'),
                TextField(decoration: gdrInputDecoration(hint: 'Escribe aquí')),
                const SizedBox(height: AppSpace.md),
                const GdrFieldLabel('Opciones', required: false),
                Wrap(
                  spacing: AppSpace.xs,
                  runSpacing: AppSpace.xs,
                  children: [
                    for (final option in ['basura', 'olor'])
                      GdrChoicePill(
                        label: option == 'basura' ? 'Basura' : 'Mal olor',
                        icon: option == 'basura'
                            ? AppIcons.pollution
                            : AppIcons.smell,
                        selected: _pill == option,
                        onTap: () => setState(() => _pill = option),
                      ),
                  ],
                ),
                GdrCheckbox(
                  value: _checked,
                  onChanged: (value) => setState(() => _checked = value),
                  label: 'Casilla de confirmación',
                ),
                const GdrUploadZone(
                  icon: AppIcons.sparkles,
                  title: 'Zona de carga',
                  helper: 'Borde discontinuo teal',
                ),
              ],
            ),
            const SectionTitle('Insignias (§8.12)'),
            const BadgeGrid([
              BadgeStatus(
                id: 'a',
                name: 'Lograda',
                description: '',
                iconName: 'trophy',
                state: BadgeState.unlocked,
                current: 1,
                target: 1,
              ),
              BadgeStatus(
                id: 'b',
                name: 'En progreso',
                description: '',
                iconName: 'book',
                state: BadgeState.inProgress,
                current: 1,
                target: 3,
              ),
            ]),
            const SectionTitle('Mascota y estados (enmienda E-01)'),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [Mascot(size: 72), Mascot(size: 72, onDark: true)],
            ),
            const LoadingView(),
            const ErrorView(error: NetworkFailure()),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: AppRadius.brMd,
              border: AppBorders.standard,
            ),
          ),
          const SizedBox(height: 2),
          Text(name, style: AppText.helper),
        ],
      ),
    );
  }
}
