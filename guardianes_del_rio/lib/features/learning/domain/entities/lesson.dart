/// Dificultad de una lección o pregunta.
enum Difficulty { easy, medium, hard }

/// Lo que se necesita para listar lecciones (tarjetas de un hub), sin pasos.
final class LessonSummary {
  const LessonSummary({
    required this.id,
    required this.title,
    required this.difficulty,
    required this.order,
    this.riverId,
    this.sectorId,
    this.coverImageUrl,
  });

  final String id;
  final String title;
  final Difficulty difficulty;
  final int order;
  final String? riverId;
  final String? sectorId;
  final String? coverImageUrl;
}

/// Unidad de contenido educativo (DATA_MODEL.md, Lesson). Los pasos van
/// embebidos y ya ordenados; el cliente solo ve lecciones publicadas.
final class Lesson {
  Lesson({
    required this.id,
    required this.title,
    required this.difficulty,
    required this.order,
    required List<LessonStep> steps,
    this.riverId,
    this.sectorId,
    this.coverImageUrl,
  }) : steps = List.unmodifiable(steps),
       assert(steps.isNotEmpty, 'Una lección publicada tiene al menos 1 paso');

  final String id;
  final String title;
  final Difficulty difficulty;
  final int order;
  final List<LessonStep> steps;
  final String? riverId;
  final String? sectorId;
  final String? coverImageUrl;

  /// IDs de todas las preguntas de la lección, en orden de aparición.
  List<String> get questionIds => [
    for (final step in steps)
      if (step case QuestionBlockStep(:final questionIds)) ...questionIds,
  ];

  LessonSummary get summary => LessonSummary(
    id: id,
    title: title,
    difficulty: difficulty,
    order: order,
    riverId: riverId,
    sectorId: sectorId,
    coverImageUrl: coverImageUrl,
  );
}

/// Paso de una lección. El tipo determina qué campos tiene.
sealed class LessonStep {
  const LessonStep();
}

/// Texto en dos niveles de lectura (plan §2.2): [text] es el nivel 1 (2 a 4
/// frases cortas, en lenguaje claro) y [moreInfo] el nivel 2 opcional
/// ("Saber más").
final class TextStep extends LessonStep {
  const TextStep(this.text, {this.moreInfo});

  final String text;
  final String? moreInfo;
}

/// Imagen con su descripción para el lector de pantalla (checklist §2.1).
final class ImageStep extends LessonStep {
  const ImageStep({required this.imageUrl, required this.altText});

  final String imageUrl;
  final String altText;
}

/// Bloque de preguntas (`lessons/{id}/questions/{questionId}`).
final class QuestionBlockStep extends LessonStep {
  QuestionBlockStep(List<String> questionIds)
    : questionIds = List.unmodifiable(questionIds),
      assert(questionIds.isNotEmpty);

  final List<String> questionIds;
}
