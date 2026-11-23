import '../../../core/data/content/content_mappers.dart';
import '../domain/entities/lesson.dart';
import '../domain/entities/question.dart';

// Mapeos de las lecciones (ADR-0019). Vienen de `firebase/seeds/lessons/` con
// el exportador: el "Saber más" de cada paso ya trae el texto del periódico
// que cita, y las preguntas viajan junto a su lección (en Firestore están en
// `lessons/{id}/questions` y `FirestoreContentSource` las junta).

Lesson lessonFromJson(Json json) => Lesson(
  id: json['id'] as String,
  title: json['title'] as String,
  riverId: json['riverId'] as String?,
  sectorId: json['sectorId'] as String?,
  difficulty: _difficulty(json['difficulty'] as String),
  order: json['order'] as int,
  coverImageUrl: json['coverImageUrl'] as String?,
  steps: [
    for (final step in json['steps'] as List) _stepFromJson(step as Json),
  ],
);

/// Las preguntas de la lección [json], por su `id`.
Map<String, Question> questionsFromJson(Json json) => {
  for (final question in json['questions'] as List? ?? const [])
    (question as Json)['id'] as String: _questionFromJson(question),
};

LessonStep _stepFromJson(Json json) => switch (json['type']) {
  'text' => TextStep(
    json['text'] as String,
    moreInfo: json['moreInfo'] as String?,
  ),
  'image' => ImageStep(
    imageUrl: json['imageUrl'] as String,
    altText: json['altText'] as String,
  ),
  'question_block' => QuestionBlockStep(
    (json['questionIds'] as List).cast<String>(),
  ),
  final type => throw ArgumentError.value(type, 'type', 'Paso desconocido'),
};

Question _questionFromJson(Json json) => Question(
  id: json['id'] as String,
  text: json['text'] as String,
  type: switch (json['type']) {
    'multiple_choice' => QuestionType.multipleChoice,
    'true_false' => QuestionType.trueFalse,
    final type => throw ArgumentError.value(
      type,
      'type',
      'Pregunta desconocida',
    ),
  },
  options: (json['options'] as List).cast<String>(),
  correctIndex: json['correctIndex'] as int,
  feedbackCorrect: json['feedbackCorrect'] as String,
  feedbackWrong: json['feedbackWrong'] as String,
  difficulty: _difficulty(json['difficulty'] as String),
  tags: (json['tags'] as List?)?.cast<String>() ?? const [],
);

Difficulty _difficulty(String id) => Difficulty.values.firstWhere(
  (difficulty) => difficulty.name == id,
  orElse: () => throw ArgumentError.value(id, 'difficulty'),
);
