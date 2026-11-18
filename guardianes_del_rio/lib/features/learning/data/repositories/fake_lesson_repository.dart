import '../../../../core/error/failure.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/entities/question.dart';
import '../../domain/repositories/lesson_repository.dart';

/// Lecciones simuladas con contenido del periódico del taller (sectores A3 y
/// C1, juegos A5 y C7 de `firebase/seeds/`). Sirve para desarrollar pantallas
/// sin Firestore (CONTRIBUTING.md §6).
///
/// Contenido de prueba: falta la revisión docente (plan §2.2) antes de
/// llevarlo a un seed real.
final class FakeLessonRepository implements LessonRepository {
  FakeLessonRepository({this.latency = const Duration(milliseconds: 300)});

  /// Retardo simulado para ver los estados de carga. Con `Duration.zero`
  /// (tests) responde sin crear timers.
  final Duration latency;

  @override
  Future<List<LessonSummary>> getLessons({String? riverId}) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final lessons =
        _lessons.values
            .where((lesson) => riverId == null || lesson.riverId == riverId)
            .map((lesson) => lesson.summary)
            .toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    return lessons;
  }

  @override
  Future<Lesson> getLesson(String lessonId) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return _lessonOrThrow(lessonId);
  }

  @override
  Future<List<Question>> getQuestions(String lessonId) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final lesson = _lessonOrThrow(lessonId);
    return [for (final id in lesson.questionIds) _questions[id]!];
  }

  Lesson _lessonOrThrow(String lessonId) =>
      _lessons[lessonId] ??
      (throw NotFoundFailure('No existe la lección "$lessonId"'));
}

final Map<String, Lesson> _lessons = {
  for (final lesson in [
    Lesson(
      id: 'leccion-malacatos-1',
      title: 'El río Malacatos y el parque La Tebaida',
      riverId: 'malacatos',
      sectorId: 'A3',
      difficulty: Difficulty.easy,
      order: 1,
      steps: [
        const TextStep(
          'El río Malacatos entra a Loja por el sur. '
          'En La Tebaida pasa junto a un parque largo y verde. '
          'Allí las familias caminan, juegan y hacen deporte.',
          moreInfo:
              'El Parque Lineal La Tebaida une el cauce del río Malacatos con '
              'áreas verdes y senderos. Conecta tres barrios: La Tebaida, '
              'La Argelia y Los Geranios. El 70 % del suelo del sector es '
              'residencial.',
        ),
        const TextStep(
          'Cuando llueve mucho, el río crece y se sale de su camino. '
          'El agua deja lodo y basura en el parque. '
          'Si el río está crecido, míralo de lejos y con una persona adulta.',
          moreInfo:
              'Las zonas bajas del parque, cerca del nivel del agua, se '
              'inundan en época de lluvias. El Municipio construyó un '
              '"desarenador", una pequeña represa, pero no alcanza a controlar '
              'las crecidas fuertes.',
        ),
        const TextStep(
          '¿Sabías que el árbol que más vas a ver en el parque es el sauce? '
          'Sus ramas cuelgan hacia el agua y dan sombra.',
          moreInfo:
              'El sauce (Salix humboldtiana) es la especie que más abunda. '
              'También hay especies introducidas, como el eucalipto '
              '(Eucalyptus globulus) y la palma de abanico '
              '(Washingtonia filifera).',
        ),
        QuestionBlockStep(['q-tebaida-visitas', 'q-crecida-segura', 'q-sauce']),
      ],
    ),
    Lesson(
      id: 'leccion-zamora-1',
      title: 'El río Zamora y el Parque Jipiro',
      riverId: 'zamora',
      sectorId: 'C1',
      difficulty: Difficulty.easy,
      order: 2,
      steps: [
        const TextStep(
          'El Parque Jipiro está en el norte de Loja. '
          'Lo cruza el río Jipiro, que llega hasta el río Zamora. '
          'El Zamora es el río más grande del valle.',
          moreInfo:
              'El río Jipiro es un afluente del río Zamora, el más caudaloso '
              'del valle. La laguna del parque es refugio de aves, pero en '
              'época de lluvias acumula residuos y agua contaminada.',
        ),
        const TextStep(
          'En el parque crecen árboles nativos: guayacán, cedro y aliso. '
          'Dan sombra y casa a muchas aves.',
          moreInfo:
              'El guayacán, el cedro, el aliso y la sangre de drago son '
              'especies nativas que forman el paisaje del parque, el principal '
              'pulmón verde de Loja.',
        ),
        const TextStep(
          'Las plantas de la orilla protegen al río. '
          'Tú también puedes ayudar: no botes basura y cuida los árboles.',
          moreInfo: 'Cuidar el río Zamora es proteger la vida y la identidad de Loja.',
        ),
        QuestionBlockStep([
          'q-jipiro-llega',
          'q-rio-cuidado',
          'q-vegetacion',
          'q-responsables',
        ]),
      ],
    ),
    Lesson(
      id: 'leccion-inundaciones-1',
      title: '¿Por qué se inundan las calles de Loja?',
      difficulty: Difficulty.medium,
      order: 3,
      steps: [
        const TextStep(
          'Loja creció mucho en pocos años. '
          'Ahora hay más casas, calles y carros cerca de los ríos. '
          'Por eso el agua de lluvia tiene menos espacio para correr.',
          moreInfo:
              'El periódico del taller señala seis causas: crecimiento '
              'poblacional, urbanización de la ciudad, canalización del río, '
              'vehículos, contaminación acelerada y cambio climático.',
        ),
        const TextStep(
          'La basura en el río tapa su camino. '
          'Cuando llueve, el agua se desborda más rápido. '
          'Si no botas basura, ayudas a que el río fluya.',
        ),
        QuestionBlockStep(['q-desborde']),
      ],
    ),
  ])
    lesson.id: lesson,
};

final Map<String, Question> _questions = {
  for (final question in [
    // Del quiz del periódico (juego A5).
    Question(
      id: 'q-tebaida-visitas',
      text: '¿Por qué muchas personas visitan el río cerca de La Tebaida?',
      type: QuestionType.multipleChoice,
      options: [
        'Porque es un lugar de pesca',
        'Porque hay comercio y recreación',
        'Porque hay cascadas',
      ],
      correctIndex: 1,
      feedbackCorrect: '¡Muy bien! Allí hay un mercado y un parque para jugar.',
      feedbackWrong: '¡Casi! Piensa en el mercado y el parque que están cerca.',
      difficulty: Difficulty.easy,
      tags: ['malacatos', 'A3'],
    ),
    Question(
      id: 'q-crecida-segura',
      text: 'Cuando el río está crecido, es seguro jugar cerca de él.',
      type: QuestionType.trueFalse,
      options: ['Verdadero', 'Falso'],
      correctIndex: 1,
      feedbackCorrect:
          '¡Exacto! Con el río crecido, míralo de lejos y con una persona '
          'adulta.',
      feedbackWrong:
          '¡Casi! El río crecido es peligroso: míralo de lejos y con una '
          'persona adulta.',
      difficulty: Difficulty.easy,
      tags: ['malacatos'],
    ),
    Question(
      id: 'q-sauce',
      text: '¿Qué árbol es el que más se ve en el parque La Tebaida?',
      type: QuestionType.multipleChoice,
      options: ['El sauce', 'La palmera', 'El cactus'],
      correctIndex: 0,
      feedbackCorrect: '¡Muy bien! El sauce da sombra junto al agua.',
      feedbackWrong: '¡Casi! Es un árbol con ramas que cuelgan hacia el agua.',
      difficulty: Difficulty.easy,
      tags: ['malacatos', 'A3'],
    ),
    Question(
      id: 'q-jipiro-llega',
      text: '¿A qué río llega el río Jipiro?',
      type: QuestionType.multipleChoice,
      options: ['Al río Malacatos', 'Al río Zamora', 'Al río Catamayo'],
      correctIndex: 1,
      feedbackCorrect: '¡Muy bien! El Jipiro llega al Zamora, el más grande.',
      feedbackWrong: '¡Casi! Es el río más grande del valle de Loja.',
      difficulty: Difficulty.easy,
      tags: ['zamora', 'jipiro', 'C1'],
    ),
    // Del verdadero o falso del periódico (juego C7).
    Question(
      id: 'q-rio-cuidado',
      text: 'El río no necesita cuidado humano.',
      type: QuestionType.trueFalse,
      options: ['Verdadero', 'Falso'],
      correctIndex: 1,
      feedbackCorrect: '¡Exacto! El río necesita que todos lo cuidemos.',
      feedbackWrong: '¡Casi! El río sí necesita nuestro cuidado.',
      difficulty: Difficulty.easy,
      tags: ['zamora'],
    ),
    Question(
      id: 'q-vegetacion',
      text: 'La vegetación ayuda a proteger el río.',
      type: QuestionType.trueFalse,
      options: ['Verdadero', 'Falso'],
      correctIndex: 0,
      feedbackCorrect: '¡Exacto! Las plantas de la orilla lo protegen.',
      feedbackWrong: '¡Casi! Las plantas de la orilla sí protegen al río.',
      difficulty: Difficulty.easy,
      tags: ['zamora'],
    ),
    Question(
      id: 'q-responsables',
      text: 'Todos somos responsables de cuidar el río.',
      type: QuestionType.trueFalse,
      options: ['Verdadero', 'Falso'],
      correctIndex: 0,
      feedbackCorrect: '¡Exacto! Tú también eres guardián del río.',
      feedbackWrong: '¡Casi! Cuidar el río es tarea de todos, también tuya.',
      difficulty: Difficulty.easy,
      tags: ['zamora'],
    ),
    Question(
      id: 'q-desborde',
      text: '¿Qué hace que el río se desborde más rápido cuando llueve?',
      type: QuestionType.multipleChoice,
      options: [
        'La basura que tapa su camino',
        'Los árboles de la orilla',
        'Los pájaros del parque',
      ],
      correctIndex: 0,
      feedbackCorrect: '¡Muy bien! Sin basura, el agua corre mejor.',
      feedbackWrong: '¡Casi! Piensa en lo que tapa el camino del agua.',
      difficulty: Difficulty.medium,
    ),
  ])
    question.id: question,
};
