# API_CONTRACTS.md — Contratos y comunicación entre módulos

> Entregable 5. Define los contratos de repositorio por módulo, los eventos de progreso, los endpoints de la API FastAPI y los permisos de acceso a Firestore. Cambiar un contrato de este documento requiere PR aprobado por los tres integrantes (criterio F0.4).

## 1. Principio general

Hay **tres canales** de comunicación, y solo tres:

1. **SDK Firebase (lectura)** — contenido y estado propio, vía DataSources.
2. **API FastAPI (escritura crítica)** — todo lo que otorga valor o toca datos de terceros.
3. **Eventos de progreso** — la única forma en que un módulo "le habla" a gamificación.

Ningún módulo llama código interno de otro módulo (regla 6).

## 2. Contratos de repositorio (Domain, por módulo)

Firmas en Dart (se implementan en `data/`; los ViewModels solo conocen estas interfaces):

```dart
// ---- core (compartido) ----
abstract interface class AuthRepository {
  Stream<AppUser?> watchSession();
  Future<AppUser> signInWithEmail(String email, String password);
  Future<AppUser> signInWithGoogle();
  Future<AppUser> signInAsGuest();
  Future<AppUser> register({required String email, required String password,
      required String displayName, required AgeRange ageRange});
  Future<void> signOut();
}

abstract interface class ProgressEventRepository {         // único "escritor" de eventos
  Future<EventResult> submit(ProgressEvent event);          // encola + POST /events
  Stream<Progress> watchProgress(String uid);               // lectura Firestore
  Future<void> sendPending(String uid);                     // propuesta (ADR-0022, D6): envía ya lo que espera en la cola
  int pendingCount(String uid);                             // propuesta (ADR-0022, D6): cuántos eventos siguen sin enviarse
}

// ---- rivers / map / water_quality (Cody) ----
abstract interface class RiverRepository {
  Future<List<River>> getRivers();
  Future<River> getRiver(String riverId);
  Future<List<Sector>> getSectors(String riverId);
  Future<List<Species>> getSpecies(List<String> ids);
}

abstract interface class WaterQualityRepository {
  Future<WaterQualityMeasurement> getCurrent(String riverId);   // GET /water-quality ó caché Firestore
  Future<List<WaterQualityMeasurement>> getHistory(String riverId, {int limit});
}

// ---- learning / games / missions (Josué) ----
abstract interface class LessonRepository {
  Future<List<LessonSummary>> getLessons({String? riverId});
  Future<Lesson> getLesson(String lessonId);
  Future<List<Question>> getQuestions(String lessonId);
}

abstract interface class QuizRepository {
  Future<QuizResult> submitQuiz(QuizSubmission submission);  // delega en ProgressEventRepository
}

abstract interface class GameRepository {
  Future<List<Game>> getGames({Zone? zone});
  Future<Game> getGame(String gameId);
}

abstract interface class MissionRepository {
  Future<List<Mission>> getActiveMissions();
  Stream<MissionProgress> watchMissionProgress(String uid);
}

// ---- profile / gamification / reports / notifications (Alberto) ----
abstract interface class UserProfileRepository {
  Stream<AppUser> watchProfile(String uid);
  Future<void> updateProfile({String? displayName, String? avatarId, String? neighborhoodId});
}

abstract interface class GamificationRepository {
  Stream<UserPoints> watchPoints(String uid);                // Firestore (solo lectura)
  Stream<List<UserBadge>> watchBadges(String uid);
  Future<List<Badge>> getBadgeCatalog();
  Future<Ranking> getRanking(RankingScope scope);            // GET /rankings ó doc agregado
}

abstract interface class ReportRepository {
  Future<Report> createReport(NewReport draft);              // firma Cloudinary + POST /reports
  Stream<List<Report>> watchMyReports(String uid);
  Future<List<Report>> getApprovedReports({LatLngBounds? bounds});
}

abstract interface class NotificationRepository {
  Stream<List<AppNotification>> watchInbox(String uid);
  Future<void> markRead(String notificationId);
  // (ADR-0034) Sin registerDeviceToken: la app se suscribe al tema opaco de su cuenta.
}

// Propuesta (ADR-0031 y ADR-0032). Las alertas de crecida no usan la bandeja ni tokens:
// se leen de `alerts/` y el push va a temas de FCM. FloodAlert.source: forecast (GEOGLOWS)
// u official (INAMHI). (ADR-0037) FloodAlert, FloodAlertRepository y su use case de lectura
// viven en `core/` (los usan Eco-Datos, Inicio y el mapa); la suscripción, en notifications.
abstract interface class FloodAlertRepository {               // core/domain/repositories/
  Stream<List<FloodAlert>> watchSince(DateTime since);       // alerts/ en Firestore (modo servidor);
}                                                            // del pronóstico en el modo local (ADR-0040)
// Propuesta (ADR-0039). Caudal estimado por tramo, para Eco-Datos y las alertas del modo local:
// lo calcula un modelo, no lo mide un sensor. Modo servidor: `riverFlows/` en Firestore. Modo
// local: GEOGLOWS, sin backend. En `core/` desde ADR-0040, porque lo usan las alertas.
abstract interface class RiverFlowRepository {               // core/domain/repositories/
  Stream<List<ReachForecast>> watchForecasts();              // de aguas arriba a aguas abajo
}
// (ADR-0037) Temas: `flood-alerts` (toda Loja) o `flood-alerts-{zona}` (sur, centro, norte).
// El teléfono se suscribe a uno solo y recuerda en sus preferencias si activó los avisos y
// la zona; el backend no guarda nada.
abstract interface class AlertSubscriptionRepository {
  bool get isSupported;
  Future<bool> isEnabled();
  Future<Zone?> zone();                                      // null = toda Loja
  Future<AlertSubscriptionResult> enable();                  // permiso + tema de la zona elegida
  Future<void> setZone(Zone? zone);                          // con los avisos activos, cambia de tema
  Future<void> disable();
}
// (ADR-0037) Los avisos que llegan a la app: con ella abierta (onMessage) y los tocados en la
// bandeja (getInitialMessage y onMessageOpenedApp). `data.type`: flood_alert o report_status.
abstract interface class IncomingPushRepository {
  Stream<IncomingPush> foreground();
  Stream<IncomingPush> opened();
}
```

### 2.1 Tipos y estado de los contratos en el MVP

> Definidos en código en los sprints 1 y 2 y en el cierre del MVP (ADR-0015, ADR-0016); pendientes de aprobación de los tres (criterio de F0.4). Todos los métodos lanzan un `Failure` (`core/error/failure.dart`), y `NotFoundFailure` cuando el ID pedido no existe o no está publicado.
>
> **Cambios respecto a §2 (ADR-0016):** `MissionRepository` se retira, porque las misiones y su avance llegan calculadas por el backend dentro de `PlayerProgress.missions` (`MissionStatus`, en `core/`). De `GamificationRepository` solo quedaba `getRanking`, como `RankingRepository`, que se borró con el ranking de muestra (ADR-0037): los puntos y las insignias llegan en `PlayerProgress`. `ReportRepository` no implementa todavía `getApprovedReports`, porque sin moderación no hay reportes aprobados.

| Contrato | Implementación hoy | Archivo (en `lib/`) |
|---|---|---|
| `LessonRepository` | `LessonRepositoryImpl`: lee las lecciones del `ContentSource`, de `assets/content/lessons.json` o de Firestore, con las preguntas en `lessons/{id}/questions` (ADR-0019). Esperan revisión docente | `features/learning/data/repositories/lesson_repository_impl.dart` |
| `QuizRepository` | `QuizRepositoryImpl`: emite `quiz_completed` por `ProgressEventRepository` | `features/learning/data/repositories/quiz_repository_impl.dart` |
| `GameRepository` | `GameRepositoryImpl`: lee `assets/content/games.json` (ADR-0018) | `features/games/data/repositories/` |
| `BestScoreRepository` *(propuesta, ADR-0028)* | `BestScoreRepositoryImpl`: el récord del contrarreloj del Limpiador, por cuenta y en el teléfono (`shared_preferences`, en `data/datasources/`). No va al backend ni da Gotas XP | `features/games/data/repositories/best_score_repository_impl.dart` |
| `ProgressEventRepository` | `SimulatedProgressRepository` en el modo local (ADR-0015); *propuesta (ADR-0022):* `ApiProgressEventRepository`, que envía por `POST /events` y escucha `progress/{uid}` cuando hay API | `core/data/progress/` |
| `SessionRepository` *(propuesta, ADR-0020; ampliada por ADR-0026)* | `LocalSessionRepository` en el modo local (sin cuentas); `FirebaseSessionRepository` con Firebase Auth: invitado anónimo (solo lectura), `signInWithEmail`, `registerWithEmail` (envía la verificación), `signInWithGoogle` (`GoogleSignInSource` en el teléfono, `signInWithPopup` en la web de desarrollo), `sendPasswordReset({email?})` (sin correo, al de la cuenta), `sendEmailVerification`, `refreshUser` (relee la cuenta y renueva el token), `watchUser` y `supportsGoogleSignIn`. Registrarse o entrar con Google desde un invitado vincula la credencial (`linkWithCredential`); si esa cuenta ya existía, se entra en ella. Un correo ya registrado es `AccountExistsFailure` y cerrar la ventana de Google, `CancelledFailure`. `AppUser` suma `isEmailVerified`, `hasPassword` y `photoUrl?` (solo Google); el alias sale de `users/{uid}`, nunca de `displayName` ni del correo. Eliminar la cuenta es de `AccountRepository`. Reemplaza al `AuthRepository` de §2 | `core/data/session/` · `core/data/firebase/` |
| `AccountRepository` *(propuesta, ADR-0026)* | Perfil de la propia cuenta: `watchAccount` (lee `users/{uid}`; si no existe, pide `POST /me` una vez por ejecución, con el apodo elegido al registrarse, que espera en el teléfono hasta que el servidor lo recibe: ADR-0043), `updateAlias` (`PATCH /me`; un alias no permitido es `ValidationFailure`) y `deleteAccount` (`DELETE /me`). `NoAccountRepository` en el modo local. Vive en `core/` porque lo usan la Bienvenida, Inicio y Perfil (regla 4). Use cases en `core/domain/usecases/account_usecases.dart`: `CheckAccountAccessUseCase` (allowed · guest · unverified; en el modo local, siempre allowed), `WatchAccountUseCase`, `UpdateAliasUseCase` y `DeleteAccountUseCase` (borra y cierra la sesión) | `core/domain/repositories/` · `core/data/account/` |
| `ReportRepository` | `LocalReportRepository` en el modo local: guarda en el teléfono, en "Recibido". *Propuesta:* `ApiReportRepository` en el modo servidor: guarda el reporte en el teléfono como pendiente ("Por enviar") con un ID generado por la app y lo envía con `POST /reports/new`; sin conexión se reintenta con espera creciente y al abrir "Mis reportes". `watchMyReports` escucha `reports where uid == yo` en Firestore y le suma los pendientes (ADR-0025) | `features/reports/data/repositories/` |
| `RiverFlowRepository` *(propuesta, ADR-0039 y ADR-0040)* | `FirestoreRiverFlowRepository` en el modo servidor: escucha `riverFlows/` y, sin conexión, da el último guardado. `GeoglowsRiverFlowRepository` en el modo local: pide a GEOGLOWS cada tramo de `assets/content/flow_reaches.json` y reusa la respuesta 30 minutos, para que Eco-Datos y las alertas no pidan dos veces (un error no se guarda). Un tramo sin datos no viene en la lista; si no se pudo leer ninguno, lanza un `Failure` | `core/data/flows/` |
| `FloodAlertRepository` *(propuesta, ADR-0031, ADR-0037 y ADR-0040)* | `FirestoreFloodAlertRepository` en el modo servidor: escucha `alerts/` desde una fecha. `ForecastFloodAlertRepository` en el modo local: saca las alertas del `RiverFlowRepository` con la regla del backend (el máximo de las próximas 72 horas contra los umbrales del tramo, vigente hasta 12 horas después del pico y con el mismo ID). Sin pronóstico, lanza su `Failure`; no trae las advertencias del INAMHI | `core/data/alerts/` |
| `AdminRepository` *(propuesta, ADR-0029)* | `AdminRepositoryImpl` con `AdminApiDataSource`: las rutas `/admin` (reportes, cuentas, quizzes y juegos). Solo en el modo servidor; en el modo local, uno que lanza `ServerFailure` | `features/admin/` |
| ~~`RankingRepository`~~ | Borrado con el ranking de muestra (ADR-0037, D12). Si vuelve, lo calcula el backend y se publica seudonimizado | — |

| Tipo | Campos | Archivo (en `lib/`) |
|---|---|---|
| `LessonSummary` | `id`, `title`, `difficulty` (easy · medium · hard), `order`, `riverId?`, `sectorId?`, `coverImageUrl?` | `features/learning/domain/entities/lesson.dart` |
| `Lesson` | Los de `LessonSummary` + `steps`: `TextStep(text, moreInfo?)`, `ImageStep(imageUrl, altText)`, `QuestionBlockStep(questionIds)` | `features/learning/domain/entities/lesson.dart` |
| `Question` | Como en DATA_MODEL; `isCorrect(selectedIndex)` solo da la retroalimentación inmediata | `features/learning/domain/entities/question.dart` |
| `Quiz` | `lessonId` (es el `refId` de `quiz_completed`), `title`, `questions` | `features/learning/domain/entities/quiz.dart` |
| `QuizSubmission` | `lessonId`, `answers[{questionId, selectedIndex}]`; sin puntaje | `features/learning/domain/entities/quiz.dart` |
| `EventStatus` *(propuesta, ADR-0022)* | `processed` · `duplicate` · `pending` (el evento quedó en la cola sin conexión y se enviará después) · `notCounted` (*ADR-0026:* un invitado en el modo servidor; no se guarda ni se envía) | `core/domain/events/event_result.dart` |
| `QuizResult` | `status` (`processed` · `duplicate` · `pending` si quedó en la cola offline), `pointsAwarded`, `totalPoints`, `newBadgeIds`, `completedMissionIds` (respuesta de §3.4) | `features/learning/domain/entities/quiz.dart` |
| `Zone` | `south` (`sur`) · `center` (`centro`) · `north` (`norte`) | `core/domain/entities/zone.dart` |
| `Game` | Página de una zona: `id`, `zone`, `title`, `activities`, `closingPhrase?` | `features/games/domain/entities/game.dart` |
| `GameActivity` | `id` (es el `refId` de `game_completed`), `type` (12 tipos), `title`, `description?`, `subtitle?`, `instructions?`, `sensitive`, `difficulty?`, `config?`: `TriviaConfig(lessonId)` · `WordSearchConfig(words, grid)` · `CrosswordConfig(clues)` · `ClassifyConfig(categories, cards, followUp?)` · `EstimateConfig(questions)` · `RiverCleanerConfig(goal, items, timeLimit?, penalty)` (ADR-0024 y ADR-0028). `Game.zone` es opcional si `featured` | `features/games/domain/entities/game.dart` |
| `MissionStatus` | Lo publica el backend: `id` (de la vigencia), `cadence` (daily · weekly · special), `title`, `eventType`, `refId?`, `rewardPoints`, `current`, `target`, `completed`, `startsAt`, `endsAt` | `core/domain/entities/player_progress.dart` |
| `NewReport` / `Report` | `category` (trash · sewage · debris · smell · flood · landslide), `sectorId`, `sectorName`, `description?` (≤ 500); `Report` suma `id`, `createdAt`, `status` (received · in_review · approved · resolved · rejected) y `pending` ("Por enviar", ADR-0025). Sin GPS ni foto todavía | `features/reports/domain/entities/report.dart` |
| `ReachForecast` *(propuesta, ADR-0039)* | `id` (el tramo), `riverId`, `label`, `sectorIds`, `points[{at, flow}]` (cada 3 horas, en m³/s), `watchFlow`, `warningFlow` y `updatedAt`. `WatchRiverFlowsUseCase` la convierte en `ReachFlow`: de ahora a 72 horas, con los nombres de los sectores, el máximo, el nivel que alcanza y la tendencia | `features/water_quality/domain/entities/river_flow.dart` |
| ~~`Ranking` / `RankingEntry`~~ | Borrados con el ranking de muestra (ADR-0037) | — |

## 3. Eventos de progreso (el contrato más importante)

### 3.1 Esquema del evento

```jsonc
// POST /events  (body)  — el cliente NUNCA envía puntos
{
  "id": "u123_leccion-malacatos-1_lesson_completed",   // determinista, ver 3.2
  "type": "lesson_completed",
  "refId": "leccion-malacatos-1",
  "payload": { },                                      // por tipo, ver 3.3
  "clientCreatedAt": "2026-11-14T10:33:00-05:00"
}
```

### 3.2 Tipos, IDs deterministas y quién los emite

| Evento (nombre de negocio) | `type` | Emisor | Formato de `id` |
|---|---|---|---|
| LeccionCompletada | `lesson_completed` | learning (J) | `{uid}_{lessonId}_lesson_completed` |
| PreguntaRespondida | `question_answered` | learning (J) | `{uid}_{questionId}_question_answered_{yyyymmdd}` |
| QuizCompletado | `quiz_completed` | learning (J) | `{uid}_{lessonId}_quiz_completed_{yyyymmdd}` |
| MinijuegoCompletado | `game_completed` | games (J) | `{uid}_{gameId}-{activityId}_game_completed_{yyyymmdd}` |
| IngresoDiario *(propuesta, ADR-0027; implementada)* | `daily_login` | home (A) | `{uid}_app_daily_login_{yyyymmdd}` |
| ContenidoConsultado *(propuesta, ADR-0027; implementada)* | `content_viewed` | rivers, water_quality (C); Eco-Datos con `refId` `eco-{riverId}` | `{uid}_{contentId}_content_viewed` |
| MisionCompletada | `mission_completed` | backend (derivado) | `{uid}_{missionId}_mission_completed` |
| ReporteAprobado | `report_approved` | backend (moderación, ADR-0030) | `{uid}_{reportId}_report_approved`, con `reportId` = el `id` que generó el teléfono (sin el prefijo `{uid}_` del documento). No avanza la racha. `POST /events` lo rechaza: solo lo registra `PATCH /admin/reports/{id}` |
| TótemEscaneado *(propuesta, ADR-0009; D1 sin aprobar)* | `totem_scanned` | escáner | `{uid}_{totemId}_totem_scanned` |
| PuntosOtorgados | — | **solo backend** | resultado, no evento de entrada: campo `pointsAwarded` en el evento procesado + update de `user_points` |
| InsigniaDesbloqueada | — | **solo backend** | documento en `user_badges` con `eventId` causa |

Reglas:
- Eventos únicos por vida (`lesson_completed`) no llevan fecha → repetir la lección no vuelve a puntuar.
- Eventos repetibles llevan `_{yyyymmdd}` → máximo 1 puntuación por día (anti-farming).
- *(ADR-0026)* Un invitado no emite eventos: la app no los envía y `POST /events` responde 403 `account_required` a una sesión anónima.
- *(ADR-0027)* `daily_login` alimenta la racha que ya lleva el motor y su `refId` es siempre `app`. `content_viewed` lleva `payload.contentType` ∈ `river_story`, `eco_report`, `sensor_reading` y solo se emite para contenido con `priority: high`.
- *(ADR-0027, propuesta de implementación)* Qué contenido da Gotas XP vive en `config/gamification.contentRewards` (`{refId: contentType}`), que `export_app_content.py` deriva de `priority: high` en ríos y sectores (`river_story`) y de `ecoPriority: high` en ríos (`eco_report`, `refId` `eco-{riverId}`). `POST /events` responde 422 `unknown_content` si el `refId` no está ahí o el `contentType` no coincide. Hoy son 19: 3 ríos, 13 sectores y el Eco-Datos de los 3 ríos; `sensor_reading` espera a D5.
- `MisionCompletada`, `PuntosOtorgados` e `InsigniaDesbloqueada` **no los emite el cliente**: el backend los deriva al procesar eventos de entrada.
- `game_completed` se registra **por actividad** (ADR-0017): su `refId` es `{gameId}-{activityId}`, que coincide con el `id` de la actividad en `games/{gameId}.activities[]` (por ejemplo, `A5-wordsearch`). Dos actividades del mismo juego no chocan, y cada una puntúa como máximo una vez al día.
- En la app, `ProgressEvent.create` y `ProgressEvent.buildId` (`lib/core/domain/events/progress_event.dart`) arman estos IDs con la fecha local del dispositivo y rechazan los tipos que solo emite el backend. `ProgressEvent.gameActivityCompleted` arma el de `game_completed`. Pruebas: `test/core/domain/events/progress_event_test.dart`.

### 3.3 Payloads por tipo

| `type` | `payload` |
|---|---|
| `lesson_completed` | `{}` |
| `question_answered` | `{ "selectedIndex": 2 }` |
| `quiz_completed` | `{ "answers": [{"questionId": "...", "selectedIndex": 1}, ...] }` — *(propuesta, desviación 29)* el backend **valida** las respuestas contra Firestore y guarda solo lo validado (§3.4); el puntaje todavía no se calcula |
| `daily_login` *(ADR-0027)* | `{}` |
| `content_viewed` *(ADR-0027)* | `{ "contentType": "river_story" }` |
| `game_completed` | `{}` en la app (ADR-0024): la partida terminada es el hecho y no se envía puntaje. El backend da los puntos de `config/gamification` (D6) |

### 3.4 Procesamiento (contrato de comportamiento del backend)

En **una transacción** Firestore:
1. `create` de `progress_events/{id}` → si existe: responder `200 {status:"duplicate", pointsAwarded:0}` y terminar.
2. Validar: `refId` existe y está publicado (en `game_completed`, la actividad dentro de su juego); `uid` del token == `uid` del id; payload bien formado → si no: `422`, no se persiste nada.
3. Calcular puntos según tabla de reglas del servidor; actualizar `user_points` y `progress`.
4. Evaluar reglas de `badges` y misiones activas → crear `user_badges`/evento derivado si corresponde.
5. Responder:

```jsonc
// 200
{ "status": "processed", "pointsAwarded": 20,
  "newBadges": ["maestro-del-quiz"], "totalPoints": 450, "level": 3 }
```

**Implementación propuesta (ADR-0022, 2026-11-19), pendiente de la aprobación de los tres:**
- El motor es un pliegue: `progress/{uid}` guarda el estado (puntos, eventos por tipo, `refId` distintos, racha y contadores por ventana de misión) y el resumen con la forma de `PlayerProgress`. Cada evento lee `progress/{uid}` y `progress_events/{id}`, sin recorrer el historial (plan Spark: 50.000 lecturas al día).
- Validación: el `uid` del token es el del ID; el ID es `{uid}_{refId}_{type}[_{yyyymmdd}]`; el tipo lo emite el cliente; la fecha del ID está entre 7 días antes y 1 día después del día de Ecuador (UTC−5) del servidor; en `game_completed`, la actividad existe en `games` (si no, 422 `unknown_activity`) y está habilitada (*(propuesta, desviación 56)* si el admin la deshabilitó, 422 `activity_disabled`; el cambio tarda hasta 5 minutos en llegar, por la caché de juegos del backend, que no depende de `RULES_CACHE_SECONDS`); *(ADR-0027)* en `daily_login`, el `refId` es `app`, y en `content_viewed`, el `refId` y su `contentType` están en `contentRewards`; *(propuesta, desviación 29)* en `lesson_completed` y `quiz_completed`, la lección existe en `lessons/` (si no, 422 `unknown_lesson`), y en `question_answered`, la pregunta existe en las `questions` de alguna lección (si no, 422 `unknown_question`). Los días se cuentan en hora de Ecuador.
- *(Propuesta, desviación 29)* **Payload de las lecciones:** en `question_answered`, `selectedIndex` es un entero (no un booleano) entre 0 y el número de opciones − 1; en `quiz_completed`, `answers` es una lista no vacía y cada `questionId` es de esa lección, sin repetir y con un `selectedIndex` válido. Si no, 422 `invalid_payload`. Hoy basta un subconjunto de las preguntas (la app manda todas). En `progress_events/{id}.payload` se guarda solo lo validado (`{}`, `{selectedIndex}` o `{answers: [{questionId, selectedIndex}]}`): un `score` u otra clave del cliente se descarta. Las lecciones y sus preguntas se leen con una caché de 1 hora: lo que cambie el admin en una pregunta (por ejemplo, sus opciones) tarda eso en llegar.
- *(Propuesta)* **Orden:** la validación corre antes del paso 1, fuera de la transacción: un 422 no guarda nada. Si cambió una lección o una pregunta, reenviar un evento ya procesado puede dar 422 en vez de `duplicate`; la cola de la app descarta los dos igual (§3.5).
- **Hueco conocido:** el `refId` y las respuestas de los eventos de lecciones ya se validan (desviación 29), pero la trivia sigue sin puntuarse en el servidor: las reglas dan puntos fijos por tipo y el puntaje no se calcula. Calcularlo queda para cuando D6 (`pointsRule`) lo use (TODOS).
- Las reglas salen de `config/gamification`; si falta, la respuesta es 503 `rules_unavailable`.
- *(Propuesta, ADR-0036)* **Tope de lo repetible:** un evento de un tipo de `repeatCap.eventTypes` cuyo `refId` ya se registró otro día es una repetición. Suma `min(puntos, repeatCap.daily − lo usado hoy)`, y lo usado vuelve a cero cada día de Ecuador. Lo nuevo suma siempre lo completo, y las recompensas de misión no cuentan. Un reenvío es `duplicate` y no gasta el tope. El resumen de `progress/{uid}` publica `levels`, `repeats` y `level.description`; un cliente que no los conoce los ignora.
- Con los mismos eventos, el motor del servidor y el del modo local dan el mismo resultado: lo comprueba `firebase/seeds/app/progress_cases.json`.

### 3.5 Cola offline (cliente)

`EventQueue` (core/data/local): persiste eventos pendientes, reintenta con backoff al recuperar red, descarta al recibir `processed`/`duplicate`. *Propuesta (ADR-0022):* la cola es por `uid` y solo envía con el token de ese usuario; ante un 401 renueva el token una vez y reintenta; un 403 o un 422 descartan el evento y se registran; al cerrar sesión con eventos pendientes, primero intenta enviarlos y, si no puede, avisa. El ID determinista hace el reintento seguro. La UI muestra el progreso local de inmediato (optimista) y reconcilia con el listener de `user_points`. *Propuesta (ADR-0022):* no hay progreso optimista. El evento sin enviar se muestra como pendiente (`EventStatus.pending`) y el progreso llega del listener de `progress/{uid}`, que reemplaza a `user_points`; mientras ese documento no existe, la app muestra el progreso inicial con sus reglas locales (D11). `POST /progress/refresh` se pide una vez por arranque y usuario, porque cada llamada escribe en Firestore.

## 4. Endpoints de la API FastAPI

Base: `{API_BASE_URL}` (por flavor). Auth: header `Authorization: Bearer <Firebase ID token>` salvo donde se indica. FastAPI publica el OpenAPI en `/docs` (criterio F0.4).

| Método y ruta | Auth | Descripción |
|---|---|---|
| `GET /healthz` | pública | Liveness (y warm-up del cron) |
| `POST /events` | usuario con cuenta (un invitado recibe 403 `account_required`, ADR-0026) | Envía un ProgressEvent (ver §3) |
| `POST /progress/refresh` *(propuesta, ADR-0022)* | usuario con cuenta (un invitado recibe 403 `account_required`, ADR-0026) | Recalcula `progress/{uid}` con la hora actual, para que las misiones cambien de ventana aunque no lleguen eventos |
| `POST /reports/upload-signature` | usuario con cuenta y correo verificado (un invitado recibe 403 `account_required` y una cuenta sin verificar, `email_not_verified`) | Firma de subida a Cloudinary (carpeta `reports/{uid}`, formatos permitidos). *Propuesta (ADR-0023):* responde 503 `photo_uploads_disabled` mientras `PHOTO_UPLOADS_ENABLED` esté apagado y `photo_uploads_unconfigured` sin las claves. *(Propuesta, MVP 2026-12-04)* Cuerpo opcional `{reportId}` (`[A-Za-z0-9_-]{8,64}`, un campo de más es 422): con él se firma `public_id` = `reports/{uid}/{reportId}`, así que reintentar reemplaza la misma foto y borrar el reporte sabe cuál borrar. Si hay `CLOUDINARY_UPLOAD_PRESET`, también se firma `upload_preset` (el límite de tamaño). Responde `{cloudName, apiKey, uploadUrl, folder, timestamp, allowedFormats, signature, publicId?, uploadPreset?}`; la app manda a `uploadUrl` justo los campos firmados |
| `POST /reports/new` | usuario con cuenta y correo verificado (*propuesta, ADR-0026:* 403 `account_required` a un invitado y `email_not_verified` sin verificar) | Crea reporte `received`. *Propuesta:* ruta `/reports/new` para dejar `GET /reports` al listado. Cuerpo `{id, clientCreatedAt?, category, sectorId, description?, photoUrl?}` (un campo de más es 422); `id` lo genera la app (`[A-Za-z0-9_-]{8,64}`) y el documento es `reports/{uid}_{id}`, creado una sola vez: 201 si se creó, 200 con el mismo reporte si es un reenvío. 422 `unknown_sector`, `photo_required` (fotos encendidas, salvo `smell`), `photo_uploads_disabled` o `invalid_photo` (fuera de `reports/{uid}` en Cloudinary) |
| `GET /rankings/{scope}` | usuario | Ranking seudonimizado (también legible como doc Firestore) |
| `GET /water-quality/{riverId}` | usuario | Estado actual (proxy+caché de la API externa) |
| ~~`POST /notify/register`~~ | — | **Retirada** (ADR-0034): no se guardan tokens. Cada cuenta se suscribe a su tema opaco (`pushTopic` de `POST /me`) |
| `POST /notify/daily-reminders` | **secret del cron** (header `X-Cron-Key`) | Dispara recordatorios (GitHub Actions schedule) |
| `POST /notify/flood-check` *(propuesta, ADR-0031)* | **secret del cron** (header `X-Cron-Key`): 503 `cron_not_configured` sin `CRON_KEY`, 401 `invalid_cron_key` | Una pasada de vigilancia de crecidas con el pronóstico de GEOGLOWS: por cada tramo de `config/flood_watch`, crea una sola vez `alerts/{yyyymmdd}_{tramo}_{nivel}` (día del pico, hora de Ecuador) y avisa al tema de FCM `flood-alerts`; *(ADR-0037)* además manda un aviso a `flood-alerts-{zona}` por cada zona que tocan los `sectorIds` (la letra del sector: A `sur`, B `centro`, C `norte`), con el título de la zona ("Lluvias fuertes en tu zona (Norte)", "Posible crecida del {tramo} en tu zona (Norte)") y `zone` en `data`; todos cierran con "Toca para ver qué hacer.", llevan `data: {type: flood_alert, alertId, level, riverId o source}` y van al canal de Android `flood_alerts` (importancia alta) con prioridad alta y el `alertId` como `tag`. Si uno falla, la pasada siguiente reenvía todos, y el `tag` hace que el reenvío reemplace al aviso de la bandeja; un aviso que falló se reintenta en la pasada siguiente (`resent`). *(ADR-0032)* Si `config/flood_watch.official` está encendido, también lee el feed CAP del INAMHI y crea `alerts/{yyyymmdd}_inamhi_{nivel}` (día de inicio) para las advertencias vigentes que cubren algún sector de Loja; esas filas van con `reachId: "inamhi"`, `peakAt` = inicio y `detail` = severidad, y solo avisan desde Severe. *(ADR-0039)* Después de la alerta, guarda el caudal de cada tramo en `riverFlows/{tramo}`; `flowSaved` dice si se pudo, y es `null` si no tocaba (en `dryRun`, sin pronóstico o en la fila del INAMHI). Idempotente. Sin cuerpo. Responde `{enabled, dryRun, checked, created, resent, skipped, failed, reaches: [{reachId, status, level?, peakFlow?, peakAt?, alertId?, detail?, flowSaved?}]}`; 500 `flood_config_invalid` si la configuración está mal. Mientras la API no esté en Render, el cron corre lo mismo con `backend/scripts/flood_check.py` |
| `POST /admin/water-quality/refresh` | admin o cron | Refresca caché desde la API externa |
| ~~`GET /reports/all`~~ | — | **Retirada** (ADR-0030): mostraba reportes sin moderar a cualquier sesión (regla 7) y nadie la usaba. El admin usa `GET /admin/reports`; la capa del mapa tendrá su propio diseño |
| `GET /admin/reports` *(propuesta, ADR-0029)* | admin | `{reports: [Report]}` con todos los campos, también el `uid`. Filtros `sectorId`, `status` y `limit` (1–500) |
| `DELETE /admin/reports/{reportId}` *(propuesta, ADR-0029)* | admin | Borra el reporte del todo: 204, o 404 `report_not_found`. *(ADR-0035)* También su copia en `publicReports`; *(ADR-0023)* y antes su foto en Cloudinary: si Cloudinary falla, 503 `photo_delete_failed` y el reporte sigue |
| `GET /admin/users` *(propuesta, ADR-0029)* | admin | `{users: [{uid, alias, role, provider, createdAt?}]}`, de la más nueva a la más vieja. Sin correo. Los invitados no tienen perfil y no aparecen. `limit` 1–1000 |
| `DELETE /admin/users/{uid}` *(propuesta, ADR-0029)* | admin | El borrado en cascada de `DELETE /me` hecho por un admin: 204, 404 `user_not_found` o 400 `cannot_delete_self` |
| `GET /admin/quizzes` *(propuesta, ADR-0029)* | admin | `{quizzes: [{lessonId, title, questions: [{id, text, options, correctIndex, feedbackCorrect?, feedbackWrong?, …}]}]}` en el orden de las lecciones |
| `PATCH /admin/quizzes/{lessonId}/questions/{questionId}` *(propuesta, ADR-0029)* | admin | Cambia solo los campos enviados: `text` (1–300), `options` (2–6, sin vacías), `correctIndex`, `feedbackCorrect`, `feedbackWrong`. Un campo de más o un cuerpo vacío es 422; 422 `invalid_correct_index` si la correcta no apunta a una opción; 404 `question_not_found` |
| `GET /admin/games` *(propuesta, ADR-0029)* | admin | `{activities: [{gameId, activityId, type, title, enabled}]}`. Sin el campo `enabled`, la actividad está habilitada |
| `PATCH /admin/games/activities/{activityId}` *(propuesta, ADR-0029)* | admin | `{enabled: bool}`: habilita o deshabilita la actividad; 404 `activity_not_found` |
| `PATCH /admin/reports/{reportId}` *(propuesta, ADR-0030)* | admin | `{status}` ∈ `in_review`, `approved`, `resolved`, `rejected` (`received` o un campo de más: 422). Guarda `moderatedBy` y `moderatedAt` y devuelve el `Report` completo; si ya tenía ese estado, 200 sin reescribir. *(ADR-0034)* Si el estado cambia, suma `{status, at}` a `history` y, si el reporte es de una cuenta, avisa por FCM a su tema opaco ("Tu reporte cambió de estado", con `data: {type: report_status, reportId, status}` y sin la descripción); un push que falla no rompe la moderación. *(ADR-0035)* En `approved` y `resolved` escribe `publicReports/{publicId}`; en otro estado la borra. 404 `report_not_found`. Aprobar el reporte de una cuenta (no de un invitado) registra `report_approved` por la vía de servidor, una vez en la vida del reporte; sin `config/gamification`, 503 `rules_unavailable` con el estado ya guardado, y reintentar repara el evento |
| `POST /admin/users/{uid}/role` | admin (el claim del token; si no, 403 `forbidden`) | `{role}` ∈ `user`, `admin` (ADR-0029; ADR-0026 tenía también `moderator`): pone el custom claim, conservando los demás, y lo copia en `users/{uid}.role` si el perfil existe. 404 `user_not_found` si la cuenta no existe. Llega a la app al renovar el token |
| `POST /me` *(propuesta, ADR-0026)* | usuario con cuenta | Crea `users/{uid}` si no existe, con un alias que propone el servidor (fauna de Loja y cuatro cifras, como `Colibrí 4821`), el rol del token y `provider`; idempotente: 201 al crear, 200 con el guardado si ya existía. Sin cuerpo. Devuelve `{alias, role, provider, pushTopic?}`. *(ADR-0034)* `pushTopic` es `acct-` + HMAC-SHA256(`PUSH_TOPIC_SECRET`, uid) truncado a 32 hex: no se guarda y es `null` sin el secret. `PATCH /me` también lo devuelve |
| `PATCH /me` *(propuesta, ADR-0026)* | usuario con cuenta | `{alias}` (un campo de más es 422 `invalid_request`): de 3 a 20 caracteres (letras, números, espacio, `_`, `-`), sin correos, teléfonos (más de 6 cifras) ni URLs y fuera de la lista de `backend/app/data/blocked_words.txt`; si no, 422 `invalid_alias`. Sin perfil, 404 `profile_not_found` |
| `DELETE /me` *(propuesta, ADR-0026)* | usuario con cuenta | Borra *(ADR-0023)* las fotos de `reports/{uid}/` en Cloudinary (503 `photo_delete_failed` si falla, sin borrar nada más), `users/{uid}`, `progress/{uid}`, sus `progress_events`, sus `reports` y *(ADR-0035)* sus copias en `publicReports`, y después el usuario de Auth. 204; repetirlo también es 204. Después, el token de esa cuenta es 401 `invalid_token` |
| `POST /admin/content/*` | admin | Carga de ríos/lecciones/misiones (F1.5, sustituye panel en v1) |

Errores: `401` token inválido · `403` rol insuficiente · `404` recurso · `409` conflicto · `422` validación · `5xx` con `requestId`. Cuerpo estándar: `{ "error": {"code": "...", "message": "...", "requestId": "..."} }`.

## 5. Contrato esperado de la API externa de calidad del agua

Lo único que el sistema asume (adaptador `water_quality.py` lo normaliza; si el proveedor difiere, solo cambia el adaptador):

```jsonc
// Lo que el backend necesita poder derivar del proveedor:
{ "riverId|stationId": "...", "index|parameters": "...", "measuredAt": "ISO-8601" }
// Normalizado SIEMPRE a WaterQualityMeasurement (DATA_MODEL.md) con source marcado.
```

Mientras no exista proveedor confirmado: `FakeWaterQualityProvider` en el backend sirve datos del seed con `source: "editorial"`. **El módulo de Cody no cambia en ningún caso** — consume `WaterQualityRepository`.

### 5.1 Pronóstico de caudal de GEOGLOWS (alertas de crecida, ADR-0031, y caudal en Eco-Datos, ADR-0039)

Es una de las dos fuentes de las alertas; la otra es el INAMHI (§5.2). HydroMet (UNL, sin API pública) y los portales CKAN (solo datos estáticos) se descartaron.

- `GET https://geoglows.ecmwf.int/api/v2/forecast/{river_id}?format=json`, sin clave ni cabeceras. `river_id` es el `LINKNO` del tramo, de 9 cifras.
- Respuesta: `datetime[]` (ISO-8601 con zona, cada 3 horas, 15 días), `flow_median[]`, `flow_uncertainty_lower[]`, `flow_uncertainty_upper[]` y `metadata.units.short == "cms"` (m³/s). Puede traer `""` como relleno.
- Es **caudal modelado**, no una medición. Licencia CC BY 4.0: la app muestra la atribución.
- `GeoglowsClient` (`backend/app/services/hydrology.py`) la valida como entrada no confiable (SECURITY §8) y, ante cualquier problema, lanza `ProviderError`, que nunca produce una alerta.
- *(ADR-0039)* En el modo local, sin backend, la app hace la misma petición con `GeoglowsDataSource` (`core/data/flows/`, ADR-0040) y la valida igual. En el modo servidor solo la hace el backend.

### 5.2 Advertencias oficiales del INAMHI en CAP (ADR-0032)

- Feed RSS `https://cap-sources.s3.amazonaws.com/ec-inamhi-es/rss.xml` (registro de autoridades de alerta de la OMM), sin clave y de dominio público. Cada `item.link` apunta a un mensaje CAP 1.2 en la misma carpeta.
- Cada advertencia sale como varios mensajes, uno por severidad (`Moderate`, `Severe`, `Extreme`), con `onset`, `expires`, `headline`, `instruction`, `web` (el PDF oficial) y un `polygon` (`"lat,lon lat,lon …"`).
- `InamhiCapClient` (`backend/app/services/official_alerts.py`) la valida como entrada no confiable (SECURITY §8): sin DTD ni entidades, con tope de tamaño, solo enlaces de la carpeta del feed y de los últimos 7 días. Un mensaje inválido se salta; si el feed falla, `ProviderError`.
- El ECU 911 y la Secretaría de Gestión de Riesgos no tienen una fuente legible por máquina (ADR-0032).

## 6. Matriz de acceso a Firestore (resumen; reglas completas en `firebase/firestore.rules`)

| Colección | Cliente lee | Cliente escribe | Backend (Admin SDK) |
|---|---|---|---|
| `rivers`, `species`, `lessons`, `games`, `missions`, `badges` | ✅ (publicado) | ❌ | escribe (admin/content) |
| `water_quality/**` | ✅ | ❌ | escribe (caché) |
| `users/{uid}` | solo el propio | ❌ (`PATCH /me`, ADR-0026) | crea, edita alias, asigna rol y borra |
| `progress/{uid}/**`, `user_points/{uid}`, `user_badges/{uid}/**`, `quiz_attempts` | solo el propio (docente: su aula) | ❌ | escribe (motor) |
| `progress_events` | ❌ | ❌ | create-only |
| `config/{docId}` *(propuesta, ADR-0021)* | ❌ | ❌ | escribe el seed; lo lee el backend (`config/gamification`) |
| `rankings/{scope}` | ✅ | ❌ | regenera |
| `reports` | propios (ADR-0025) | ❌ (van por API) | crea/modera |
| `publicReports/{publicId}` *(propuesta, ADR-0035)* | ✅ con sesión, invitado incluido (`category`, `sectorId`, `status`, `updatedAt`; sin `uid`) | ❌ | la escribe y la borra al moderar |
| `notifications/{uid}/**` | solo el propio | solo `read: true` | crea |
| `alerts/{alertId}` *(propuesta, ADR-0031 y ADR-0032)* | ✅ con sesión, invitado incluido (sin datos personales) | ❌ | create-only (vigilancia de crecidas y advertencias del INAMHI) |
| `riverFlows/{tramo}` *(propuesta, ADR-0039)* | ✅ con sesión, invitado incluido (sin datos personales) | ❌ | la reemplaza en cada pasada de la vigilancia de crecidas |
| `config/flood_watch` *(propuesta, ADR-0031)* | ❌ | ❌ | escribe el seed; lo lee el backend |

## 7. Responsabilidad sobre los datos (por integrante)

| Datos | Dueño del contrato y del seed |
|---|---|
| `rivers`, `sectors`, `species`, `water_quality` | Cody |
| `lessons`, `questions`, `games`, `missions` | Josué |
| `users`, `progress*`, `user_points`, `badges`, `rankings`, `notifications`, `alerts`, `riverFlows`, `config/flood_watch`, `reports` | Alberto |
| `progress_events` (esquema §3) | Compartido — cambio solo por PR de los tres |
