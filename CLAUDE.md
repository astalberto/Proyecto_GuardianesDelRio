# CLAUDE.md — Guardianes del Río

App móvil educativa sobre los ríos de Loja (Ecuador). Equipo universitario de 3 devs con **división vertical por features**: Cody (ríos/mapa/calidad del agua), Josué (lecciones/juegos/misiones), Alberto (auth/perfil/gamificación/notificaciones).

**Público:** todo público, pero se diseña primero para niños (8–12) y jóvenes (13–17). Toda pantalla cumple el checklist de experiencia infantil y la guía de contenido en dos niveles de `docs/PLAN_DE_IMPLEMENTACION.md` §2.
**Solo móvil:** Android (prioritario, gama básica como referencia) e iOS, orientación vertical, probado a 360 de ancho. Sin escritorio y sin web como producto; la administración de la v1 es por scripts y API. **Web se usa solo para desarrollo** (`flutter run -d chrome`, sin emulador de Android): lo que no soporta web (Mapbox, FCM, cámara) va detrás de su DataSource con un sustituto, y `kIsWeb` nunca aparece en Domain ni en los ViewModels. Rendimiento, permisos y gestos se validan en un Android físico por USB (§2.5 del plan).

## Stack (decidido — no proponer alternativas sin ADR nuevo)

- **App:** Flutter (Dart ^3.13) en `guardianes_del_rio/` · Riverpod (Notifier = ViewModel, providers = DI) · go_router · Clean Architecture + MVVM, feature-first.
- **Firebase plan Spark (gratuito)**: Auth (email/Google/anónimo, roles por custom claims), **Firestore** (única BD), FCM. **NO hay Cloud Functions ni Firebase Storage** (requieren Blaze) — no sugerirlos.
- **Backend:** FastAPI (Python) en `backend/`, Docker en Render free tier, Firebase Admin SDK con service account (solo env vars). Procesa eventos de progreso, puntos/insignias, ranking, moderación de reportes, FCM, proxy de calidad del agua.
- **Mapas:** Mapbox (`MAPBOX_TOKEN` en `.env`, nunca commiteado).
- **Config del cliente:** claves (Firebase, Mapbox) en `guardianes_del_rio/.env`, leídas con `envied` vía la clase `Env` generada (`dart run build_runner build`); `.env`, `env.g.dart` y `google-services.json` no se commitean; plantilla `.env.example` (ADR-0013). `FLAVOR` y `API_BASE_URL` siguen con `--dart-define`. No correr `flutterfire configure`: reescribiría las claves en el código. **Fotos de usuarios:** Cloudinary con firma emitida por la API. **Calidad del agua:** API externa consumida/cacheada por el backend (no se desarrolla ingesta de sensores).
- Ambientes: flavors `dev`/`prod`, dos proyectos Firebase; desarrollo local con Emulator Suite.

## Documentos de referencia (leer antes de diseñar o cambiar algo)

- `docs/PLAN_DE_IMPLEMENTACION.md` — sprints, quién hace qué, decisiones pendientes (D1–D10), línea de corte del MVP.
- `docs/ESTANDAR_DE_DISENO.md` — **única fuente de verdad visual**: tokens, componentes, patrones de pantalla. La UI no usa valores fuera de él.
- **Barra inferior decidida:** Inicio · Mapa · [Escanear] · Jugar · Perfil (estándar §8.2; reemplaza RF-09). Misiones vive dentro de Inicio.
- **Recompensa = "Gotas XP".** Jugar y Misiones otorgan Gotas XP (fuentes distintas de la misma economía), siempre calculadas en el backend. Los valores, topes, niveles y canjes se diseñan en el Sprint 6 (D6); hasta entonces son provisionales y viven como datos/configuración, nunca hardcodeados en la app.
- `docs/architecture/ARCHITECTURE.md` — capas, flujos, responsabilidades Firebase vs API.
- `docs/architecture/PROJECT_STRUCTURE.md` — dónde vive cada pieza (seguir exactamente).
- `docs/architecture/DATA_MODEL.md` — entidades y colecciones Firestore.
- `docs/architecture/API_CONTRACTS.md` — contratos de repos, **esquema de eventos**, endpoints. Cambiar un contrato = PR aprobado por los 3.
- `docs/architecture/SECURITY.md` — reglas Firestore, roles, privacidad de menores (LOPDP Ecuador).
- `docs/architecture/TESTING_DEPLOYMENT.md` — qué testear por capa, CI, despliegue.
- `docs/adr/` — decisiones tomadas; una decisión nueva ⇒ ADR nuevo.
- `docs/Reparto.md` — fases F0–F5 y dueños; `docs/requerimientos_app_guardianes_del_rio.md` — RF/RNF.
- `docs/TRAZABILIDAD.md` — matriz requerimiento → historia → diseño → código → pruebas: estado de cada historia, rutas de la app y desviaciones respecto a estos documentos.

## Reglas arquitectónicas obligatorias (se verifican en revisión de código)

1. Ningún ViewModel importa Firebase/HTTP — solo use cases y entidades. Los SDKs externos solo se importan en `features/*/data/datasources/` y `core/data/`.
2. Lógica de negocio en Domain (use cases), no en widgets ni ViewModels.
3. Use cases dependen de contratos (`abstract interface class` en `domain/repositories/`); implementaciones en `data/repositories/`.
4. `features/X/**` nunca importa `features/Y/**` — lo compartido se promueve a `core/` (única fuente de verdad: User, ProgressEvent, Failure, theme, router, ApiClient, EventQueue).
5. **Puntos/insignias/ranking/progreso: solo los escribe el backend.** El cliente emite `ProgressEvent` con ID determinista (`{uid}_{refId}_{type}[_{yyyymmdd}]`) vía `POST /events`; nunca envía puntos ni scores (el servidor recalcula). Idempotencia = create-only del doc evento en transacción.
6. Reglas Firestore deny-by-default (`firebase/firestore.rules` es la fuente de verdad; cambios con tests de reglas).
7. Datos de menores: minimización (alias, rango de edad, sin datos reales), ranking seudonimizado sin uid, nada público sin moderación.
8. Sin abstracciones sin necesidad real; sin duplicar lógica entre app y backend (lecturas → SDK Firestore directo desde DataSources; escrituras críticas → API).
9. Secretos solo en env vars/GitHub secrets (`.env`, service account, Cloudinary, X-Cron-Key). Si un secreto se commitea: rotar credencial.
10. Errores: DataSources lanzan excepciones → RepositoryImpl convierte a `Failure` (sealed, `core/error/`) → ViewModel expone `AsyncValue`.

## Convenciones

- Commits: Conventional Commits `tipo(ámbito): descripción` (`feat(rivers): ...`). Ramas: `feature/<modulo>-<desc>`. `main` protegida, PR con ≥1 revisión, squash merge.
- Código y nombres de clases en inglés; docs y UI en español.
- Tests mínimos por historia: use case feliz + 1 error, y ViewModel con lógica (mocktail, ProviderContainer overrides). Backend: pytest, con test de idempotencia obligatorio si se tocan reglas de puntos.
- Al tocar módulo ajeno: solo con revisión del dueño (tabla en CONTRIBUTING.md).
- Composición (ADR-0012, propuesta): `features/X/X_providers.dart` crea repositorios y use cases, y los ViewModels solo leen sus providers de use case; `core/navigation/app_router.dart` es el único archivo de `core/` que importa features (sus pantallas). Son las únicas excepciones a las reglas de imports.
- Al terminar un trabajo: actualizar `docs/TRAZABILIDAD.md`, marcar el avance en el plan y el "Estado actual" de este archivo; una decisión nueva ⇒ ADR (0009 y 0010 reservados para D1 y D3).

## Comandos

```bash
# App (desde guardianes_del_rio/) — antes: .env desde .env.example y android/app/google-services.json
flutter pub get && dart run build_runner build --delete-conflicting-outputs   # genera Env desde .env
flutter analyze && flutter test
flutter run --dart-define=API_BASE_URL=http://localhost:8000
flutter run -d chrome                         # iterar UI sin emulador (sin config web de Firebase usa los fakes)
# Backend (desde backend/)
pip install -r requirements.txt && uvicorn app.main:app --reload && pytest
# Firebase
firebase emulators:start                      # desarrollo local sin cuota
firebase deploy --only firestore:rules        # solo desde main
```

## Estado actual

- **MVP local cerrado** (2026-11-18, ramas `feature/mvp-ui` y `feature/mvp-cierre`; ADR-0015 y ADR-0016): funciona sin cuenta ni backend, con contenido empaquetado en `guardianes_del_rio/assets/content/` (generado desde `firebase/seeds/` con `backend/scripts/export_app_content.py`), progreso calculado por `SimulatedProgressRepository` (reglas provisionales de D6 en `gamification.json`) y una sesión de invitado local. Con el sprint de estabilización, 163 tests en verde, y Mapbox y el recorrido completo probados en un Pixel 8 (`docs/TRAZABILIDAD.md` §8). Falta probarlo en un Android de gama básica.
- `guardianes_del_rio/`: Firebase `dev` con la config en `.env` (`envied`), Riverpod, go_router, `mapbox_maps_flutter`, `shared_preferences` y `lucide_icons_flutter`; solo `android/`, `ios/` y `web/` (desarrollo), en vertical. `core/` tiene `config/`, `error/` (`Failure`, `appRetryPolicy`), `domain/` (`AppUser`, `River`, `Sector`, `Zone`, `PlayerProgress`, `ProgressEvent` con su ID, y los contratos de ríos, sesión y eventos), `data/` (contenido, mapa Mapbox, progreso simulado y sesión local), `theme/` (tokens del estándar), `widgets/` (componentes del sistema de diseño, formulario, insignias, estados y `DesignSystemScreen` en `/sistema-de-diseno`) y `navigation/` (árbol del §13 completo). Features: `auth` (Bienvenida), `home`, `map`, `rivers` (fichas), `learning` (Explora, lección, trivia y resultado), `games` (páginas del periódico con actividades, ADR-0018: la trivia se juega, los minijuegos son "Próximamente"), `missions` (avance real desde `PlayerProgress`), `profile`, `gamification` (insignias y ranking de muestra), `water_quality` (Eco-Datos editorial) y `reports` (reportes guardados en el teléfono, sin foto). Siguen como "Próximamente": escáner y QR completado (D1), recorrido de misión y minijuegos. Los tests de widgets montan la app con `test/helpers/pump_app.dart` (360 de ancho, texto al 130 %).
- `firebase/` tiene reglas, tests de reglas y seeds del periódico (propuesta de DATA_MODEL §4, pendiente de aprobar); `backend/` solo `requirements.txt` y los scripts de seed y de exportación. Sin FastAPI, sin `POST /events` y sin `.github/workflows/`. La telemetría de Mapbox está apagada en Android (`MainActivity.kt`); falta iOS. Los seeds ya no traen nombres de menores, pero `dev` conserva la versión anterior hasta recargarlo.
- Brechas abiertas entre el estándar de diseño y la arquitectura: tótems QR y canjes no están todavía en DATA_MODEL ni en API_CONTRACTS (decisiones D1 y D6 del plan).
- Las claves de Firebase `dev` estuvieron commiteadas y siguen en el historial, también después del force push del 2026-11-18: hay que rotarlas (sprint de estabilización en `docs/TODOS.md`, ADR-0013).
- Pendientes de aprobación de los tres: contratos de F0.4 y del MVP (API_CONTRACTS §2.1), ADR-0011, ADR-0012, ADR-0013, ADR-0015, ADR-0016, ADR-0017 y ADR-0018, y la enmienda E-01 del estándar. Avance por historia y desviaciones: `docs/TRAZABILIDAD.md`; pendientes del MVP: `docs/TODOS.md`.

## Skill routing

When the user's request matches an available skill, invoke it via the Skill tool. Route only to skills in the session's available-skills list; answer directly for quick questions or small scoped edits.

Key routing rules:
- Product ideas/brainstorming → invoke /office-hours
- Strategy/scope → invoke /plan-ceo-review
- Architecture → invoke /plan-eng-review
- Design system/plan review → invoke /design-consultation or /plan-design-review
- Full review pipeline → invoke /autoplan
- Bugs/errors → fix them directly: one read-only check of the cause, or a focused failing test first when the cause is unclear; then fix it and run that test
- QA/testing site behavior → invoke /qa or /qa-only
- Code review/diff check → invoke /review
- Visual polish → invoke /design-review
- Building UI → once it renders, invoke /design-review --build <preview url> (opt-in)
- Ship/deploy/PR → invoke /ship (merge + deploy: the user types /land-and-deploy)
- Save progress → invoke /context-save
- Resume context → invoke /context-restore
- Author a backlog-ready spec/issue → invoke /spec
