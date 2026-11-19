# core/ — núcleo compartido

Única fuente de verdad de todo lo transversal (regla 7). Si dos features necesitan lo mismo, vive aquí — nunca se duplica ni se importa de otra feature. Cambios en `core/` se coordinan con el equipo y requieren PR aprobado por los tres (CONTRIBUTING.md §2).

| Carpeta | Contenido |
|---|---|
| `config/` | `AppConfig`: flavor, `API_BASE_URL` (vacía = modo local) y `FIREBASE_EMULATOR_HOST` (vía `--dart-define`), `mapboxToken` · `Env`: claves de `.env` leídas con `envied`; `env.g.dart` se genera con `build_runner` y no se commitea (ADR-0013) |
| `error/` | `Failure` (sealed): Network/Auth/Validation/NotFound/ServerFailure · `appRetryPolicy`: Riverpod solo reintenta fallos pasajeros |
| `theme/` | Sistema de diseño F0.2 (lidera Alberto): `AppColors`, `AppText` (Plus Jakarta Sans), `AppSpace`/`AppRadius`/`AppMotion`, `AppIcons` (Lucide) y `appTheme` |
| `navigation/` | Router go_router, F0.5 (lidera Josué): `app_routes` (rutas), `app_router` (árbol del estándar §13 y raíz de composición de pantallas, ADR-0012) y `app_shell` (barra inferior con Escanear) |
| `widgets/` | Componentes del estándar: `GdrButton`, `GdrCard`, `GdrChip`, `GdrProgressBar`/`GdrSegmentedProgress`, `GdrSegmentedFilters`, `GdrPressable`, `GdrBottomBar`, `BrandHeader`, `ScreenHeader`, `SectionTitle`, `gdr_common` (`GdrScreen`, `InfoBox`, `MoreInfo`, `GdrMetric`, `GdrRow`…), `gdr_form` (§8.9: etiqueta, campo, píldoras, casilla, zona de carga), `BadgeTile`/`BadgeGrid` (§8.12), `PlayerHeroCard`, `sector_widgets`, `map/` (contrato `RiverMap` y `SchematicRiverMap`), `Mascot`, estados `LoadingView`/`EmptyView`/`ErrorView`/`AsyncValueView`, `ComingSoonScreen` y `DesignSystemScreen` (muestra de todo, en `/sistema-de-diseno`) |
| `domain/entities/` | Entidades transversales: `AppUser`, `River`, `Sector`, `Zone` y `PlayerProgress` (puntos, nivel, racha, `MissionStatus`, `BadgeStatus`) |
| `domain/events/` | `ProgressEvent` + `ProgressEventType`, con el ID determinista, y `EventResult`: el contrato entre módulos (API_CONTRACTS.md §3) |
| `domain/repositories/` | Contratos transversales: `RiverRepository`, `SessionRepository` y `ProgressEventRepository` |
| `data/content/` | `ContentAssets` y `RiverRepositoryImpl`: ríos y sectores empaquetados en `assets/content/` (ADR-0015) |
| `data/progress/` | `ProgressRules` (lee `gamification.json`) y `SimulatedProgressRepository`: el backend simulado con su registro idempotente de eventos (ADR-0015) |
| `data/session/` | `LocalSessionRepository`: invitado local del modo local, la web de desarrollo y las pruebas (ADR-0020) |
| `data/map/` | `MapboxRiverMap`: el único archivo que importa Mapbox |
| `data/firebase/` | `firebase_options_dev` (leído desde `Env`), `firebase_providers` (Auth, Firestore y el Emulator Suite) y `FirebaseSessionRepository`: invitado anónimo y cuenta escolar (ADR-0020) |
| `core_providers.dart` | Raíz de composición de `core/` (ADR-0012): `SharedPreferences`, contenido, sesión, reglas, progreso y mapa |
| `utils/` | Helpers puros: `formatThousands` y `formatReward` (`+1.240 Gotas XP`) |

**Todavía no existen:** `data/api/` (`ApiClient` hacia la FastAPI, F0.3) y `data/local/` (`EventQueue` offline, F2.1). Cuando lleguen, se cambian las implementaciones en `core_providers.dart` sin tocar pantallas.

**Regla de imports:** solo `core/data/` y `features/*/data/datasources/` pueden importar SDKs externos (Firebase, http, Mapbox). `core/domain/` es Dart puro. Ningún ViewModel importa nada de `data/`. Dentro de `core/`, solo `navigation/app_router.dart` importa features, y solo sus pantallas (ADR-0012).
