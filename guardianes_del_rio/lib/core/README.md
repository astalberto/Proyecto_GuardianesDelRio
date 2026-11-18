# core/ — núcleo compartido

Única fuente de verdad de todo lo transversal (regla 7). Si dos features necesitan lo mismo, vive aquí — nunca se duplica ni se importa de otra feature. Cambios en `core/` se coordinan con el equipo y requieren PR aprobado por los tres (CONTRIBUTING.md §2).

| Carpeta | Contenido |
|---|---|
| `config/` | `AppConfig`: flavor y `API_BASE_URL` (vía `--dart-define`), `mapboxToken` · `Env`: claves de `.env` leídas con `envied`; `env.g.dart` se genera con `build_runner` y no se commitea (ADR-0013) |
| `error/` | `Failure` (sealed): Network/Auth/Validation/NotFound/ServerFailure · `appRetryPolicy`: Riverpod solo reintenta fallos pasajeros |
| `theme/` | Design system F0.2: colores, tipografía, espaciados (lidera Alberto) |
| `navigation/` | Router go_router, F0.5 (lidera Josué): `app_routes` (rutas), `app_router` (árbol del estándar §13 y raíz de composición de pantallas, ADR-0012), `app_shell` (barra inferior provisional) y `PlaceholderScreen` |
| `widgets/` | Componentes reutilizables: `ScreenHeader` (§8.3), `SectionTitle`, `Mascot` y los estados `LoadingView`/`EmptyView`/`ErrorView`/`AsyncValueView` (F0.5); los del design system (GdrButton, GdrCard…) llegan con F0.2 |
| `domain/entities/` | Entidades transversales: `Zone` (sur, centro, norte); `AppUser` y roles llegan con F0.3 |
| `domain/events/` | `ProgressEvent` + `ProgressEventType`, con el ID determinista: el contrato entre módulos (API_CONTRACTS.md §3) |
| `data/firebase/` | Providers de FirebaseAuth/Firestore — lo único que los conoce |
| `data/api/` | `ApiClient`: HTTP a la FastAPI, adjunta ID token, mapea errores a `Failure` |
| `data/local/` | `EventQueue`: cola offline persistente de eventos pendientes |
| `utils/` | Helpers puros: `formatThousands` y `formatReward` (`+1.240 Gotas XP`); validadores |

**Regla de imports:** solo `core/data/` y `features/*/data/datasources/` pueden importar SDKs externos (Firebase, http, Mapbox). `core/domain/` es Dart puro. Ningún ViewModel importa nada de `data/`. Dentro de `core/`, solo `navigation/app_router.dart` importa features, y solo sus pantallas (ADR-0012).
