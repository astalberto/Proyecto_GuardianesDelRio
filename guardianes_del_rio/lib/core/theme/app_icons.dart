import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Íconos de la app: lineales y de trazo redondeado (estándar §7.1).
///
/// Las pantallas usan estos nombres por función y no el paquete directamente,
/// así cambiar de set de íconos toca un solo archivo.
abstract final class AppIcons {
  // Navegación
  static const home = LucideIcons.house;
  static const map = LucideIcons.map;
  static const scan = LucideIcons.scanLine;

  /// La pestaña Retos (ADR-0028) y lo que lleva a ella.
  static const play = LucideIcons.puzzle;
  static const profile = LucideIcons.userRound;
  static const settings = LucideIcons.settings;
  static const chevronRight = LucideIcons.chevronRight;
  static const chevronDown = LucideIcons.chevronDown;

  /// Regreso del encabezado interno (§8.3).
  static const back = LucideIcons.arrowLeft;
  static const close = LucideIcons.x;

  // Marca y progreso
  static const drop = LucideIcons.droplet;
  static const sprout = LucideIcons.sprout;
  static const streak = LucideIcons.flame;
  static const trophy = LucideIcons.trophy;
  static const medal = LucideIcons.medal;
  static const star = LucideIcons.star;
  static const lock = LucideIcons.lock;
  static const target = LucideIcons.target;
  static const clock = LucideIcons.clock;
  static const check = LucideIcons.check;
  static const checkCircle = LucideIcons.circleCheck;
  static const wrongCircle = LucideIcons.circleX;
  static const sparkles = LucideIcons.sparkles;

  // Contenido
  static const book = LucideIcons.bookOpen;
  static const data = LucideIcons.activity;
  static const trend = LucideIcons.trendingUp;
  static const leaf = LucideIcons.leaf;
  static const tree = LucideIcons.trees;
  static const bird = LucideIcons.bird;
  static const waves = LucideIcons.waves;
  static const quote = LucideIcons.messageCircle;
  static const idea = LucideIcons.lightbulb;
  static const info = LucideIcons.info;
  static const pin = LucideIcons.mapPin;
  static const route = LucideIcons.route;
  static const explore = LucideIcons.compass;
  static const help = LucideIcons.circleHelp;
  static const photo = LucideIcons.image;
  static const camera = LucideIcons.camera;

  // Mapa
  static const zoomIn = LucideIcons.plus;
  static const zoomOut = LucideIcons.minus;
  static const fitMap = LucideIcons.maximize;

  // Temas ambientales y reportes
  static const flood = LucideIcons.cloudRain;
  static const pollution = LucideIcons.trash2;
  static const landslide = LucideIcons.mountain;
  static const smell = LucideIcons.wind;
  static const sewage = LucideIcons.biohazard;
  static const debris = LucideIcons.construction;
  static const report = LucideIcons.megaphone;
  static const reports = LucideIcons.clipboardList;
  static const reportDone = LucideIcons.clipboardCheck;
  static const warning = LucideIcons.triangleAlert;
  static const shield = LucideIcons.shieldCheck;

  /// Llamar al 911 y abrir una página oficial fuera de la app.
  static const phone = LucideIcons.phone;
  static const externalLink = LucideIcons.externalLink;
  static const recycle = LucideIcons.recycle;

  /// Ícono de un dato que llega por nombre (insignias en `gamification.json`).
  // Retos (ADR-0024 y ADR-0028): tipos de actividad, controles y lo que
  // aparece en ellos.
  static const wordSearch = LucideIcons.textSearch;
  static const crossword = LucideIcons.grid3x3;
  static const riverCleaner = LucideIcons.recycle;
  static const mythOrFact = LucideIcons.scale;
  static const estimate = LucideIcons.gauge;
  static const arrowDown = LucideIcons.arrowDown;
  static const arrowRight = LucideIcons.arrowRight;
  static const restart = LucideIcons.rotateCcw;
  static const fish = LucideIcons.fish;
  static const bottle = LucideIcons.milk;
  static const bag = LucideIcons.shoppingBag;
  static const tire = LucideIcons.lifeBuoy;
  static const can = LucideIcons.cupSoda;

  // Destapa el puente, Antes de que llegue al río y Ribera viva (ADR-0038).
  static const bridge = LucideIcons.bridge;
  static const hazardDrain = LucideIcons.batteryWarning;
  static const riverbank = LucideIcons.shrub;
  static const battery = LucideIcons.batteryLow;
  static const pill = LucideIcons.pill;
  static const cookingOil = LucideIcons.cookingPot;
  static const fruitPeel = LucideIcons.banana;
  static const flower = LucideIcons.flower;
  static const smallMammal = LucideIcons.rabbit;
  static const axe = LucideIcons.axe;
  static const wall = LucideIcons.brickWall;
  static const fence = LucideIcons.fence;

  /// Ícono por el nombre que trae el contenido (insignias y juegos). Si el
  /// nombre no se conoce, una estrella: el texto siempre acompaña al ícono.
  static IconData byName(String name) => switch (name) {
    'trophy' => trophy,
    'medal' => medal,
    'book' => book,
    'droplet' => drop,
    'scan' => scan,
    'rain' => flood,
    'trash' => pollution,
    'sewage' => sewage,
    'debris' => debris,
    'smell' => smell,
    'tree' => tree,
    'bird' => bird,
    'leaf' => leaf,
    'sprout' => sprout,
    'waves' => waves,
    'mountain' => landslide,
    'route' => route,
    'shield' => shield,
    'recycle' => recycle,
    'fish' => fish,
    'bottle' => bottle,
    'bag' => bag,
    'tire' => tire,
    'can' => can,
    'report' => report,
    'warning' => warning,
    'check' => checkCircle,
    'cross' => wrongCircle,
    'bridge' => bridge,
    'battery' => battery,
    'pill' => pill,
    'oil' => cookingOil,
    'peel' => fruitPeel,
    'flower' => flower,
    'rabbit' => smallMammal,
    'axe' => axe,
    'wall' => wall,
    'fence' => fence,
    'shrub' => riverbank,
    _ => star,
  };
}
