import '../entities/incoming_push.dart';

/// Los avisos push que llegan a la app (ADR-0036).
abstract interface class IncomingPushRepository {
  /// Los que llegan con la app abierta: el sistema no los muestra.
  Stream<IncomingPush> foreground();

  /// Los que la persona tocó en la bandeja, también el que abrió la app.
  Stream<IncomingPush> opened();
}
