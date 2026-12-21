# CLAUDE.md — Guardianes del Río

App móvil informativa y de reportes ciudadanos sobre los ríos de Loja (Ecuador). Equipo universitario de 3 devs con **división vertical por features**: Cody (ríos/mapa/calidad del agua), Josué (lecciones/juegos/misiones), Alberto (auth/perfil/gamificación/notificaciones).

**Público:** jóvenes y público general; sin enfoque infantil ni control parental ([ADR-0026](docs/adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md)). Toda pantalla cumple el checklist de accesibilidad y la guía de contenido de `docs/PLAN_DE_IMPLEMENTACION.md` §2. Sin cuenta solo se explora lo informativo; reportar, jugar y ganar Gotas XP piden cuenta (correo verificado o Google).
**Solo móvil:** Android (prioritario, gama básica como referencia) e iOS, orientación vertical, probado a 360 de ancho. Sin escritorio y sin web como producto; la administración de la v1 es por scripts y API. **Web se usa solo para desarrollo** (`flutter run -d chrome`, sin emulador de Android): lo que no soporta web (Mapbox, FCM, cámara) va detrás de su DataSource con un sustituto, y `kIsWeb` nunca aparece en Domain ni en los ViewModels. Rendimiento, permisos y gestos se validan en un Android físico por USB (§2.5 del plan).

## Stack (decidido — no proponer alternativas sin ADR nuevo)

- **App:** Flutter (Dart ^3.13) en `guardianes_del_rio/` · Riverpod (Notifier = ViewModel, providers = DI) · go_router · Clean Architecture + MVVM, feature-first.
- **Firebase plan Spark (gratuito)**: Auth (email/Google/anónimo, roles por custom claims), **Firestore** (única BD), FCM. **NO hay Cloud Functions ni Firebase Storage** (requieren Blaze) — no sugerirlos.
- **Backend:** FastAPI (Python) en `backend/`, Docker en Render free tier, Firebase Admin SDK con service account (solo env vars). Procesa eventos de progreso, puntos/insignias, ranking, moderación de reportes, FCM, proxy de calidad del agua.
- **Mapas:** Mapbox (`MAPBOX_TOKEN` en `.env`, nunca commiteado).
- **Config del cliente:** claves (Firebase, Mapbox) en `guardianes_del_rio/.env`, leídas con `envied` vía la clase `Env` generada (`dart run build_runner build`); `google-services.json` se arma con `dart tool/google_services.dart` (ADR-0043), no se descarga; `.env`, `env.g.dart` y `google-services.json` no se commitean; plantilla `.env.example` (ADR-0013). `FLAVOR` y `API_BASE_URL` siguen con `--dart-define`. No correr `flutterfire configure`: reescribiría las claves en el código. **Fotos de usuarios:** Cloudinary con firma emitida por la API. **Calidad del agua:** API externa consumida/cacheada por el backend (no se desarrolla ingesta de sensores).
- Ambientes: flavors `dev`/`prod`, dos proyectos Firebase; desarrollo local con Emulator Suite.

## Documentos de referencia (leer antes de diseñar o cambiar algo)

- `docs/PLAN_DE_IMPLEMENTACION.md` — sprints, quién hace qué, decisiones pendientes (D1–D12), línea de corte del MVP.
- `docs/ESTANDAR_DE_DISENO.md` — **única fuente de verdad visual**: tokens, componentes, patrones de pantalla. La UI no usa valores fuera de él.
- **Barra inferior (D2):** Inicio · Mapa · [Escanear] · Retos · Perfil (estándar §8.2; reemplaza RF-09). Desde #34, Reportar va en el centro hasta que se apruebe D1 (ADR-0037 y enmienda E-07, propuestas). En el código la pestaña ya se llama Retos (ADR-0028); el estándar y el plan dirán "Retos" cuando se apruebe la enmienda E-03, hoy propuesta. Misiones vive dentro de Retos desde ADR-0037.
- **Recompensa = "Gotas XP".** Los retos y las misiones otorgan Gotas XP (fuentes distintas de la misma economía), siempre calculadas en el backend. Los valores, topes, niveles y canjes se diseñan en el Sprint 6 (D6); hasta entonces son provisionales y viven como datos/configuración, nunca hardcodeados en la app.
- `docs/architecture/ARCHITECTURE.md` — capas, flujos, responsabilidades Firebase vs API.
- `docs/architecture/PROJECT_STRUCTURE.md` — dónde vive cada pieza (seguir exactamente).
- `docs/architecture/DATA_MODEL.md` — entidades y colecciones Firestore.
- `docs/architecture/API_CONTRACTS.md` — contratos de repos, **esquema de eventos**, endpoints. Cambiar un contrato = PR aprobado por los 3.
- `docs/architecture/SECURITY.md` — reglas Firestore, roles, privacidad de menores (LOPDP Ecuador).
- `docs/architecture/TESTING_DEPLOYMENT.md` — qué testear por capa, CI, despliegue.
- `docs/adr/` — decisiones tomadas, con su índice y estado en `docs/adr/README.md`; una decisión nueva ⇒ ADR nuevo.
- `docs/Reparto.md` — fases F0–F5 y dueños; `docs/requerimientos_app_guardianes_del_rio.md` — RF/RNF.
- `docs/TRAZABILIDAD.md` — «Estado» del proyecto y matriz requerimiento → historia → diseño → código → pruebas: estado de cada historia, rutas de la app y desviaciones respecto a estos documentos.

## Reglas arquitectónicas obligatorias (se verifican en revisión de código)

1. Ningún ViewModel importa Firebase/HTTP — solo use cases y entidades. Los SDKs externos solo se importan en `features/*/data/datasources/` y `core/data/`.
2. Lógica de negocio en Domain (use cases), no en widgets ni ViewModels.
3. Use cases dependen de contratos (`abstract interface class` en `domain/repositories/`); implementaciones en `data/repositories/`.
4. `features/X/**` nunca importa `features/Y/**` — lo compartido se promueve a `core/` (única fuente de verdad: User, ProgressEvent, Failure, theme, router, ApiClient, EventQueue).
5. **Puntos/insignias/ranking/progreso: solo los escribe el backend.** El cliente emite `ProgressEvent` con ID determinista (`{uid}_{refId}_{type}[_{yyyymmdd}]`) vía `POST /events`; nunca envía puntos ni scores (el servidor recalcula). Idempotencia = create-only del doc evento en transacción.
6. Reglas Firestore deny-by-default (`firebase/firestore.rules` es la fuente de verdad; cambios con tests de reglas).
7. Privacidad (hay adolescentes de 13 a 17, menores para la LOPDP): minimización (alias regulado; ni correo ni nombre real en nada que vean otros), ranking seudonimizado sin uid, nada público sin moderación, y "Eliminar mi cuenta" borra todo.
8. Sin abstracciones sin necesidad real; sin duplicar lógica entre app y backend (lecturas → SDK Firestore directo desde DataSources; escrituras críticas → API).
9. Secretos solo en env vars/GitHub secrets (`.env`, service account, Cloudinary, X-Cron-Key). Si un secreto se commitea: rotar credencial.
10. Errores: DataSources lanzan excepciones → RepositoryImpl convierte a `Failure` (sealed, `core/error/`) → ViewModel expone `AsyncValue`.

## Convenciones

- Commits: Conventional Commits `tipo(ámbito): descripción` (`feat(rivers): ...`). Ramas: `feature/<modulo>-<desc>`. `main` protegida, PR con ≥1 revisión, squash merge.
- Código y nombres de clases en inglés; docs y UI en español.
- Tests mínimos por historia: use case feliz + 1 error, y ViewModel con lógica (mocktail, ProviderContainer overrides). Backend: pytest, con test de idempotencia obligatorio si se tocan reglas de puntos.
- Al tocar módulo ajeno: solo con revisión del dueño (tabla en CONTRIBUTING.md).
- Composición (ADR-0012, propuesta): `features/X/X_providers.dart` crea repositorios y use cases, y los ViewModels solo leen sus providers de use case; `core/navigation/app_router.dart` es el único archivo de `core/` que importa features (sus pantallas). Son las únicas excepciones a las reglas de imports.
- Al terminar un trabajo: actualizar `docs/TRAZABILIDAD.md` (su «Estado» se reescribe, sin agregar entradas de bitácora, y lleva solo el último conteo de pruebas), la línea "Avance" del sprint en el plan y, solo si cambia el resumen, el "Estado actual" de este archivo. Cada dato tiene un solo hogar: los demás documentos enlazan. Una decisión nueva ⇒ ADR y su fila en `docs/adr/README.md` (0009 es la propuesta de D1; 0010 queda sin usar porque D3 se descartó; 0014 está reservada).

## Comandos

```bash
# App (desde guardianes_del_rio/) — antes: .env desde .env.example y `dart tool/google_services.dart`
flutter pub get && dart run build_runner build --delete-conflicting-outputs   # genera Env desde .env
flutter analyze && flutter test
flutter run                                   # modo local: progreso simulado, sin API (ADR-0020)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2   # modo servidor contra los emuladores (AVD)
flutter run -d chrome                         # iterar UI sin emulador (sin config web de Firebase usa los fakes)
# Backend (desde backend/; config en backend/.env, plantilla en .env.example)
pip install -r requirements.txt && ruff check . && pytest
uvicorn app.main:app --reload                 # con FIRESTORE_EMULATOR_HOST y FIREBASE_AUTH_EMULATOR_HOST apunta a los emuladores
# Firebase (desde firebase/)
firebase emulators:start --only auth,firestore --project guardianes-del-rio-dev   # el projectId del .env de la app; sin cuota
python ../backend/scripts/seed_firestore.py --project guardianes-del-rio-dev --emulator   # con FIRESTORE_EMULATOR_HOST=127.0.0.1:8080
npm test                                      # tests de reglas (levanta su propio emulador)
firebase emulators:exec --only auth,firestore --project demo-guardianes "cd ../backend && .venv/Scripts/python -m pytest -m emulator"   # en Windows, con barras invertidas
firebase deploy --only firestore:rules        # solo desde main
```

## Estado actual

Resumen corto. El estado completo (qué hay en `main`, las pruebas y la infraestructura) vive en `docs/TRAZABILIDAD.md`, «Estado»; lo pendiente, en `docs/TODOS.md`; las ADR y su estado, en `docs/adr/README.md`. Aquí no se repiten conteos de pruebas ni bitácoras por rama.

- **`main`** integra todo hasta #43 (2026-12-21). Incluye:
  - cuentas con correo y Google, Retos, el panel de administración con moderación, Gotas XP, alertas de crecida y fotos de los ríos;
  - el cierre del MVP: foto, historial y push del reporte, capa de aprobados en el mapa y 14 lecciones;
  - los 10 niveles del río, con el tope diario de lo repetible (ADR-0036);
  - la reorganización de la información (ADR-0037): Reportar en el centro de la barra, Misiones en Retos, alertas en `core/` y avisos por zona;
  - la validación de los eventos de lecciones en `POST /events`;
  - tres retos ambientales con fuentes oficiales de un registro que valida el exportador (ADR-0038, `SCHEMA_VERSION` 4);
  - la revisión de toda la app (#38): un 422 de `POST /events` ya no invita a reintentar, `SharedPreferences` sale de los repositorios y las métricas se apilan con el texto grande (E-08);
  - el caudal estimado de los ríos (#39) y la UI pensada para el público (#40 y #41), que se detallan abajo. Entraron sin la revisión de sus dueños, que sigue pendiente.
- **Dos modos** (ADR-0020). El **local** (`flutter run`) funciona sin cuenta ni backend: contenido empaquetado en `assets/content/` (generado desde `firebase/seeds/` con `backend/scripts/export_app_content.py`), progreso simulado con las reglas provisionales de `gamification.json` y reportes en el teléfono. El **servidor** se activa con `--dart-define=API_BASE_URL` y Firebase: sesión con Firebase Auth, contenido de Firestore con lo empaquetado de respaldo (ADR-0021), Gotas XP por `POST /events` con cola sin conexión (ADR-0022) y reportes por `POST /reports/new` (ADR-0025). Un invitado solo lee.
- **Sin pantalla:** el escáner y el QR (D1), el recorrido de misión y el ranking (D12). ADR-0037 borró sus pantallas "Próximamente" y el ranking de muestra.
- **Caudal estimado (#39; ADR-0039, ADR-0040, E-09 y E-10, propuestas):**
  - Eco-Datos muestra el caudal que calcula el modelo de GEOGLOWS, siempre como "Estimado", en lugar del "Pronto" de los sensores: un río por tarjeta, con su foto, su caudal y qué tan peligroso está, y debajo sus tramos.
  - En el modo servidor lo guarda en `riverFlows/` la misma pasada que decide las alertas. En el modo local lo pide la app, y es la única excepción a que la API externa solo la conozca el backend.
  - En el modo local, la app calcula las alertas con ese pronóstico y la regla del backend, y las muestra con la app abierta. El caudal pasa a `core/` porque lo usan las alertas.
  - El push dice el río, el peligro ("peligro moderado" o "peligro alto"), el pico y su hora.
  - Las lecturas de sensores y la calidad del agua siguen sin proveedor (D5). Además, `GdrScreen` separa para el lector de pantalla cada texto y cada botón.
- **UI pensada para el público (#40 y #41; ADR-0041 y E-11, propuestas):**
  - Inicio dice cómo están los tres ríos, y Eco-Datos empieza por ellos salvo que haya una alerta vigente;
  - las lecciones, los retos y las misiones especiales van en filas compactas con su dificultad, su avance y sus Gotas XP, y Lecciones muestra "Tu avance";
  - la cabecera dice "Gotas XP" donde cabe, y ya no queda "con una persona adulta".
- **Menos carga visual (#43; ADR-0042 y E-12 a E-14, propuestas):**
  - Eco-Datos se llama "Cómo están los ríos" y dice qué hacer y el 911 una sola vez (`FloodSafetyBox`); el detalle (lo que indica el INAMHI, las fuentes y los sensores) se pliega;
  - debajo del carrusel, el río elegido tiene tres pestañas: Caudal (un tramo a la vez, con pastillas), Alertas (las del río y las de toda la ciudad) y Periódico (cada dato se abre al tocarlo). Una alerta vigente sigue arriba, fuera de las pestañas;
  - Inicio deja el río destacado y los accesos, y el saludo no repite las Gotas XP; "Sigue aprendiendo" es su propia sección, con el avance;
  - Lecciones es una tabla numerada de sur a norte, con una banda por zona; Perfil muestra 3 insignias; las fichas acortan el periódico y suben los sectores.
- **Firebase `dev` y la API (rama `feature/core-firebase-dev-funcional`; ADR-0043, propuesta):**
  - `render.yaml` crea la API, que recibe la service account en `FIREBASE_SERVICE_ACCOUNT`; la app la despierta al abrirse y guarda el apodo elegido hasta que el servidor lo recibe;
  - `dev` tiene las reglas y el contenido de `main` (esquema 4) desde el 2026-12-21. El recorrido completo pasó en la app contra los emuladores y por HTTP contra `dev`.
- **Destapa el puente (rama `feature/games-destapa-puente-arrastrando`; ADR-0044, propuesta):** ya no es como el Limpiador: se arrastra lo que tapa tres arcos, sin reloj. El contenido pasa al esquema 5, que falta en `dev`.
- **Infraestructura pendiente** (TODOS, "Encender `dev` de punta a punta"): la API no está en Render, así que la app solo guarda en `dev` con la API en una computadora y la service account. El CI solo tiene el cron de las alertas, que simula hasta que exista el secret `FIREBASE_SERVICE_ACCOUNT_DEV`. Faltan el secret y el preset de Cloudinary para la foto, y proteger `main`.
- **Brechas** entre el estándar y la arquitectura: los canjes no están en DATA_MODEL ni en API_CONTRACTS (D6); los tótems QR solo tienen la propuesta ADR-0009 (D1).
- **Falta aprobar** casi todas las ADR desde la 0009, los contratos y las enmiendas E-01 y E-03 a E-14: la lista única está en `docs/TODOS.md`, «Los tres».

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
