import 'api_client.dart';

/// `POST`, `PATCH` y `DELETE /me` (API_CONTRACTS.md §4, ADR-0026). Lanza
/// [ApiException].
final class AccountApi {
  const AccountApi(this._client);

  final ApiClient _client;

  /// Crea `users/{uid}` con un alias que propone el servidor; si ya existía,
  /// lo devuelve sin cambiarlo.
  Future<Map<String, dynamic>> ensure() => _client.post('/me');

  Future<Map<String, dynamic>> updateAlias(String alias) =>
      _client.patch('/me', body: {'alias': alias});

  Future<void> delete() => _client.delete('/me');
}
