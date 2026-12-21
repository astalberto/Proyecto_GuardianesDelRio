import 'package:shared_preferences/shared_preferences.dart';

/// El apodo que alguien eligió al registrarse y que la API todavía no guardó
/// (ADR-0043). Con la API dormida, el registro termina antes de que responda:
/// sin esto quedaría el apodo que propone el servidor.
///
/// Uno por cuenta, para no ponérselo a otra en un teléfono compartido.
final class PendingAliasSource {
  const PendingAliasSource(this._preferences);

  static const _prefix = 'pending_alias_v1_';

  final SharedPreferences _preferences;

  String? read(String uid) => _preferences.getString('$_prefix$uid');

  Future<void> save(String uid, String alias) =>
      _preferences.setString('$_prefix$uid', alias);

  Future<void> clear(String uid) => _preferences.remove('$_prefix$uid');
}
