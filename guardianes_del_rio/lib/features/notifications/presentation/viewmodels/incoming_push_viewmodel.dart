import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/incoming_push.dart';
import '../../notifications_providers.dart';

/// Los avisos que llegan con la app abierta: el sistema no los muestra, así
/// que los muestra `ForegroundPushListener` (ADR-0037).
class ForegroundPushViewModel extends StreamNotifier<IncomingPush> {
  @override
  Stream<IncomingPush> build() =>
      ref.watch(watchForegroundPushUseCaseProvider)();
}

final foregroundPushViewModelProvider =
    StreamNotifierProvider<ForegroundPushViewModel, IncomingPush>(
      ForegroundPushViewModel.new,
    );

/// Los avisos que la persona tocó en la bandeja: llevan a su pantalla.
class OpenedPushViewModel extends StreamNotifier<IncomingPush> {
  @override
  Stream<IncomingPush> build() => ref.watch(watchOpenedPushUseCaseProvider)();
}

final openedPushViewModelProvider =
    StreamNotifierProvider<OpenedPushViewModel, IncomingPush>(
      OpenedPushViewModel.new,
    );
