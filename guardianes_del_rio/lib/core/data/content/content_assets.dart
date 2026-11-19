import 'dart:convert';

import 'package:flutter/services.dart';

import 'content_source.dart';

/// Lee el contenido empaquetado en `assets/content/`, generado desde
/// `firebase/seeds/` por `backend/scripts/export_app_content.py` (ADR-0015).
final class ContentAssets implements ContentSource {
  const ContentAssets(this._bundle);

  final AssetBundle _bundle;

  @override
  Future<Object?> load(String name) async {
    final text = await _bundle.loadString('assets/content/$name.json');
    return jsonDecode(text);
  }
}
