import 'package:shared_preferences/shared_preferences.dart';

/// Récords en `shared_preferences`. La cuenta va en la clave para que un
/// teléfono compartido no mezcle los récords de cada persona (plan §2.5).
final class BestScoreLocalSource {
  const BestScoreLocalSource(this._preferences);

  final SharedPreferences _preferences;

  static String key(String uid, String activityId) =>
      'best_score.$uid.$activityId';

  int? read(String uid, String activityId) =>
      _preferences.getInt(key(uid, activityId));

  /// Lanza [StateError] si el teléfono no lo pudo guardar.
  Future<void> write(String uid, String activityId, int score) async {
    if (!await _preferences.setInt(key(uid, activityId), score)) {
      throw StateError('No se guardó el récord de $activityId');
    }
  }
}
