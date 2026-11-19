import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/events/progress_event.dart';

/// Evento que espera su envío a `POST /events`, con lo que el cuerpo necesita.
final class QueuedEvent {
  const QueuedEvent({
    required this.id,
    required this.uid,
    required this.type,
    required this.refId,
    required this.payload,
    required this.clientCreatedAt,
  });

  factory QueuedEvent.of(ProgressEvent event) => QueuedEvent(
    id: event.id,
    uid: event.uid,
    type: event.type.wireName,
    refId: event.refId,
    payload: event.payload,
    clientCreatedAt: event.clientCreatedAt.toUtc().toIso8601String(),
  );

  factory QueuedEvent.fromJson(Map<String, dynamic> json) => QueuedEvent(
    id: json['id'] as String,
    uid: json['uid'] as String,
    type: json['type'] as String,
    refId: json['refId'] as String,
    payload: (json['payload'] as Map<String, dynamic>?) ?? const {},
    clientCreatedAt: json['clientCreatedAt'] as String,
  );

  final String id;
  final String uid;
  final String type;
  final String refId;
  final Map<String, Object?> payload;

  /// ISO 8601 en UTC.
  final String clientCreatedAt;

  Map<String, Object?> toJson() => {'uid': uid, ...toBody()};

  /// Cuerpo de `POST /events`. Sin uid: el backend lo toma del token.
  Map<String, Object?> toBody() => {
    'id': id,
    'type': type,
    'refId': refId,
    'payload': payload,
    'clientCreatedAt': clientCreatedAt,
  };
}

/// Eventos sin enviar, una cola por usuario (decisión D6): sobreviven a
/// cerrar la app y nunca se mezclan los de dos cuentas en un teléfono
/// compartido. Reenviar es seguro porque el ID es determinista.
final class EventQueue {
  EventQueue(this._preferences);

  static const _prefix = 'event_queue_v1_';

  final SharedPreferences _preferences;

  List<QueuedEvent> pending(String uid) {
    final raw = _preferences.getString('$_prefix$uid');
    if (raw == null) return const [];
    try {
      return [
        for (final item in jsonDecode(raw) as List)
          QueuedEvent.fromJson(item as Map<String, dynamic>),
      ];
    } on Object {
      return const []; // una cola ilegible no debe trabar la app
    }
  }

  /// Agrega el evento si no estaba ya en la cola.
  Future<void> add(QueuedEvent event) async {
    final events = pending(event.uid);
    if (events.any((queued) => queued.id == event.id)) return;
    await _write(event.uid, [...events, event]);
  }

  Future<void> remove(String uid, String id) => _write(uid, [
    for (final queued in pending(uid))
      if (queued.id != id) queued,
  ]);

  Future<void> _write(String uid, List<QueuedEvent> events) async {
    final key = '$_prefix$uid';
    if (events.isEmpty) {
      await _preferences.remove(key);
    } else {
      await _preferences.setString(
        key,
        jsonEncode([for (final event in events) event.toJson()]),
      );
    }
  }
}
