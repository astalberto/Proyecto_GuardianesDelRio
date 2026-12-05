import 'package:firebase_messaging/firebase_messaging.dart';

/// Lo que importa de un mensaje de FCM: su título, su texto y su `data`.
typedef PushPayload = ({
  String? title,
  String? body,
  Map<String, dynamic> data,
});

/// Los mensajes que llegan a la app (ADR-0036). Con la app abierta FCM no
/// muestra la notificación: la app la recibe por [foreground].
class FcmMessageDataSource {
  FcmMessageDataSource([FirebaseMessaging? messaging])
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  Stream<PushPayload> foreground() => FirebaseMessaging.onMessage.map(_payload);

  /// El que abrió la app desde la bandeja (si la app estaba cerrada) y los
  /// que se tocan después con la app en segundo plano.
  Stream<PushPayload> opened() async* {
    final initial = await _messaging.getInitialMessage();
    if (initial != null) yield _payload(initial);
    yield* FirebaseMessaging.onMessageOpenedApp.map(_payload);
  }

  static PushPayload _payload(RemoteMessage message) => (
    title: message.notification?.title,
    body: message.notification?.body,
    data: message.data,
  );
}
