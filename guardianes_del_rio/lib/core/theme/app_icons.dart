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
  static const play = LucideIcons.gamepad2;
  static const profile = LucideIcons.userRound;
  static const chevronRight = LucideIcons.chevronRight;
  static const chevronDown = LucideIcons.chevronDown;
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
  static const ranking = LucideIcons.usersRound;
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
  static const recycle = LucideIcons.recycle;

  /// Ícono de un dato que llega por nombre (insignias en `gamification.json`).
  // Juegos (ADR-0024): tipos de actividad, controles y lo que aparece en ellos.
  static const wordSearch = LucideIcons.textSearch;
  static const crossword = LucideIcons.grid3x3;
  static const detective = LucideIcons.scanSearch;
  static const spotErrors = LucideIcons.eye;
  static const matchLines = LucideIcons.link;
  static const visualChallenge = LucideIcons.palette;
  static const riverCleaner = LucideIcons.recycle;
  static const arrowUp = LucideIcons.arrowUp;
  static const arrowDown = LucideIcons.arrowDown;
  static const arrowLeft = LucideIcons.arrowLeft;
  static const arrowRight = LucideIcons.arrowRight;
  static const restart = LucideIcons.rotateCcw;
  static const fish = LucideIcons.fish;
  static const bottle = LucideIcons.milk;
  static const bag = LucideIcons.shoppingBag;
  static const tire = LucideIcons.lifeBuoy;
  static const can = LucideIcons.cupSoda;
  static const axe = LucideIcons.axe;
  static const wall = LucideIcons.brickWall;
  static const sewer = LucideIcons.circleDot;
  static const sun = LucideIcons.sun;
  static const heart = LucideIcons.heart;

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
    'axe' => axe,
    'wall' => wall,
    'sewer' => sewer,
    'sun' => sun,
    'heart' => heart,
    _ => star,
  };
}
