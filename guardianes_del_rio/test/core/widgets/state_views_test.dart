import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_button.dart';
import 'package:guardianes_del_rio/core/widgets/state_views.dart';

void main() {
  Widget host(Widget child, {bool reduceMotion = false}) => MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Scaffold(body: ListView(children: [child])),
      ),
    ),
  );

  test('friendlyError no muestra detalles técnicos', () {
    expect(
      friendlyError(const NetworkFailure()).title,
      'Parece que no hay conexión',
    );
    expect(
      friendlyError(const NotFoundFailure('lessons/x')).title,
      'No encontramos esto',
    );
    final generic = friendlyError(StateError('Bad state: null check'));
    expect(generic.title, 'Algo no salió bien');
    expect(generic.message, isNot(contains('null')));
  });

  testWidgets('ErrorView ofrece reintentar como única acción primaria', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      host(ErrorView(error: const NetworkFailure(), onRetry: () => retries++)),
    );

    expect(find.text('Parece que no hay conexión'), findsOneWidget);
    expect(find.byType(GdrButton), findsOneWidget);
    await tester.tap(find.text('Intentar otra vez'));
    expect(retries, 1);
  });

  testWidgets('LoadingView respeta "reducir movimiento"', (tester) async {
    await tester.pumpWidget(host(const LoadingView()));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpWidget(host(const LoadingView(), reduceMotion: true));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Cargando…'), findsOneWidget);
  });

  testWidgets('AsyncValueView: carga, error y datos', (tester) async {
    Widget view(AsyncValue<int> value) => host(
      AsyncValueView<int>(value: value, data: (n) => Text('dato $n')),
      reduceMotion: true,
    );

    await tester.pumpWidget(view(const AsyncLoading()));
    expect(find.text('Cargando…'), findsOneWidget);

    await tester.pumpWidget(
      view(AsyncError(const NetworkFailure(), StackTrace.empty)),
    );
    expect(find.text('Parece que no hay conexión'), findsOneWidget);

    await tester.pumpWidget(view(const AsyncData(7)));
    expect(find.text('dato 7'), findsOneWidget);
  });
}
