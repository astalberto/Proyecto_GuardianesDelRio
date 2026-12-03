/// Tipos de evento de progreso (API_CONTRACTS.md §3.2).
///
/// [isDaily]: el ID lleva sufijo `_{yyyymmdd}`, así que puntúa como máximo
/// una vez al día (anti-farming). Sin sufijo, puntúa una sola vez en la vida.
/// [clientEmittable]: `false` para los que solo deriva el backend.
enum ProgressEventType {
  lessonCompleted('lesson_completed', isDaily: false),
  questionAnswered('question_answered', isDaily: true),
  quizCompleted('quiz_completed', isDaily: true),
  gameCompleted('game_completed', isDaily: true),
  dailyLogin('daily_login', isDaily: true),
  contentViewed('content_viewed', isDaily: false),
  missionCompleted('mission_completed', isDaily: false, clientEmittable: false),
  reportApproved('report_approved', isDaily: false, clientEmittable: false);

  const ProgressEventType(
    this.wireName, {
    required this.isDaily,
    this.clientEmittable = true,
  });

  /// Valor de `type` en `POST /events` y en `progress_events`.
  final String wireName;
  final bool isDaily;
  final bool clientEmittable;

  /// Lanza [ArgumentError] si el tipo no existe.
  static ProgressEventType fromWireName(String wireName) => values.firstWhere(
    (type) => type.wireName == wireName,
    orElse: () => throw ArgumentError.value(wireName, 'wireName'),
  );
}

/// Clase de contenido de `content_viewed` (`payload.contentType`, ADR-0027).
enum ViewedContentType {
  riverStory('river_story'),
  ecoReport('eco_report'),
  sensorReading('sensor_reading');

  const ViewedContentType(this.wireName);

  final String wireName;
}

/// Hecho inmutable "el usuario completó X": el idioma entre módulos
/// (DATA_MODEL.md, ProgressEvent).
///
/// El cliente nunca envía puntos: solo el hecho. El backend recalcula todo y la
/// idempotencia del sistema descansa en [id], que es determinista.
final class ProgressEvent {
  const ProgressEvent._({
    required this.id,
    required this.uid,
    required this.type,
    required this.refId,
    required this.payload,
    required this.clientCreatedAt,
  });

  /// Crea un evento emitido por la app y calcula su ID determinista.
  ///
  /// [clientCreatedAt] es la hora local del dispositivo: de ella sale la
  /// fecha del sufijo de los eventos diarios.
  factory ProgressEvent.create({
    required String uid,
    required ProgressEventType type,
    required String refId,
    Map<String, Object?> payload = const {},
    required DateTime clientCreatedAt,
  }) {
    if (!type.clientEmittable) {
      throw ArgumentError.value(
        type,
        'type',
        'Solo el backend emite este tipo de evento',
      );
    }
    if (type == ProgressEventType.gameCompleted && !refId.contains('-')) {
      throw ArgumentError.value(
        refId,
        'refId',
        'game_completed se registra por actividad: {gameId}-{activityId}',
      );
    }
    if (type == ProgressEventType.dailyLogin && refId != dailyLoginRefId) {
      throw ArgumentError.value(
        refId,
        'refId',
        'daily_login usa el refId "$dailyLoginRefId"',
      );
    }
    if (type == ProgressEventType.contentViewed &&
        !ViewedContentType.values.any(
          (kind) => kind.wireName == payload['contentType'],
        )) {
      throw ArgumentError.value(
        payload,
        'payload',
        'content_viewed lleva payload.contentType',
      );
    }
    return ProgressEvent._(
      id: buildId(uid: uid, type: type, refId: refId, date: clientCreatedAt),
      uid: uid,
      type: type,
      refId: refId,
      payload: Map.unmodifiable(payload),
      clientCreatedAt: clientCreatedAt,
    );
  }

  /// `game_completed` de una actividad. Cada actividad de un juego puntúa por
  /// separado, como máximo una vez al día (API_CONTRACTS.md §3.2).
  factory ProgressEvent.gameActivityCompleted({
    required String uid,
    required String gameId,
    required String activityId,
    Map<String, Object?> payload = const {},
    required DateTime clientCreatedAt,
  }) => ProgressEvent.create(
    uid: uid,
    type: ProgressEventType.gameCompleted,
    refId: gameActivityRefId(gameId: gameId, activityId: activityId),
    payload: payload,
    clientCreatedAt: clientCreatedAt,
  );

  /// `refId` fijo de `daily_login`: uno por día para toda la app (ADR-0027).
  static const dailyLoginRefId = 'app';

  final String id;
  final String uid;
  final ProgressEventType type;
  final String refId;
  final Map<String, Object?> payload;
  final DateTime clientCreatedAt;

  /// `{gameId}-{activityId}`. Las actividades del contenido ya traen el prefijo
  /// de su juego (`A5-wordsearch`), que no se repite.
  ///
  /// Lanza [ArgumentError] si [gameId] o [activityId] están vacíos o contienen
  /// `/`.
  static String gameActivityRefId({
    required String gameId,
    required String activityId,
  }) {
    _checkSegment(gameId, 'gameId');
    _checkSegment(activityId, 'activityId');
    final prefix = '$gameId-';
    return activityId.startsWith(prefix) ? activityId : '$prefix$activityId';
  }

  /// `{uid}_{refId}_{type}` y, si el tipo es diario, `_{yyyymmdd}`.
  ///
  /// Lanza [ArgumentError] si [uid] o [refId] están vacíos o contienen `/`
  /// (no serían un ID de documento válido en Firestore).
  static String buildId({
    required String uid,
    required ProgressEventType type,
    required String refId,
    required DateTime date,
  }) {
    _checkSegment(uid, 'uid');
    _checkSegment(refId, 'refId');
    final base = '${uid}_${refId}_${type.wireName}';
    return type.isDaily ? '${base}_${_yyyymmdd(date)}' : base;
  }

  static void _checkSegment(String value, String name) {
    if (value.isEmpty || value.contains('/')) {
      throw ArgumentError.value(value, name, 'Vacío o contiene "/"');
    }
  }

  static String _yyyymmdd(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}'
      '${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
}
