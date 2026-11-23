import 'dart:convert';
import 'dart:io';

import 'package:guardianes_del_rio/core/data/content/content_source.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/lesson_repository_impl.dart';
import 'package:guardianes_del_rio/features/learning/domain/repositories/lesson_repository.dart';

/// Las lecciones reales de `assets/content/lessons.json` (ADR-0019), con el
/// repositorio de la app. El archivo se lee del disco de forma síncrona: los
/// tests de widgets no tienen que esperar E/S real dentro de `testWidgets`.
LessonRepository packagedLessonRepository() =>
    LessonRepositoryImpl(_PackagedLessons());

final class _PackagedLessons implements ContentSource {
  static final Object? _lessons = jsonDecode(
    File('assets/content/lessons.json').readAsStringSync(),
  );

  @override
  Future<Object?> load(String name) async {
    if (name != 'lessons') throw StateError('Solo hay lecciones, no "$name"');
    return _lessons;
  }
}
