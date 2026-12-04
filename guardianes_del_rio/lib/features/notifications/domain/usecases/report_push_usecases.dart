import 'package:flutter/foundation.dart';

import '../repositories/report_push_repository.dart';

/// Con cada cambio de sesión: una cuenta recibe el aviso de sus reportes y
/// un invitado o una sesión cerrada, no (ADR-0034). Un fallo no rompe nada:
/// se intenta otra vez en el próximo cambio o al abrir la app.
final class SyncReportPushUseCase {
  const SyncReportPushUseCase(this._push);

  final ReportPushRepository _push;

  Future<void> call({required String? uid, required bool isGuest}) async {
    try {
      if (uid != null && !isGuest) {
        await _push.follow(uid);
      } else {
        await _push.unfollow();
      }
    } on Object catch (error) {
      debugPrint('No se pudo actualizar el aviso de reportes: $error');
    }
  }
}
