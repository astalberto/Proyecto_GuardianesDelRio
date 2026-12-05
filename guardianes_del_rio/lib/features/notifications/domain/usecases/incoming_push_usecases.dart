import '../entities/incoming_push.dart';
import '../repositories/incoming_push_repository.dart';

/// Los avisos que llegan con la app abierta, sin los vacíos.
final class WatchForegroundPushUseCase {
  const WatchForegroundPushUseCase(this._push);

  final IncomingPushRepository _push;

  Stream<IncomingPush> call() => _push.foreground().where(
    (push) => (push.title ?? push.body ?? '').trim().isNotEmpty,
  );
}

/// Los avisos que la persona tocó y que llevan a una pantalla.
final class WatchOpenedPushUseCase {
  const WatchOpenedPushUseCase(this._push);

  final IncomingPushRepository _push;

  Stream<IncomingPush> call() =>
      _push.opened().where((push) => push.kind != PushKind.other);
}
