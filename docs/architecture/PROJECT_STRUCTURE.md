# PROJECT_STRUCTURE.md — Estructura del proyecto

> Entregable 3. Estructura de carpetas del monorepo: app Flutter (feature-first + Clean Architecture + MVVM), backend FastAPI y documentación.
> Regla: no se crean carpetas vacías "por patrón"; cada carpeta aparece cuando su primera pieza existe.

## 1. Vista general del monorepo

```
Proyecto_GuardianesDelRio/
├── CLAUDE.md                    # Memoria del proyecto para Claude Code
├── README.md                    # Visión general y cómo empezar
├── CONTRIBUTING.md              # Flujo de trabajo del equipo
├── docs/
│   ├── architecture/            # Estos documentos
│   ├── adr/                     # Architecture Decision Records
│   └── *.md                     # Requerimientos y material fuente (ya existentes)
├── guardianes_del_rio/          # App Flutter
├── backend/                     # API FastAPI (Python)
├── firebase/                    # Configuración compartida de Firebase
│   ├── firestore.rules          # Reglas de seguridad (única fuente de verdad)
│   ├── firestore.indexes.json
│   └── seeds/                   # Scripts/JSON de datos iniciales (ríos, lecciones de prueba)
└── .github/
    └── workflows/               # CI (analyze+test app, pytest backend) y cron de recordatorios
```

## 2. App Flutter — `guardianes_del_rio/lib/`

En la raíz de `guardianes_del_rio/` además de `pubspec.yaml`: `.env.example` (plantilla commiteada de la config local), `.env` (valores reales, no se commitea) y `build.yaml` (hace que `build_runner` regenere `Env` cuando cambia `.env`). `android/app/google-services.json` también es local (ADR-0013).

```
lib/
├── main.dart                        # Entry point: inicializa Firebase, ProviderScope, router
├── app.dart                         # MaterialApp.router, theme, localización
│
├── core/                            # ÚNICA fuente de verdad de lo compartido (regla 7)
│   ├── config/                      # AppConfig (FLAVOR, API_BASE_URL por --dart-define) · Env: claves de .env con envied; env.g.dart es generado y no se commitea (ADR-0013)
│   ├── error/                       # Failure (sealed): Network/Auth/Validation/NotFound/ServerFailure · appRetryPolicy (ADR-0011)
│   ├── theme/                       # Sistema de diseño F0.2: AppColors, AppText, AppSpace/AppRadius/AppMotion, AppIcons, appTheme
│   ├── navigation/                  # go_router: app_routes, app_router (raíz de composición, ADR-0012), app_shell
│   ├── widgets/                     # Componentes del estándar (Gdr…, BrandHeader, ScreenHeader), formulario (gdr_form), BadgeTile,
│   │                                #   map/ (RiverMap, SchematicRiverMap), Mascot, estados, ComingSoonScreen y DesignSystemScreen
│   ├── domain/                      # Entidades y contratos TRANSVERSALES
│   │   ├── entities/                #   AppUser, River, Sector, Zone, PlayerProgress (MissionStatus, BadgeStatus)
│   │   ├── events/                  #   ProgressEvent + ProgressEventType (ID determinista) y EventResult
│   │   └── repositories/            #   RiverRepository, SessionRepository, ProgressEventRepository
│   ├── data/
│   │   ├── content/                 # Ríos y sectores desde assets/content/ (MVP local, ADR-0015)
│   │   ├── progress/                # ProgressRules y SimulatedProgressRepository (backend simulado, ADR-0015)
│   │   ├── session/                 # LocalSessionRepository (invitado local hasta F0.3)
│   │   ├── map/                     # MapboxRiverMap: lo único que importa Mapbox
│   │   ├── firebase/                # Config de Firebase y providers de FirebaseAuth/Firestore (lo único que los conoce)
│   │   ├── api/                     # (F0.3) ApiClient: HTTP hacia la FastAPI, adjunta ID token, mapea errores
│   │   └── local/                   # (F2.1) EventQueue offline (cola persistente de eventos pendientes)
│   ├── core_providers.dart          # Raíz de composición de core/ (ADR-0012)
│   └── utils/                       # Helpers puros (formatos como formatReward, validadores)
│
└── features/                        # Un subárbol por funcionalidad; dueño indicado
    │
    ├── auth/                        # (Alberto, coordina F0.3) registro, login, invitado, sesión
    │   ├── domain/
    │   │   ├── repositories/        #   AuthRepository (contrato)
    │   │   └── usecases/            #   SignInUseCase, SignOutUseCase, GetSessionUseCase
    │   ├── data/
    │   │   ├── datasources/         #   FirebaseAuthDataSource
    │   │   └── repositories/        #   AuthRepositoryImpl
    │   ├── presentation/
    │   │   ├── screens/             #   WelcomeScreen, LoginScreen, RegisterScreen
    │   │   ├── viewmodels/          #   AuthViewModel (Notifier)
    │   │   └── widgets/
    │   └── auth_providers.dart      #   Composición: providers de repositorios y use cases (ADR-0012)
    │
    ├── home/                        # Inicio (Dashboard): avance, río destacado, reto diario y accesos
    ├── rivers/                      # (Cody) catálogo, fichas, sectores, fauna/flora
    ├── map/                         # (Cody) mapa Mapbox, marcadores, capas, geolocalización
    ├── water_quality/               # (Cody) Eco-Datos: hoy editorial (ADR-0016); luego indicador de calidad e histórico
    │
    ├── learning/                    # (Josué) lecciones, motor de contenido, quizzes
    ├── games/                       # (Josué) minijuegos (trivia, sopa de letras, detective...)
    ├── missions/                    # (Josué + Cody) misiones diarias/ambientales, desde PlayerProgress (ADR-0016)
    │
    ├── profile/                     # (Alberto) perfil, avatar, estadísticas
    ├── gamification/                # (Alberto) insignias y ranking (los puntos los calcula el backend)
    ├── reports/                     # (Cody/equipo) reportes ciudadanos (hoy guardados en el teléfono, ADR-0016)
    └── notifications/               # (Alberto) FCM, recordatorios, preferencias
```

Cada feature replica internamente la misma estructura mostrada en `auth/`:
`domain/{entities,repositories,usecases}`, `data/{datasources,models,repositories}`, `presentation/{screens,viewmodels,widgets}`.
`data/models/` contiene los DTOs de Firestore/API y sus mappers hacia las entidades de `domain/entities/`.
En la raíz de cada feature, `<feature>_providers.dart` compone repositorios y use cases (ADR-0012). Los fakes de desarrollo (`Fake…Repository`, con contenido del periódico) viven en `data/repositories/` mientras no exista el DataSource real.

### Reglas de dependencia (verificables por imports)

- `features/X/presentation` → solo `features/X/domain` y `core/`.
- `features/X/data` → solo `features/X/domain` y `core/`.
- `features/X/**` **nunca** importa `features/Y/**` (regla 6). Lo compartido se promueve a `core/`.
- `core/domain` no importa nada de Firebase ni HTTP (regla 14).
- Solo `core/data/firebase` y `features/*/data/datasources` conocen los SDKs.
- Excepciones explícitas ([ADR-0012](../adr/0012-raices-de-composicion.md)): `features/X/X_providers.dart` importa `features/X/data`, y los ViewModels lo importan para usar los providers de use case (nunca los de repositorio). `core/navigation/app_router.dart` es el único archivo de `core/` que importa features, y solo sus `presentation/screens/`.

### Pruebas — `guardianes_del_rio/test/`

```
test/
├── helpers/
│   ├── pump_app.dart                # Monta la app a 360 de ancho, texto al 130 % y fakes sin retardo; scrollAndTap y scrollTo
│   ├── fixtures.dart                # Datos de prueba: testProgressRules() y mvpProgressRules() (reglas de Gotas XP de prueba)
│   └── fake_session.dart            # FakeSession: jugador fijo para los use cases que emiten eventos
├── core/…                           # Espejo de lib/core
└── features/<feature>/              # Espejo de lib/features/<feature>
    ├── data/                        #   Fakes y RepositoryImpl
    ├── domain/                      #   Use cases y entidades
    └── presentation/                #   ViewModels y pantallas
```

Cada `_test.dart` vive en la misma ruta relativa que el código que prueba.

## 3. Ubicación de las piezas de ejemplo (pedidas en el prompt)

| Pieza | Ruta |
|---|---|
| `RiverRepository` (contrato) | `lib/features/rivers/domain/repositories/river_repository.dart` |
| `RiverRepositoryImpl` | `lib/features/rivers/data/repositories/river_repository_impl.dart` |
| `GetRiversUseCase` | `lib/features/rivers/domain/usecases/get_rivers_usecase.dart` |
| `RiverViewModel` | `lib/features/rivers/presentation/viewmodels/river_viewmodel.dart` |
| `RiverScreen` | `lib/features/rivers/presentation/screens/river_screen.dart` |
| `FirebaseRiverDataSource` | `lib/features/rivers/data/datasources/firebase_river_datasource.dart` |
| `WaterQualityModel` (DTO) | `lib/features/water_quality/data/models/water_quality_model.dart` (entidad: `.../domain/entities/water_quality_measurement.dart`) |
| `QuizRepository` | `lib/features/learning/domain/repositories/quiz_repository.dart` |
| `AwardPointsUseCase`* | Servidor: `backend/app/services/points_engine.py`. En la app solo existe `SubmitProgressEventUseCase` (`lib/core/domain/events/`) — otorgar puntos es exclusivo del backend (regla 8) |
| `UserProfileViewModel` | `lib/features/profile/presentation/viewmodels/user_profile_viewmodel.dart` |

\* Decisión consciente: un `AwardPointsUseCase` cliente violaría la regla 8; el caso de uso del cliente es *emitir el evento*, no otorgar puntos.

## 4. Backend — `backend/`

```
backend/
├── Dockerfile                       # Imagen para Render/Railway/Fly (solo copia app/; usuario sin root; puerto ${PORT})
├── .dockerignore                    # Deja fuera de la imagen .env, .venv, tests y scripts
├── requirements.txt                 # Un solo archivo: fastapi, uvicorn, firebase-admin, httpx, pytest, ruff (TESTING_DEPLOYMENT §2)
├── pyproject.toml                   # Configuración de pytest (pythonpath: . y scripts) y de ruff
├── .env.example                     # Variables requeridas (sin valores reales)
├── scripts/                         # seed_firestore.py (carga el seed), export_app_content.py (genera assets/content), build_river_geometry.py
├── app/
│   ├── main.py                      # FastAPI app, routers, middleware, /healthz
│   ├── config.py                    # Settings desde env vars (pydantic-settings)
│   ├── auth/
│   │   └── firebase_auth.py         # Dependencia: verifica ID token → uid + rol (claims)
│   ├── routers/                     # Capa HTTP (equivale a Presentation)
│   │   ├── events.py                #   POST /events
│   │   ├── reports.py               #   POST /reports, GET /reports/mine, firma Cloudinary
│   │   ├── rankings.py              #   GET /rankings/{scope}
│   │   ├── water_quality.py         #   GET /water-quality/{riverId} (proxy+caché)
│   │   ├── notifications.py         #   POST /notify/* (protegido por secret del cron)
│   │   └── admin.py                 #   moderación, roles, carga de contenido
│   ├── services/                    # Lógica de negocio (equivale a Domain)
│   │   ├── points_engine.py         #   Reglas de puntos, transacción idempotente
│   │   ├── badges.py                #   Reglas de desbloqueo de insignias
│   │   ├── ranking.py               #   Agregación seudonimizada
│   │   ├── moderation.py
│   │   └── water_quality.py         #   Normalización de la API externa
│   ├── repositories/                # Acceso a Firestore vía Admin SDK (equivale a Data)
│   │   └── firestore_repo.py
│   └── schemas/                     # Modelos Pydantic (DTOs request/response)
│       ├── events.py
│       ├── reports.py
│       └── ...
└── tests/                           # pytest + TestClient; fakes de Firestore
    ├── test_health.py               #   GET /healthz
    └── test_seed_validation.py      #   Validadores del seed y del contenido, sin Firestore ni credenciales
```

## 5. Responsabilidad de cada carpeta raíz

| Carpeta | Responsabilidad | Dueño |
|---|---|---|
| `guardianes_del_rio/` | App Flutter completa | Equipo (features por integrante) |
| `backend/` | API FastAPI: operaciones críticas y privilegiadas | Alberto lidera (motor de puntos); routers por módulo según feature |
| `firebase/` | Reglas, índices y seeds — única fuente de verdad desplegable con `firebase deploy --only firestore:rules` | Cody lidera (F0.3/F0.4), cambios por PR revisado |
| `docs/` | Requerimientos, arquitectura y ADRs | Equipo |
| `.github/workflows/` | CI y cron de notificaciones | Cody lidera (F0.1) |

## 6. Dependencias previstas de la app (pubspec)

Mínimas para la v1 (se agregan cuando la feature las necesita, no antes):
`flutter_riverpod`, `go_router`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`,
`mapbox_maps_flutter`, `http` (o `dio`), `shared_preferences`/`drift` (cola de eventos), `logger`,
dev: `mocktail`, `fake_cloud_firestore`.
