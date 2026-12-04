import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../../core/data/api/api_client.dart';

/// La copia de la foto ya no está en el teléfono.
final class MissingPhotoException implements Exception {
  const MissingPhotoException(this.path);

  final String path;
}

/// Sube la foto directo a Cloudinary con la firma de
/// `POST /reports/upload-signature` (ADR-0023). Manda justo los campos
/// firmados: si cambia alguno, Cloudinary la rechaza. Lanza [ApiException].
final class CloudinaryUploadDataSource {
  CloudinaryUploadDataSource({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  /// Devuelve la `secure_url` de la foto subida. Lanza
  /// [MissingPhotoException] si la copia ya no está.
  Future<String> upload({
    required Map<String, dynamic> signature,
    required String path,
  }) async {
    if (!await File(path).exists()) throw MissingPhotoException(path);
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse(signature['uploadUrl'] as String),
          )
          ..fields.addAll({
            'api_key': signature['apiKey'] as String,
            'timestamp': '${signature['timestamp']}',
            'allowed_formats': signature['allowedFormats'] as String,
            'signature': signature['signature'] as String,
            if (signature['publicId'] case final String publicId)
              'public_id': publicId
            else
              'folder': signature['folder'] as String,
            if (signature['uploadPreset'] case final String preset)
              'upload_preset': preset,
          })
          ..files.add(await http.MultipartFile.fromPath('file', path));
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 60)),
      );
    } on SocketException catch (error) {
      throw ApiException(null, 'network', '$error');
    } on http.ClientException catch (error) {
      throw ApiException(null, 'network', '$error');
    } on Exception catch (error) {
      // TimeoutException y parecidos: se reintenta más tarde.
      throw ApiException(null, 'network', '$error');
    }
    final Object? json;
    try {
      json = jsonDecode(response.body);
    } on FormatException {
      throw ApiException(response.statusCode, 'bad_response', 'Cloudinary');
    }
    final url = json is Map<String, dynamic> ? json['secure_url'] : null;
    if (response.statusCode == 200 && url is String) return url;
    final error = json is Map<String, dynamic> ? json['error'] : null;
    throw ApiException(
      response.statusCode,
      'photo_upload_rejected',
      (error is Map<String, dynamic> ? error['message'] : null) as String? ??
          'HTTP ${response.statusCode}',
    );
  }
}
