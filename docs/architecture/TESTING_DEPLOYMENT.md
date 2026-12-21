# TESTING_DEPLOYMENT.md — Estrategia de pruebas y despliegue

> Entregable 8. Qué se prueba en cada capa, con qué herramienta, y cómo se despliega app, backend y reglas.

## 1. Pirámide de pruebas

```
            ┌────────────────────┐
            │  Manual / usuarios  │  F5.1: sesiones con jóvenes y público general (desde Fase 2)
            ├────────────────────┤
            │  Integración        │  Emulator Suite: reglas + flujos API→Firestore
            ├────────────────────┤
            │  Widget / ViewModel │  flutter_test + ProviderContainer con fakes
            ├────────────────────┤
            │  Unitarias (base)   │  Domain (use cases, entidades) y services del backend
            └────────────────────┘
```

### 1.1 Unitarias de Domain (app)
- Use cases y entidades sin ninguna dependencia de Firebase/HTTP (la arquitectura lo garantiza).
- Repos sustituidos por fakes/mocks con `mocktail`.
- Ejemplo mínimo exigido por feature: el use case feliz + 1 caso de error (`Failure`).
- Los `Fake…Repository` reciben `latency`: 300 ms por defecto, para ver la carga en desarrollo, y `Duration.zero` en tests, que responde sin crear timers (un timer pendiente al terminar un test lo hace fallar).

### 1.2 ViewModels
- `ProviderContainer` de Riverpod con `overrides` de los providers de repositorio → se prueba la transición de estados (`loading → data/error`) sin UI.
- Cada ViewModel con lógica condicional tiene test; los triviales (pasamanos) no (regla 10: sin ceremonia innecesaria).
- Con Riverpod 3: `ProviderContainer.test(retry: (_, _) => null)` para que un error se vea sin reintentos (ADR-0011). Los providers `autoDispose` se escuchan (`container.listen`) después de preparar los mocks y antes de leer `.future`. Ejemplo: `test/features/games/presentation/games_hub_viewmodel_test.dart`.

### 1.3 Repositorios y DataSources
- `RepositoryImpl` con DataSource mockeado: mapeo DTO↔Entity y conversión de excepciones a `Failure`.
- DataSources de Firestore: `fake_cloud_firestore` para lógica de queries.

### 1.4 Integración con Firebase (Emulator Suite — gratuito y local)
- **Tests de reglas** (`firebase/`): con `@firebase/rules-unit-testing` se verifica la matriz de API_CONTRACTS.md §6 (ej. "un usuario no puede escribir `user_points`", "un usuario no lee el perfil de otro"). Corren en CI.
- Hoy cubren las colecciones editoriales (`zones`, `sectors`, `games`, `content`, y `lessons` con su subcolección `questions`, ADR-0019) con una tabla: lectura con sesión, sin sesión no, y nadie escribe, ni con `role: admin`. También `progress/{uid}`: cada usuario lee solo el suyo, nadie lo escribe desde la app y `progress_events` queda cerrado. `npm test` nombra el archivo de pruebas porque Node 22 no acepta una carpeta en `node --test`. Antes de la primera vez, `npm ci` en `firebase/`. Si el Emulator Suite ya está corriendo, `npm test` no puede levantar el suyo, porque el puerto 8080 está ocupado; en ese caso se corre contra el que está arriba, con `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node --test tests/firestore.rules.test.mjs`. Usa su propio proyecto (`demo-guardianes-rules`), así que no toca lo sembrado.
- **Tests de flujo** (`backend/tests/test_emulator.py`, marca `emulator`; sin los emuladores se saltan):
  - `POST /events` dos veces ⇒ puntos otorgados una sola vez (criterio F2.2).
  - Cuatro eventos del mismo usuario a la vez suman bien y la misión se cumple una sola vez.
  - Un token de invitado real del emulador de Auth puntúa por la API.

  Se corren desde `firebase/`: `firebase emulators:exec --only auth,firestore --project demo-guardianes "cd ../backend && .venv/Scripts/python -m pytest -m emulator"` (en Windows, con barras invertidas).

### 1.5 Backend Python
- `pytest` + `fastapi.testclient`.
- Validadores del contenido: `tests/test_seed_validation.py` prueba `seed_firestore.validate()` y `export_app_content.py` sin Firestore ni credenciales; cada clase de error rompe una sola cosa y espera un solo mensaje.
- `points_engine` y `badges`: tests de tabla de reglas e **idempotencia** (obligatorios antes de mergear cambios de reglas de puntos). `test_points_engine.py` incluye una transacción que se reintenta y no cuenta dos veces.
- **Paridad con la app** (ADR-0022): `test_points_parity.py` corre `firebase/seeds/app/progress_cases.json`, el mismo archivo que corre `test/core/data/progress_parity_test.dart` contra el motor simulado.
  - Cada paso trae su ID: el validador debe aceptarlo y rechazar sus variantes alteradas.
  - `progress_summary_example.json` es el `progress/{uid}` que escribe el backend; lo lee el mapper de la app.
- **API:** `TestClient` con `dependency_overrides` y el almacén en memoria de `tests/fakes.py`: 401, cada 422, `processed`, `duplicate`, 503 sin reglas y `POST /progress/refresh`. La firma de fotos se prueba con un secret de prueba (apagada por defecto, 403 al invitado).
- Auth: tokens inválidos/expirados → 401; rol insuficiente → 403. `check_revoked` va encendido salvo con el emulador de Auth, que no lo admite (`test_auth.py`).
- Proveedor de calidad de agua: adaptador contra respuestas grabadas (fixtures), incluido el fallback a caché.

### 1.6 Seguridad
- Tests de reglas (1.4) son la base.
- Checklist por release: intentar escribir puntos desde el cliente, leer datos de otro uid, llamar endpoints admin con rol `child`, replay de un evento.
- Secret scanning activado en GitHub; dependabot para dependencias.

### 1.7 UI / Widget y rendimiento
- Widget tests de componentes del design system (F0.2) y de pantallas críticas (login, trivia).
- Las pantallas se prueban con la app completa montada por `test/helpers/pump_app.dart`: 360 de ancho, texto del sistema al 130 % (un desborde hace fallar el test, checklist §2.1 del plan), fakes sin retardo y sin reintentos. Cada feature nueva con repositorio suma ahí su parámetro.
- El progreso se prueba de punta a punta con el backend simulado real (`SimulatedProgressRepository` sobre `SharedPreferences` en memoria): `pumpGuardianesApp(rules: mvpProgressRules())` fija las reglas de Gotas XP, y el test juega la trivia o la lección y comprueba los puntos, las insignias y las misiones que resultan, y que repetir no suma. Así se prueba la idempotencia del lado de la app sin mocks.
- `GdrScreen` es una lista perezosa: lo que queda lejos del borde no se construye. Para encontrarlo, `scrollTo(tester, finder)` desplaza hasta que aparece; `scrollAndTap` además lo toca.
- Contenido jugable: `test/features/games/data/game_content_playable_test.dart` juega hasta el final cada actividad del contenido empaquetado real (ADR-0024). Un cambio en el seed que deje un juego sin salida rompe el build, no a un niño. El exportador hace la misma comprobación antes de generar el contenido.
- Animaciones continuas (el río del Limpiador): `pumpAndSettle` no termina mientras algo se mueve. El test avanza con `pump(duración)` hasta que el juego se detiene, o activa "reducir movimiento" con `tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: true)`.
- Smoke test de navegación: `test/core/navigation/app_router_test.dart` recorre todas las rutas del estándar §13 y comprueba la barra inferior (criterio F0.5).
- Los tests de widgets corren en el modo local.
  - **Modo servidor (ADR-0020):** se prueba por piezas.
    - `api_client_test.dart` usa `MockClient` de `package:http`.
    - `api_progress_event_repository_test.dart` suma `fake_cloud_firestore`: `processed`, `duplicate`, pendiente y reenviado, 422, la cola de cada usuario y el progreso inicial.
    - `composition_test.dart` comprueba cuándo se elige cada modo.
  - **Recorrido completo:** se hace a mano en el emulador de Android contra los emuladores de Firebase y la API local ([TRAZABILIDAD](../TRAZABILIDAD.md) §8.4). Automatizarlo está en `docs/TODOS.md`.
- Rendimiento (F3.5/RNF-03): prueba manual en dispositivo de gama básica antes de cada release; `flutter run --profile` para animaciones.

## 2. CI (GitHub Actions)

Workflow `ci.yml` en cada PR:
1. **App**: `flutter pub get` → crear `.env` (para analizar y probar basta `cp .env.example .env`; para compilar, desde GitHub Secrets) → `dart run build_runner build --delete-conflicting-outputs` (genera `env.g.dart`; sin él `flutter analyze` falla) → `dart format --set-exit-if-changed` → `flutter analyze` → `flutter test`. Ver [ADR-0013](../adr/0013-configuracion-del-cliente-en-env.md).
2. **Backend**: `pip install -r requirements.txt` → `ruff check` → `pytest`.
3. **Reglas**: tests de reglas contra el emulador (job con `firebase-tools`).
Merge a `main` bloqueado si falla cualquiera (criterio F0.1: "el pipeline básico corre").

Workflow `reminders.yml`: `schedule` (cron) → `curl -H "X-Cron-Key: $KEY" $API/notify/daily-reminders`. Doble función: recordatorios + warm-up del free tier.

## 3. Ambientes

| Ambiente | Proyecto Firebase | API | Uso |
|---|---|---|---|
| `dev` | `guardianes-del-rio-dev` (Spark) | Local (`uvicorn`) o servicio dev en Render | Desarrollo diario; seeds de prueba |
| `prod` | `guardianes-del-rio-prod` (Spark) | Servicio prod en Render | Pilotos con usuarios reales y tiendas |

- La app selecciona ambiente por **flavor** + `--dart-define=API_BASE_URL=...`. Sin `API_BASE_URL`, o sin Firebase, queda en el modo local: progreso simulado en el teléfono (ADR-0020). Las claves del cliente de cada proyecto Firebase van en `.env` y `google-services.json`, fuera del repo (ADR-0013); `firebase_options_dev.dart` las lee de `Env` y ya no se regenera con FlutterFire CLI.
- **Web (solo desarrollo):** `firebase_options_dev.dart` aún no tiene config web (la genera F0.1). Mientras tanto, `flutter run -d chrome` arranca sin Firebase y la app usa sus fakes (`lib/main.dart`). Cuando exista la config web, Firebase se inicializa solo, sin tocar el código; en Android e iOS un error de configuración sigue deteniendo la app.
- Desarrollo sin red/cuota: Emulator Suite local (Auth+Firestore) — recomendado para trabajar con seeds sin tocar `dev`.
  - **Emuladores:** se levantan con el `projectId` del `.env` de la app (`firebase emulators:start --only auth,firestore --project guardianes-del-rio-dev`), para que la app, el seed (`seed_firestore.py --emulator`) y la API compartan datos.
  - **App:** se conecta con `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` (emulador de Android) o `127.0.0.1` con `adb reverse` (teléfono). El manifiesto `debug` permite HTTP; `release` no.
  - **API:** corre con `FIRESTORE_EMULATOR_HOST` y `FIREBASE_AUTH_EMULATOR_HOST` definidos, y `FIREBASE_PROJECT_ID` igual al de la app.

## 4. Despliegue

### App Flutter
- **v1 / pilotos**: APK por GitHub Releases o Firebase App Distribution (compatible Spark) para docentes y pruebas F5.1.
- Antes de compilar, el job escribe `.env` y `android/app/google-services.json` desde GitHub Secrets y corre `build_runner` (ADR-0013).
- **Tiendas (F5.3)**: `flutter build appbundle` → Google Play (prioritario, RNF-01); iOS después. Checklist de tienda: política de privacidad publicada, declaración de datos, apto para familias.

### Backend (Render free tier)
- Deploy automático desde `main` (carpeta `backend/`, Dockerfile). PRs no despliegan.
- **Crear el servicio** (ADR-0043), con `render.yaml` ya en `main`:
  1. Generar la clave en Firebase Console → `guardianes-del-rio-dev` → Configuración del proyecto → Cuentas de servicio, y guardarla fuera del repo.
  2. Abrir `https://render.com/deploy?repo=https://github.com/astalberto/Proyecto_GuardianesDelRio` y pegar el JSON completo en `FIREBASE_SERVICE_ACCOUNT`. Render genera `CRON_KEY` y `PUSH_TOPIC_SECRET`.
  3. Comprobar: `GET /healthz` responde 200, y `POST /me` con `Authorization: Bearer x` responde 401. Un 503 `auth_not_configured` quiere decir que el JSON falta o está mal pegado.
  4. Abrir la app con `--dart-define=API_BASE_URL=https://<servicio>.onrender.com`.
- **Foto de los reportes:** `CLOUDINARY_API_SECRET`, `CLOUDINARY_UPLOAD_PRESET` y `PHOTO_UPLOADS_ENABLED=true` se agregan a mano en el panel.
- `/healthz` como health check. Cold start (~30–60 s tras 15 minutos sin uso) mitigado porque la app la despierta al abrirse (ADR-0043), por la cola de eventos del cliente y por el cron (ARCHITECTURE.md §1.6).
- Portabilidad: el Dockerfile corre igual en Railway/Fly/PythonAnywhere; migrar es cambiar `API_BASE_URL`.

### Reglas e índices de Firestore
- Solo desde `main` (manual o job de CI): `firebase deploy --only firestore:rules,firestore:indexes`.
- Cambios de reglas requieren PR con test de reglas que cubra el cambio.

### Seeds de contenido
- `firebase/seeds/` + script Python (usa Admin SDK) para cargar ríos/sectores/lecciones iniciales a `dev` y, aprobado el contenido, a `prod`.

## 5. Definición de "listo para release" (v1)

- CI verde en `main`; cero errores críticos abiertos (F5.2).
- Checklist de seguridad (§1.6) ejecutada.
- Probado en un dispositivo Android de gama básica.
- Reglas desplegadas y versión de contenido cargada en `prod`.
