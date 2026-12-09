import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Los reportes de cada cuenta en `shared_preferences`, como una lista JSON
/// por `uid`, para que un teléfono compartido no mezcle los de cada persona.
final class ReportLocalSource {
  const ReportLocalSource(this._preferences);

  final SharedPreferences _preferences;

  static String _key(String uid) => 'local_reports_v1_$uid';

  List<Map<String, dynamic>> read(String uid) {
    final stored = _preferences.getString(_key(uid));
    if (stored == null) return [];
    return [
      for (final item in jsonDecode(stored) as List)
        item as Map<String, dynamic>,
    ];
  }

  Future<void> write(String uid, List<Map<String, Object?>> reports) =>
      _preferences.setString(_key(uid), jsonEncode(reports));
}
