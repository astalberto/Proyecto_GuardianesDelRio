# Guardianes del Río 🌊

App móvil informativa y de reportes ciudadanos sobre los ríos de Loja, Ecuador (Malacatos, Zamora y Jipiro). Combina información ambiental, aprendizaje interactivo y gamificación para que jóvenes y público general conozcan y cuiden sus ríos ([ADR-0026](docs/adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md)). Nace del Taller de Proyectos Urbano Arquitectónicos II.

## Módulos y equipo

| Integrante | Módulo (vertical, de datos a pantalla) |
|---|---|
| **Cody** | Información y mapa: catálogo de ríos, fichas, mapa interactivo, calidad del agua, fauna y flora |
| **Josué** | Aprendizaje y juegos: lecciones, quizzes, minijuegos, retos |
| **Alberto** | Perfil y gamificación: registro, avatar, puntos, insignias, ranking, notificaciones |

## Stack

- **App:** Flutter + Riverpod — Clean Architecture + MVVM, organización feature-first
- **Backend:** Firebase plan Spark (Auth, Firestore, FCM) + API FastAPI (Python) en Render con Firebase Admin SDK
- **Mapas:** Mapbox · **Imágenes de usuarios:** Cloudinary · **Calidad del agua:** API externa (consumida vía backend)

## Estructura del repo

```
guardianes_del_rio/   # App Flutter
backend/              # API FastAPI (motor de puntos, moderación, notificaciones)
firebase/             # Reglas de Firestore, índices y seeds
docs/
├── architecture/     # ARCHITECTURE, PROJECT_STRUCTURE, DATA_MODEL, API_CONTRACTS, SECURITY, TESTING_DEPLOYMENT
├── adr/              # Decisiones de arquitectura; índice y estado de cada una en adr/README.md
├── TRAZABILIDAD.md   # Estado del proyecto y requerimiento → historia → diseño → código → pruebas
└── *.md              # Plan, estándar de diseño, requerimientos y material fuente del taller
```

## Empezar

1. **Leer primero:** [docs/PLAN_DE_IMPLEMENTACION.md](docs/PLAN_DE_IMPLEMENTACION.md), [docs/ESTANDAR_DE_DISENO.md](docs/ESTANDAR_DE_DISENO.md), [docs/architecture/ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md) y [CONTRIBUTING.md](CONTRIBUTING.md). Qué está hecho y dónde: [docs/TRAZABILIDAD.md](docs/TRAZABILIDAD.md).
2. **App** (desde `guardianes_del_rio/`; la guía completa, también para probar en un teléfono por USB, está en [guardianes_del_rio/README.md](guardianes_del_rio/README.md)). Las claves no están en el repo ([ADR-0013](docs/adr/0013-configuracion-del-cliente-en-env.md)); la primera vez:
   1. Copia `.env.example` como `.env` y completa los valores (Firebase Console → `guardianes-del-rio-dev` → Configuración del proyecto → Tus apps, o pídelos al equipo por un canal privado).
   2. `dart tool/google_services.dart`: arma `android/app/google-services.json` con las claves de `.env` ([ADR-0043](docs/adr/0043-poner-en-marcha-firebase-dev-y-la-api.md)). No lo descargues de la consola: trae una clave vencida.
   3. `flutter pub get && dart run build_runner build --delete-conflicting-outputs` (genera `lib/core/config/env.g.dart`; repítelo cada vez que cambie `.env`).
   4. `flutter run`: arranca en el modo local, con el progreso calculado en el teléfono y sin API. Para el modo servidor ([ADR-0020](docs/adr/0020-sesion-con-firebase-auth-y-modos-local-y-servidor.md)) se agrega `--dart-define=API_BASE_URL=http://10.0.2.2:8000` (emulador de Android) y, contra los emuladores de Firebase, `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2`.
   - Para iterar rápido sin emulador: `flutter run -d chrome`. Mientras no exista la config web de Firebase (F0.1), en web la app arranca sin Firebase y usa los fakes.
   - Antes de un PR: `flutter analyze && flutter test` (ver [guardianes_del_rio/README.md](guardianes_del_rio/README.md)).
   - `.env`, `env.g.dart` y `google-services.json` nunca se commitean; la config de prod solo existirá en CI.
   - Las reglas exigen usuario autenticado (Auth anónimo sirve). App ID: `ec.edu.guardianesdelrio`.
3. **Backend:** `cd backend && pip install -r requirements.txt && uvicorn app.main:app --reload`. Pruebas y lint, desde `backend/`: `ruff check . && pytest`.
   - **Endpoints:** la lista vigente está en [API_CONTRACTS](docs/architecture/API_CONTRACTS.md) §4.
   - **Configuración:** copia `backend/.env.example` como `backend/.env`. El secret de Cloudinary va solo ahí, nunca en el repo.
   - **Contra los emuladores:** define en la terminal `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080` y `FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099`. Las pruebas contra los emuladores están en [TESTING_DEPLOYMENT](docs/architecture/TESTING_DEPLOYMENT.md) §1.4.
   - **Render:** el servicio se crea con [render.yaml](render.yaml); los pasos están en [TESTING_DEPLOYMENT](docs/architecture/TESTING_DEPLOYMENT.md) §4. La imagen se prueba con `docker build -t guardianes-api backend`.
4. **Emuladores:** `cd firebase && firebase emulators:start --only auth,firestore --project guardianes-del-rio-dev` para trabajar sin tocar cuota. Tests de reglas: `cd firebase && npm install && npm test`.
5. **Seed de contenido** (zonas, sectores, juegos): `cd backend && python scripts/seed_firestore.py --project guardianes-del-rio-dev --emulator`. Para escribir en dev/prod hace falta una service account propia vía `GOOGLE_APPLICATION_CREDENTIALS` (nunca dentro del repo).

## Reglas de oro (resumen — la lista completa está en [CLAUDE.md](CLAUDE.md))

- Ningún ViewModel toca Firebase ni HTTP: eso es de la capa Data.
- Los puntos, insignias y ranking **solo** los escribe el backend. El cliente emite eventos.
- Un módulo nunca importa los internals de otro: contratos de `core/` y eventos.
- `main` siempre compila; todo entra por PR revisado.
