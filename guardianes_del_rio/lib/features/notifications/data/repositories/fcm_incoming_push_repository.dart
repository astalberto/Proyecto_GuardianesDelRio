import '../../domain/entities/incoming_push.dart';
import '../../domain/repositories/incoming_push_repository.dart';
import '../datasources/fcm_message_datasource.dart';

/// Los avisos de FCM como los entiende la app.
final class FcmIncomingPushRepository implements IncomingPushRepository {
  const FcmIncomingPushRepository(this._messages);

  final FcmMessageDataSource _messages;

  @override
  Stream<IncomingPush> foreground() => _messages.foreground().map(_push);

  @override
  Stream<IncomingPush> opened() => _messages.opened().map(_push);

  static IncomingPush _push(PushPayload payload) => IncomingPush(
    kind: PushKind.fromType(payload.data['type'] as String?),
    title: payload.title,
    body: payload.body,
  );
}

/// Sin push (web de desarrollo, sin Firebase): no llega nada.
final class NoIncomingPushRepository implements IncomingPushRepository {
  const NoIncomingPushRepository();

  @override
  Stream<IncomingPush> foreground() => const Stream.empty();

  @override
  Stream<IncomingPush> opened() => const Stream.empty();
}
