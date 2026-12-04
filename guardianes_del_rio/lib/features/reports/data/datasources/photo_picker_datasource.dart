import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Cámara o galería con `image_picker`, y la copia en el almacenamiento de la
/// app (ADR-0023). La foto se achica en el teléfono: 1600 px y calidad 75,
/// unos 300 KB, para subirla con datos móviles. Lanza la excepción del SDK.
final class PhotoPickerDataSource {
  PhotoPickerDataSource({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const _folder = 'report_photos';

  /// La ruta de la copia, o `null` si se canceló.
  Future<String?> pick({required bool camera}) async {
    final picked = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 75,
      // La cámara trasera: se fotografía el río, nunca a personas.
      preferredCameraDevice: CameraDevice.rear,
    );
    if (picked == null) return null;
    final base = await getApplicationSupportDirectory();
    final folder = Directory('${base.path}/$_folder');
    await folder.create(recursive: true);
    final extension = picked.name.toLowerCase().endsWith('.png')
        ? 'png'
        : 'jpg';
    final copy =
        '${folder.path}/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await picked.saveTo(copy);
    return copy;
  }

  Future<void> delete(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
