import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_source.dart';
import 'package:guardianes_del_rio/core/data/firebase/firestore_content_source.dart';
import 'package:mocktail/mocktail.dart';

final class _Bundled implements ContentSource {
  _Bundled(this.content);

  final Map<String, Object?> content;

  @override
  Future<Object?> load(String name) async => content[name];
}

class _MockFirestore extends Mock implements FirebaseFirestore {}

void main() {
  late FakeFirebaseFirestore firestore;
  final bundled = _Bundled({
    'sectors': [
      {'id': 'A1', 'schemaVersion': 1, 'name': 'Empaquetado'},
    ],
    'games': [
      {'id': 'A5', 'schemaVersion': 1, 'title': 'Empaquetado'},
    ],
    'lessons': [
      {
        'id': 'leccion-a',
        'schemaVersion': 1,
        'title': 'Empaquetado',
        'questions': <Object?>[],
      },
    ],
    'rivers': {'rivers': []},
  });

  setUp(() => firestore = FakeFirebaseFirestore());

  String nameOf(Object? documents) =>
      ((documents! as List).single as Map)['name'] as String;

  test('con la versión del contenido empaquetado, usa Firestore', () async {
    await firestore.collection('sectors').doc('A1').set({
      'id': 'A1',
      'schemaVersion': 1,
      'name': 'Desde Firestore',
    });

    final documents = await FirestoreContentSource(
      firestore,
      bundled,
    ).load('sectors');

    expect(nameOf(documents), 'Desde Firestore');
  });

  test('un documento con la forma vieja deja lo empaquetado', () async {
    // El seed crudo de antes: se puede leer, pero no trae schemaVersion.
    await firestore.collection('sectors').doc('A1').set({
      'id': 'A1',
      'name': 'Crudo',
    });

    final documents = await FirestoreContentSource(
      firestore,
      bundled,
    ).load('sectors');

    expect(nameOf(documents), 'Empaquetado');
  });

  test('con una versión distinta, deja lo empaquetado', () async {
    await firestore.collection('games').doc('A5').set({
      'id': 'A5',
      'schemaVersion': 2,
      'title': 'De otra versión',
    });

    final documents =
        await FirestoreContentSource(firestore, bundled).load('games') as List;

    expect((documents.single as Map)['title'], 'Empaquetado');
  });

  test('junta cada lección con las preguntas de su subcolección', () async {
    final lesson = firestore.collection('lessons').doc('leccion-a');
    await lesson.set({
      'id': 'leccion-a',
      'schemaVersion': 1,
      'title': 'Desde Firestore',
    });
    await lesson.collection('questions').doc('q-1').set({
      'id': 'q-1',
      'correctIndex': 0,
    });

    final documents = await FirestoreContentSource(
      firestore,
      bundled,
    ).load('lessons') as List;

    final loaded = documents.single as Map;
    expect(loaded['title'], 'Desde Firestore');
    expect(loaded['questions'], [
      {'id': 'q-1', 'correctIndex': 0},
    ]);
  });

  test('una colección vacía deja lo empaquetado', () async {
    final documents = await FirestoreContentSource(
      firestore,
      bundled,
    ).load('sectors');

    expect(nameOf(documents), 'Empaquetado');
  });

  test('los ríos siempre salen de lo empaquetado', () async {
    final firestore = _MockFirestore();

    final rivers = await FirestoreContentSource(
      firestore,
      bundled,
    ).load('rivers');

    expect(rivers, {'rivers': []});
    verifyNever(() => firestore.collection(any()));
  });

  test('si Firestore falla o no hay conexión, usa lo empaquetado', () async {
    final firestore = _MockFirestore();
    when(() => firestore.collection('sectors')).thenThrow(
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    );

    final documents = await FirestoreContentSource(
      firestore,
      bundled,
    ).load('sectors');

    expect(nameOf(documents), 'Empaquetado');
  });
}
