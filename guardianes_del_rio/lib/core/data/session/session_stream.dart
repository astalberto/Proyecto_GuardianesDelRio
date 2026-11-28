import 'dart:async';

/// Valor actual y luego cada cambio, sin huecos: al escuchar se toma el valor
/// y se suscribe a los cambios en el mismo instante, así que un cambio
/// inmediato nunca se pierde.
Stream<T> currentThenChanges<T>(T Function() current, Stream<T> changes) {
  StreamSubscription<T>? subscription;
  late final StreamController<T> controller;
  controller = StreamController<T>(
    onListen: () {
      controller.add(current());
      subscription = changes.listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      );
    },
    onCancel: () => subscription?.cancel(),
  );
  return controller.stream;
}
