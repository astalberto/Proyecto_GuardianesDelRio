# Guardianes del Río 🌊

App móvil educativa sobre los ríos de Loja, Ecuador (Malacatos, Zamora y Jipiro). Combina información ambiental, aprendizaje interactivo y gamificación para que niños y jóvenes conozcan y cuiden sus ríos. Nace del Taller de Proyectos Urbano Arquitectónicos II.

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
├── adr/              # Decisiones de arquitectura: ADR-0001…0008 aceptadas, 0011 y 0012 propuestas (0009 y 0010 reservadas para D1 y D3)
├── TRAZABILIDAD.md   # Requerimiento → historia → diseño → código → pruebas, y estado de cada historia
└── *.md              # Plan, estándar de diseño, requerimientos y material fuente del taller
```

## Empezar

1. **Leer primero:** [docs/PLAN_DE_IMPLEMENTACION.md](docs/PLAN_DE_IMPLEMENTACION.md), [docs/ESTANDAR_DE_DISENO.md](docs/ESTANDAR_DE_DISENO.md), [docs/architecture/ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md) y [CONTRIBUTING.md](CONTRIBUTING.md). Qué está hecho y dónde: [docs/TRAZABILIDAD.md](docs/TRAZABILIDAD.md).
2. **App** (desde `guardianes_del_rio/`). Las claves no están en el repo ([ADR-0013](docs/adr/0013-configuracion-del-cliente-en-env.md)); la primera vez:
   1. Copia `.env.example` como `.env` y completa los valores (Firebase Console → `guardianes-del-rio-dev` → Configuración del proyecto → Tus apps, o pídelos al equipo por un canal privado).
   2. Descarga `google-services.json` de la app Android en esa misma pantalla y ponlo en `android/app/`.
   3. `flutter pub get && dart run build_runner build --delete-conflicting-outputs` (genera `lib/core/config/env.g.dart`; repítelo cada vez que cambie `.env`).
   4. `flutter run`. Opcional: `--dart-define=API_BASE_URL=...` (por defecto `http://localhost:8000`).
   - Para iterar rápido sin emulador: `flutter run -d chrome`. Mientras no exista la config web de Firebase (F0.1), en web la app arranca sin Firebase y usa los fakes.
   - Antes de un PR: `flutter analyze && flutter test` (ver [guardianes_del_rio/README.md](guardianes_del_rio/README.md)).
   - `.env`, `env.g.dart` y `google-services.json` nunca se commitean; la config de prod solo existirá en CI.
   - Las reglas exigen usuario autenticado (Auth anónimo sirve). App ID: `ec.edu.guardianesdelrio`.
3. **Backend:** `cd backend && pip install -r requirements.txt && uvicorn app.main:app --reload`. Pruebas y lint, desde `backend/`: `ruff check . && pytest`. Por ahora la API solo expone `GET /healthz` y no necesita `.env`. La imagen para Render se construye con `docker build -t guardianes-api backend`.
4. **Emuladores:** `cd firebase && firebase emulators:start --only firestore --project guardianes-del-rio-dev` para trabajar sin tocar cuota. Tests de reglas: `cd firebase && npm install && npm test`.
5. **Seed de contenido** (zonas, sectores, juegos): `cd backend && python scripts/seed_firestore.py --project guardianes-del-rio-dev --emulator`. Para escribir en dev/prod hace falta una service account propia vía `GOOGLE_APPLICATION_CREDENTIALS` (nunca dentro del repo).

## Reglas de oro (resumen — la lista completa está en [CLAUDE.md](CLAUDE.md))

- Ningún ViewModel toca Firebase ni HTTP: eso es de la capa Data.
- Los puntos, insignias y ranking **solo** los escribe el backend. El cliente emite eventos.
- Un módulo nunca importa los internals de otro: contratos de `core/` y eventos.
- `main` siempre compila; todo entra por PR revisado.
