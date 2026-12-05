# CLAUDE.md — Guardianes del Río

App móvil informativa y de reportes ciudadanos sobre los ríos de Loja (Ecuador). Equipo universitario de 3 devs con **división vertical por features**: Cody (ríos/mapa/calidad del agua), Josué (lecciones/juegos/misiones), Alberto (auth/perfil/gamificación/notificaciones).

**Público:** jóvenes y público general; sin enfoque infantil ni control parental ([ADR-0026](docs/adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md)). Toda pantalla cumple el checklist de accesibilidad y la guía de contenido de `docs/PLAN_DE_IMPLEMENTACION.md` §2. Sin cuenta solo se explora lo informativo; reportar, jugar y ganar Gotas XP piden cuenta (correo verificado o Google).
**Solo móvil:** Android (prioritario, gama básica como referencia) e iOS, orientación vertical, probado a 360 de ancho. Sin escritorio y sin web como producto; la administración de la v1 es por scripts y API. **Web se usa solo para desarrollo** (`flutter run -d chrome`, sin emulador de Android): lo que no soporta web (Mapbox, FCM, cámara) va detrás de su DataSource con un sustituto, y `kIsWeb` nunca aparece en Domain ni en los ViewModels. Rendimiento, permisos y gestos se validan en un Android físico por USB (§2.5 del plan).

## Stack (decidido — no proponer alternativas sin ADR nuevo)

- **App:** Flutter (Dart ^3.13) en `guardianes_del_rio/` · Riverpod (Notifier = ViewModel, providers = DI) · go_router · Clean Architecture + MVVM, feature-first.
- **Firebase plan Spark (gratuito)**: Auth (email/Google/anónimo, roles por custom claims), **Firestore** (única BD), FCM. **NO hay Cloud Functions ni Firebase Storage** (requieren Blaze) — no sugerirlos.
- **Backend:** FastAPI (Python) en `backend/`, Docker en Render free tier, Firebase Admin SDK con service account (solo env vars). Procesa eventos de progreso, puntos/insignias, ranking, moderación de reportes, FCM, proxy de calidad del agua.
- **Mapas:** Mapbox (`MAPBOX_TOKEN` en `.env`, nunca commiteado).
- **Config del cliente:** claves (Firebase, Mapbox) en `guardianes_del_rio/.env`, leídas con `envied` vía la clase `Env` generada (`dart run build_runner build`); `.env`, `env.g.dart` y `google-services.json` no se commitean; plantilla `.env.example` (ADR-0013). `FLAVOR` y `API_BASE_URL` siguen con `--dart-define`. No correr `flutterfire configure`: reescribiría las claves en el código. **Fotos de usuarios:** Cloudinary con firma emitida por la API. **Calidad del agua:** API externa consumida/cacheada por el backend (no se desarrolla ingesta de sensores).
- Ambientes: flavors `dev`/`prod`, dos proyectos Firebase; desarrollo local con Emulator Suite.

## Documentos de referencia (leer antes de diseñar o cambiar algo)

- `docs/PLAN_DE_IMPLEMENTACION.md` — sprints, quién hace qué, decisiones pendientes (D1–D12), línea de corte del MVP.
- `docs/ESTANDAR_DE_DISENO.md` — **única fuente de verdad visual**: tokens, componentes, patrones de pantalla. La UI no usa valores fuera de él.
- **Barra inferior decidida:** Inicio · Mapa · [Escanear] · Retos · Perfil (estándar §8.2 y enmienda E-03; reemplaza RF-09). Retos se llamaba Jugar hasta ADR-0028. Misiones vive dentro de Inicio.
- **Recompensa = "Gotas XP".** Los retos y las misiones otorgan Gotas XP (fuentes distintas de la misma economía), siempre calculadas en el backend. Los valores, topes, niveles y canjes se diseñan en el Sprint 6 (D6); hasta entonces son provisionales y viven como datos/configuración, nunca hardcodeados en la app.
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
- Al terminar un trabajo: actualizar `docs/TRAZABILIDAD.md`, marcar el avance en el plan y el "Estado actual" de este archivo; una decisión nueva ⇒ ADR (0009 es la propuesta de D1; 0010 queda sin usar porque D3 se descartó).

## Comandos

```bash
# App (desde guardianes_del_rio/) — antes: .env desde .env.example y android/app/google-services.json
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

Al 2026-12-04, `main` integra lo siguiente:
- el MVP local y las ramas de cimientos (#13), juegos y lecciones (#14) y reportes (#15);
- las cuentas de ADR-0026 (#18), marcadas abajo como *(cuentas)*;
- los Retos de ADR-0028 (D11, #19), marcados como *(retos)*;
- el perfil de administración de ADR-0029 (#21), marcado como *(admin)*;
- las lecciones de sectores, con el microcopy de #20 (#22), marcadas como *(lecciones)*. Falta el microcopy de Cody y de `core/` (TODOS);
- la moderación de ADR-0030 (#24), marcada como *(moderación)*;
- las Gotas XP informativas de ADR-0027 (#25), marcadas como *(gotas)*;
- las alertas de crecida de ADR-0031 y ADR-0032 (#29), marcadas como *(alertas)*;
- el refinamiento de UI (#30), marcado como *(ui)*.

**Rama `feature/mvp-cierre` (2026-12-04, sin integrar):** el cierre del MVP, un commit por pieza, marcado como *(cierre)*.
- **Juegos deshabilitados:** Retos oculta las actividades con `enabled: false` y `POST /events` da 422 `activity_disabled` (cierra la desviación 56). Revisa Josué.
- **Alertas y Eco-Datos:** `SafetyDisclaimer` ("Esto no garantiza que el agua sea segura…", "Llamar al 911") y "Qué hacer" en cada alerta activa, con la instrucción del INAMHI y el boletín. Los enlaces se abren con `OpenExternalLinkUseCase` (`url_launcher` en `core/data/links/`).
- **Ciclo del reporte (ADR-0034):** `history[]` con fechas, y push al tema opaco de la cuenta (`acct-` + HMAC con `PUSH_TOPIC_SECRET`; `pushTopic` sale de `POST /me`). Sin tokens guardados.
- **Capa de aprobados (ADR-0035):** `publicReports/{publicId}` sin `uid` ni foto, que escribe el backend al moderar, con su regla, y el filtro «Reportes» del mapa. `ReportCategory` pasó a `core/domain/`. Revisa Cody.
- **Lecciones:** las 7 que faltaban (A1, A4, B1, C2, C3, C4 y C5). Son 14 lecciones y 42 preguntas. Revisa Josué.
- **Foto (ADR-0023):** `image_picker`, obligatoria salvo en `smell`, subida con la firma (`public_id` = `reports/{uid}/{id}`) antes de `POST /reports/new`. `PhotoStore` la borra con el reporte y con la cuenta. Solo la ve la moderación. Revisa Cody.
- **Verificado:** 504 de Flutter, 528 del backend y 41 de reglas.
- **Falta:** `PUSH_TOPIC_SECRET`, el secret y el preset de Cloudinary con `PHOTO_UPLOADS_ENABLED=true` en `dev`, el handler `onMessage`, el recorrido en un teléfono, recargar `dev` y la aprobación de los tres (ADR-0034, ADR-0035 y los contratos). Ver TODOS.

**Rama `feature/rivers-fotos-libres` (2026-12-04, sin integrar):** fotos de los ríos con licencia libre (ADR-0033), marcadas como *(fotos)*, como apoyo a la parte de Cody.
- **Fotos:** 3 del Malacatos y 3 del Jipiro de Wikimedia Commons, con CC BY y CC BY-SA, en `assets/images/img_rio_<riverId>_<n>.webp` (1,7 MB en total). Son assets de la app, no van a Firestore ni a Cloudinary.
- **Datos:** `photos[]` con autor, licencia y fuente en `firebase/seeds/app/rivers.json`, que `export_app_content.py` valida (lista blanca de licencias, ≤ 350 KB).
- **App:** `ContentPhoto` y `River.photos` en `core/domain/`, `ContentPhotoView` y `PhotoCredit` en `core/widgets/`, la galería y el visor en la ficha del río, y la primera foto en el "Río destacado" de Inicio. Propone la enmienda E-06 del estándar.
- **Falta:** el Zamora no tiene fotos, porque las libres que hay son de otras ciudades (TODOS). También faltan la revisión de Cody, la aprobación de los tres del cambio en `core/` y el recorrido en un teléfono (TRAZABILIDAD §8.14).

**Rama `feature/gamification-niveles` (2026-12-05, sin integrar):** un sistema de niveles completo (ADR-0036), marcado como *(niveles)*. Revisan Alberto (D6) y Cody (el exportador).
- **Niveles:** 10 niveles del agua, de Gota (0) a Leyenda del río (5.000), cada uno con su `description`, en `firebase/seeds/app/gamification.json`. Reemplazan a los 6 «Explorador de …». Nada se bloquea.
- **Tope:** lo nuevo suma siempre, y repetir `question_answered`, `quiz_completed` o `game_completed` de un contenido ya hecho otro día suma hasta 100 Gotas XP por día (`repeatCap`). Lo calculan `points_engine.py` (`state.repeat`) y `SimulatedProgressRepository`, con un caso compartido en `progress_cases.json`.
- **Resumen:** `progress/{uid}` suma `levels`, `repeats` y `level.description`, y las insignias aceptan la regla `{level: N}` («Ya eres río» y «Leyenda del río»). El exportador valida la escalera y el tope.
- **App:** `LevelsScreen` en `/perfil/niveles`; la tarjeta héroe de Inicio y Perfil dice cuánto falta y lleva ahí. La hoja "¡Subiste de nivel!" sale de `LevelUpListener` en el `AppShell`, con `LevelUpTracker` en `core/domain/events/`.
- **Verificado:** 519 de Flutter y 559 del backend, con capturas a 360 (TRAZABILIDAD §8.15).
- **Falta:** el recorrido en un teléfono, recargar `dev` y la aprobación de los tres del cambio de `progress/{uid}`. Ver TODOS.

**Alertas de crecida (#29, en `main` desde el 2026-12-03):** el detalle de *(alertas)*:
- **Fuentes:** el pronóstico de caudal de GEOGLOWS (ADR-0031) y las advertencias oficiales del INAMHI en CAP 1.2 (ADR-0032), que solo cuentan si su polígono cubre un sector de Loja y solo suenan desde Severe. HydroMet y CKAN se descartaron; el ECU 911 y la SGR no tienen una fuente legible por máquina.
- **Backend:** `POST /notify/flood-check` con `X-Cron-Key`, `scripts/flood_check.py` y `config/flood_watch`, con 5 tramos y umbrales de 2 y 5 años.
- **Firebase:** la colección `alerts/` y su regla.
- **Push:** FCM por el tema `flood-alerts`, sin tokens.
- **Cron:** `.github/workflows/flood-check.yml`.
- **App:** `features/notifications` con `/perfil/alertas`; cada tarjeta dice «Oficial · INAMHI» o «Pronóstico».
- **Tests:** 492 del backend (más 1 contra el emulador), 38 de reglas y 19 de Flutter de la feature; recorrido en el AVD contra el Emulator Suite con una cuenta de correo nueva y con la advertencia real del INAMHI del 1 de diciembre (TRAZABILIDAD §8.12).

**Refinamiento de UI (#30, en `main` desde el 2026-12-04):** sin cambios de comportamiento, marcado como *(ui)*. La auditoría dio 14/20, y los hallazgos A1–A12 con su plan, su registro y su avance están en `docs/ui-refinamiento/`. Suma `GdrNavList` en `core/widgets/`, agranda el enlace de regreso de `ScreenHeader` y propone las enmiendas E-04 y E-05 del estándar. Pasan los 471 tests de Flutter (TRAZABILIDAD §8.13). Faltan el recorrido en un teléfono y la revisión de Josué (`games`) y Cody (`rivers`, `water_quality`).

Todo lo de abajo está en `main`.

- **App (`guardianes_del_rio/`)**
  - **Dos modos** (ADR-0020). El **modo local** funciona sin cuenta ni backend (ADR-0015 y ADR-0016): contenido empaquetado en `assets/content/` (generado desde `firebase/seeds/` con `backend/scripts/export_app_content.py`), progreso con `SimulatedProgressRepository` y las reglas provisionales de D6 en `gamification.json`, y reportes en el teléfono. El **modo servidor** se activa con `--dart-define=API_BASE_URL` y Firebase: sesión con Firebase Auth (invitado anónimo, cuenta por correo, cerrar sesión y `/cargando` mientras se restaura; *(cuentas)* registro con correo y verificación, "Olvidé mi contraseña" y Google, que vinculan al invitado, alias de `users/{uid}`, y un invitado solo lee: no envía eventos y ve "Necesitas una cuenta" en reportes, Retos, Misiones e Insignias), sectores, juegos y lecciones desde Firestore cuando traen el `schemaVersion` del empaquetado (que queda de respaldo, ADR-0021), Gotas XP del backend (`POST /events` con una cola por usuario, `EventStatus.pending` sin conexión, y escucha de `progress/{uid}`, ADR-0022) y reportes con `POST /reports/new`, "Por enviar" sin conexión y "Mis reportes" desde `reports where uid == yo` (ADR-0025).
  - **Paquetes:** Firebase `dev` con la config en `.env` (`envied`), `firebase_auth`, Riverpod, go_router, `http`, `flutter_localizations` (`es_EC`), `mapbox_maps_flutter`, `shared_preferences`, `lucide_icons_flutter` y *(cuentas)* `google_sign_in` (con `GOOGLE_SERVER_CLIENT_ID`, opcional, en `.env`); solo `android/`, `ios/` y `web/` (desarrollo), en vertical.
  - **`core/`:** `config/`, `error/` (`Failure`, `appRetryPolicy`), `domain/` (`AppUser`, `River`, `Sector`, `Zone`, `PlayerProgress`, `ProgressEvent` con su ID, y los contratos de ríos, sesión y eventos; *(cuentas)* `Account`, `AccountRepository` y los use cases de cuenta con `CheckAccountAccessUseCase`), `data/` (contenido con `ContentSource` y `FirestoreContentSource`, mapa Mapbox, progreso simulado o por la API con `ApiClient` y `EventQueue`, sesión local o con Firebase; *(cuentas)* `account/` con `users/{uid}` y `/me`, y `GoogleSignInSource`), `theme/` (tokens del estándar), `widgets/` (sistema de diseño, formulario, insignias, recompensas, estados, *(cuentas)* `AccountGate` y `DesignSystemScreen` en `/sistema-de-diseno`) y `navigation/` (árbol del §13 completo).
  - **Features:** `auth` (Bienvenida e ingreso por correo; *(cuentas)* "Entrar / Crear cuenta" en `/bienvenida/cuenta`; *(apodo)* "Crear cuenta" pide el apodo y el invitado se llama "Anónimo"), `home`, `map`, `rivers` (fichas), `learning` (Explora, lección, trivia y resultado; las 3 lecciones y sus 8 preguntas salen de `firebase/seeds/lessons/`, ADR-0019; *(lecciones)* son 7 y 21, con El Capulí, la Puerta de la Ciudad, el Mayorista y Sauces Norte, cada una con su misión especial, y Explora las agrupa por zona, de sur a norte, con el sector en cada tarjeta), `games` (páginas del periódico con actividades, ADR-0018, y la página propia `GDR`; cada actividad emite `game_completed`, ADR-0024; *(retos)* la pestaña se llama Retos y ofrece 9 actividades: el crucigrama, dos sopas de letras y dos trivias del periódico, y en `GDR` "¿Esto se reporta?", "Mitos y datos", "¿Cuánto crees?" y el Limpiador con contrarreloj y récord en el teléfono; las mecánicas viven en `domain/entities/*_play.dart`, y cada tarjeta y pregunta cita su fuente del periódico, ADR-0028), `missions` (avance real desde `PlayerProgress`), `profile` (*(cuentas)* alias, verificación, contraseña y "Eliminar mi cuenta"; *(apodo)* aviso con "Intentar otra vez" si el perfil no se pudo crear), `gamification` (insignias y ranking de muestra; *(cuentas)* sin enlace desde Perfil, D12), `water_quality` (Eco-Datos editorial), `reports` (sin foto) y *(admin)* `admin` (panel en `/perfil/admin`, solo para el rol `admin`: reportes y cuentas con eliminar, preguntas de los quizzes con editar y juegos con habilitar; el acceso aparece en Perfil; *(moderación)* "Cambiar estado" de un reporte). *(gotas)* Inicio emite `daily_login`, y las fichas de río y sector y Eco-Datos emiten `content_viewed` para lo marcado, con `RecordDailyVisitUseCase` y `RecordContentViewUseCase` en `core/domain/usecases/`. Siguen como "Próximamente": escáner y QR completado (D1) y recorrido de misión.
  - Los tests de widgets montan la app con `test/helpers/pump_app.dart` (360 de ancho, texto al 130 %).
  - **Probado:** el modo local con Mapbox y el recorrido completo en un Pixel 8 (TRAZABILIDAD §8.2); el modo servidor contra el Emulator Suite en el emulador de Android (§8.4 a §8.7). Falta un Android de gama básica.
- **Firebase (`firebase/`):** las reglas deny-by-default, también las de `progress/{uid}`, `lessons` y `reports` (cada uno lee solo los suyos) y *(cuentas)* `users/{uid}` (solo su dueño la lee; nadie la escribe desde la app), con sus tests; los seeds del periódico (propuesta de DATA_MODEL §4, pendiente de aprobar), con las lecciones en `seeds/lessons/`, el overlay de juegos (*(retos)* con las 5 actividades retiradas marcadas `retired`), los retos propios en `seeds/app/app_games.json` y `seeds/app/progress_cases.json`, que prueba que el motor de la app y el del backend coinciden. `SCHEMA_VERSION` es 2; *(retos)* 3.
- **Backend (`backend/`):** FastAPI con `/healthz`, `POST /events`, `POST /progress/refresh`, `POST /reports/new` (idempotente: `reports/{uid}_{id}` con el `id` de la app; un reenvío devuelve 200 y no duplica) y `POST /reports/upload-signature` (apagado, ADR-0023); *(cuentas)* `POST/PATCH/DELETE /me` (alias regulado en `services/alias.py`, borrado en cascada), `POST /admin/users/{uid}/role` y 403 `account_required` y `email_not_verified`; *(admin)* `GET/DELETE /admin/reports`, `GET/DELETE /admin/users`, `GET/PATCH /admin/quizzes` y `GET/PATCH /admin/games` (ADR-0029), y 503 `auth_not_configured` si uvicorn arranca sin `FIREBASE_AUTH_EMULATOR_HOST` ni service account; *(moderación)* `PATCH /admin/reports/{id}`, que al aprobar registra `report_approved` por la vía de servidor, y `GET /reports/all` retirada; el motor de Gotas XP, con *(gotas)* `daily_login`, `content_viewed` y 422 `unknown_content` para el contenido fuera de `config/gamification.contentRewards`; `pytest` y `ruff`; un `Dockerfile` cuya imagen todavía no se construyó; los scripts de seed y de exportación.
- **Infraestructura**
  - **Firebase `dev`:** Authentication iniciado, con correo/contraseña y anónimo habilitados (comprobado el 2026-11-23). Google habilitado. Recargado el 2026-12-03 con el seed de `main` después de #25 (51 documentos, `schemaVersion` 3, sin nombres de menores, con `contentRewards`), y con las reglas de `main` desplegadas ese mismo día.
  - **Claves de `dev`:** estuvieron commiteadas y siguen en el historial (ADR-0013); rotadas y cerradas el 2026-11-23.
  - **API:** sin desplegar en Render.
  - **CI:** `.github/workflows/` solo tiene el cron de las alertas (`flood-check.yml`, #29); la batería se corre a mano (Comandos). `main` todavía no está protegida.
  - **Mapbox:** la telemetría está apagada en Android (`MainActivity.kt`); falta iOS.
- **Tests (2026-11-23, sobre `main`):** 309 de Flutter, 221 del backend (más 4 contra los emuladores) y 29 de reglas; `dart format`, `flutter analyze`, `ruff`, `export_app_content.py --check` y `seed_firestore.py --dry-run` sin observaciones. *(cuentas, 2026-11-24)* 366 de Flutter, 286 del backend (más 7 contra los emuladores) y 34 de reglas, y el recorrido en el AVD contra el Emulator Suite (TRAZABILIDAD §8.8); Google real en un Pixel 8 contra `dev` el 2026-12-03 (§8.11). *(retos, 2026-11-25)* 381 de Flutter y 303 del backend, con capturas a 360 y el texto al 130 % (TRAZABILIDAD §8.9). *(admin, 2026-11-28)* 395 de Flutter y 344 del backend (más 14 contra los emuladores); falta el recorrido en un teléfono. *(admin + retos, 2026-11-30)* 410 de Flutter y 361 del backend; los 14 contra los emuladores no se volvieron a correr. *(lecciones, 2026-12-03)* 413 de Flutter y 363 del backend, con capturas a 360 y el texto al 130 % (TRAZABILIDAD §8.10). *(moderación + gotas, 2026-12-03, sobre `main`)* 445 de Flutter y 407 del backend; falta el recorrido en un teléfono.
- **Giro de producto (2026-11-23, ADR-0026 y ADR-0027):** plataforma de reportes para jóvenes y público general. D3 descartada; D10: MVP completo al 31 de diciembre de 2026 (plan §4). El registro con correo y Google, el CRUD de la cuenta, el acceso con cuenta y los roles están en `main` (#18), recorridos en el AVD (*(admin)* ADR-0029 deja solo `user` y `admin`) y con Google real en un Pixel 8 contra `dev` (TRAZABILIDAD §8.11); faltan los correos reales y las plantillas en español. *(gotas)* Gotas XP por `daily_login` (5) y `content_viewed` (10), provisionales: el contenido que cuenta se marca con `priority: high` en los seeds; falta la revisión de Cody de `rivers` y `water_quality`. D12 (ranking, solo si hace falta): el ranking de muestra ya no se enlaza desde Perfil (#18). *(retos)* D11 tiene su propuesta en ADR-0028: la pestaña Jugar pasa a Retos, quedan 6 actividades, salen 5 y se suman 3 retos con datos del periódico.
- **Brechas** entre el estándar de diseño y la arquitectura: los canjes no están en DATA_MODEL ni en API_CONTRACTS (D6); los tótems QR tienen solo una propuesta (ADR-0009, D1). Faltan la foto en la app y la capa de aprobados en el mapa.
- **Pendientes de aprobación de los tres:**
  - los contratos de F0.4 y del MVP (API_CONTRACTS §2.1)
  - ADR-0009, ADR-0011 a ADR-0013 y ADR-0015 a ADR-0025 (ADR-0019 ya la aceptó Josué); ADR-0026 y ADR-0027 son decisiones de producto del grupo, y sus contratos se aprueban con el PR del código; *(retos)* ADR-0028 y la enmienda E-03; *(admin)* ADR-0029; *(moderación)* ADR-0030; *(niveles)* ADR-0036
  - las propuestas de cimientos y de reportes en API_CONTRACTS, DATA_MODEL y SECURITY, con las reglas de `progress/{uid}` y `reports`
  - la revisión docente de los textos de los juegos: las trivias y *(retos)* los retos de `app/app_games.json`
  - la enmienda E-01 del estándar.
- Avance por historia y desviaciones: `docs/TRAZABILIDAD.md`; pendientes: `docs/TODOS.md`.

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
