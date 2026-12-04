import '../../../../core/data/api/api_client.dart';

/// `POST /reports/new` (API_CONTRACTS.md §4). Lanza [ApiException].
final class ReportApiDataSource {
  const ReportApiDataSource(this._client);

  final ApiClient _client;

  /// Envía solo lo que escribió el usuario: el `uid`, el estado y `createdAt`
  /// los pone el servidor. [id] lo genera el teléfono: si el envío se repite,
  /// la API devuelve el reporte que ya guardó. Devuelve el reporte del servidor.
  Future<Map<String, dynamic>> create({
    required String id,
    required String category,
    required String sectorId,
    required DateTime clientCreatedAt,
    String? description,
    String? photoUrl,
  }) => _client.post(
    '/reports/new',
    body: {
      'id': id,
      'clientCreatedAt': clientCreatedAt.toUtc().toIso8601String(),
      'category': category,
      'sectorId': sectorId,
      'description': ?description,
      'photoUrl': ?photoUrl,
    },
  );

  /// `POST /reports/upload-signature` (ADR-0023): la firma para subir la foto
  /// del reporte [reportId] a Cloudinary. 503 `photo_uploads_disabled` o
  /// `photo_uploads_unconfigured` si las fotos están apagadas.
  Future<Map<String, dynamic>> uploadSignature(String reportId) =>
      _client.post('/reports/upload-signature', body: {'reportId': reportId});
}
