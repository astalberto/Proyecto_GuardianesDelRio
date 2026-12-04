import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../../core/error/failure.dart';
import '../../domain/repositories/report_photo_repository.dart';
import '../datasources/photo_picker_datasource.dart';

/// La foto con la cámara o la galería del teléfono.
final class DeviceReportPhotoRepository implements ReportPhotoRepository {
  const DeviceReportPhotoRepository(this._picker);

  final PhotoPickerDataSource _picker;

  @override
  bool get isAvailable => true;

  @override
  Future<String?> pick(PhotoSource source) async {
    try {
      return await _picker.pick(camera: source == PhotoSource.camera);
    } on PlatformException catch (error) {
      debugPrint('No se pudo tomar la foto: $error');
      throw ValidationFailure(
        error.code.contains('denied')
            ? 'Para tomar la foto, permite el acceso a la cámara o a tus '
                  'fotos en los ajustes del teléfono.'
            : 'No pudimos abrir la cámara ni la galería.',
        field: 'photo',
      );
    } on Exception catch (error) {
      debugPrint('No se pudo guardar la foto: $error');
      throw const ValidationFailure(
        'No pudimos guardar la foto en el teléfono.',
        field: 'photo',
      );
    }
  }

  @override
  Future<void> discard(String path) async {
    try {
      await _picker.delete(path);
    } on Exception catch (error) {
      debugPrint('No se pudo borrar la foto $path: $error'); // no bloquea
    }
  }
}

/// Donde no hay cámara (la web de desarrollo): el reporte va sin foto.
final class NoReportPhotoRepository implements ReportPhotoRepository {
  const NoReportPhotoRepository();

  @override
  bool get isAvailable => false;

  @override
  Future<String?> pick(PhotoSource source) async => null;

  @override
  Future<void> discard(String path) async {}
}
