# core/ — núcleo compartido

Única fuente de verdad de todo lo transversal (regla 7). Si dos features necesitan lo mismo, vive aquí — nunca se duplica ni se importa de otra feature. Cambios en `core/` se coordinan con el equipo y requieren PR aprobado por los tres (CONTRIBUTING.md §2).

| Carpeta | Contenido |
|---|---|
| `config/` | `AppConfig`: flavor, `API_BASE_URL` (vacía = modo local) y `FIREBASE_EMULATOR_HOST` (vía `--dart-define`), `mapboxToken` · `Env`: claves de `.env` leídas con `envied`; `env.g.dart` se genera con `build_runner` y no se commitea (ADR-0013) |
| `error/` | `Failure` (sealed): Network/Auth/Validation/NotFound/ServerFailure, y AccountRequired (403 `account_required` o `email_not_verified`), AccountExists y Cancelled (ADR-0026) · `appRetryPolicy`: Riverpod solo reintenta fallos pasajeros |
| `theme/` | Sistema de diseño F0.2 (lidera Alberto): `AppColors`, `AppText` (Plus Jakarta Sans), `AppSpace`/`AppRadius`/`AppMotion`, `AppIcons` (Lucide) y `appTheme` |
| `navigation/` | Router go_router, F0.5 (lidera Josué): `app_routes` (rutas), `app_router` (árbol del estándar §13 y raíz de composición de pantallas, ADR-0012) y `app_shell` (barra inferior con Reportar en el centro) |
| `widgets/` | Componentes del estándar: `GdrButton`, `GdrCard`, `GdrChip`, `GdrProgressBar`/`GdrSegmentedProgress`, `GdrSegmentedFilters`, `GdrPressable`, `GdrBottomBar`, `BrandHeader`, `ScreenHeader`, `SectionTitle`, `gdr_common` (`GdrScreen`, que separa los textos y los botones de cada bloque para el lector de pantalla, `InfoBox`, `MoreInfo`, `GdrMetric`, `GdrRow`…), `gdr_form` (§8.9: etiqueta, campo, píldoras, casilla, zona de carga), `BadgeTile`/`BadgeGrid` (§8.12), `PlayerHeroCard`, `sector_widgets`, `map/` (contrato `RiverMap` y `SchematicRiverMap`), `Mascot`, estados `LoadingView`/`EmptyView`/`ErrorView`/`AsyncValueView`/`AccountRequiredView`, `AccountGate` (lo que pide cuenta, ADR-0026), `reward_widgets` (`RewardHeroCard`, `PointsComparison`, `AchievementsCard`: el resultado de trivias, lecciones y minijuegos, ADR-0024), `ComingSoonScreen` y `DesignSystemScreen` (muestra de todo, en `/sistema-de-diseno`) |
| `domain/entities/` | Entidades transversales: `AppUser` (alias, invitado, correo verificado), `Account` (`users/{uid}`), `River`, `Sector`, `Zone` y `PlayerProgress` (puntos, nivel, racha, `MissionStatus`, `BadgeStatus`) |
| `domain/events/` | `ProgressEvent` + `ProgressEventType`, con el ID determinista, `EventResult` y `RewardSummary` (lo que ganó una partida, sumando las respuestas del backend): el contrato entre módulos (API_CONTRACTS.md §3) |
| `domain/repositories/` | Contratos transversales: `RiverRepository`, `SessionRepository`, `AccountRepository` y `ProgressEventRepository` |
| `domain/usecases/` | Los de la sesión (entrar, registrarse, Google, contraseña, verificación, salir) y los de la cuenta (`CheckAccountAccessUseCase`, alias, eliminar), que usan varias features |
| `data/account/` | `AccountRepositoryImpl`: lee `users/{uid}` y escribe por `/me` (ADR-0026) · `NoAccountRepository` en el modo local |
| `data/content/` | `ContentSource` (contrato), `ContentAssets` y `RiverRepositoryImpl`: ríos y sectores empaquetados en `assets/content/` (ADR-0015), o sectores, juegos y lecciones de Firestore con ese respaldo (ADR-0021; las preguntas de cada lección se juntan desde `lessons/{id}/questions`, ADR-0019) |
| `data/progress/` | `ProgressRules` (lee `gamification.json`) y `SimulatedProgressRepository`: el backend simulado del modo local (ADR-0015) · `ApiProgressEventRepository` y `progress_mapper`: el modo servidor, con `POST /events`, la cola y `progress/{uid}` (ADR-0022) |
| `data/session/` | `LocalSessionRepository`: invitado local del modo local, la web de desarrollo y las pruebas (ADR-0020) |
| `data/map/` | `MapboxRiverMap`: el único archivo que importa Mapbox |
| `data/firebase/` | `firebase_options_dev` (leído desde `Env`), `firebase_providers` (Auth, Firestore, el ID token y el Emulator Suite), `FirebaseSessionRepository` (invitado anónimo, correo y Google, con el vínculo del invitado; ADR-0020 y ADR-0026), `GoogleSignInSource` (lo único que importa `google_sign_in`), `FirestoreContentSource`, `FirestoreProgressSource` y `FirestoreAccountSource` |
| `data/api/` | `ApiClient` (`POST`, `PATCH` y `DELETE` con el ID token, tiempo de espera y cuerpo de error a `ApiException`), `ProgressApi` y `AccountApi` (`/me`) |
| `data/local/` | `EventQueue`: eventos sin enviar, una cola por usuario en `SharedPreferences` (D6) |
| `core_providers.dart` | Raíz de composición de `core/` (ADR-0012): `SharedPreferences`, contenido, sesión, cuenta (y el alias de `currentUserProvider`), acceso con cuenta, reglas, progreso y mapa |
| `utils/` | Helpers puros: `formatThousands`, `formatReward` (`+1.240 Gotas XP`), `formatRemaining`, `formatFlow` (caudal en m³/s: `7.1`), `formatHour`, `formatLongDate` y `capitalized` |

**Dos modos (ADR-0020):** `core_providers.dart` elige. Con `API_BASE_URL` y Firebase usa el modo servidor; si falta cualquiera de los dos, el modo local. Las pantallas no cambian: `serverProgressProvider` solo ajusta el texto que dice dónde se guarda el avance.

**Regla de imports:** solo `core/data/` y `features/*/data/datasources/` pueden importar SDKs externos (Firebase, http, Mapbox). `core/domain/` es Dart puro. Ningún ViewModel importa nada de `data/`. Dentro de `core/`, solo `navigation/app_router.dart` importa features, y solo sus pantallas (ADR-0012).
