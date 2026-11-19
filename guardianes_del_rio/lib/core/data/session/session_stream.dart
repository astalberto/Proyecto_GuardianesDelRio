import 'dart:async';

import '../../domain/repositories/session_repository.dart';

/// Estado actual y luego cada cambio, sin huecos: al escuchar se toma el
/// estado y se suscribe a los cambios en el mismo instante, así que un
/// cambio inmediato nunca se pierde.
Stream<SessionStatus> currentThenChanges(
  SessionStatus Function() current,
  Stream<SessionStatus> changes,
) {
  StreamSubscription<SessionStatus>? subscription;
  late final StreamController<SessionStatus> controller;
  controller = StreamController<SessionStatus>(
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
