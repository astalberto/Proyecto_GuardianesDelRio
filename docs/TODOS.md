# TODOS

> Trabajo diferido con su contexto. Complementa a los documentos que ya existen, no los repite:
> [TRAZABILIDAD.md](TRAZABILIDAD.md) dice **qué requerimiento está hecho y dónde**;
> [PLAN_DE_IMPLEMENTACION.md](PLAN_DE_IMPLEMENTACION.md) dice **cuándo**;
> [Reparto.md](Reparto.md) dice **quién**. Este archivo dice **qué quedó pendiente y por qué**.
>
> Formato: un ítem por H3, ordenados P0 primero dentro de cada sección.
> **Última actualización:** 2026-12-03, rama `feature/gamification-gotas-informativas`: Gotas XP por `daily_login` y `content_viewed` (ADR-0027); lo que falta está en su ítem. **Antes:** 2026-12-03, rama `feature/learning-lecciones-sectores`: 4 lecciones de sectores con su trivia y su misión, Explora por zona y el microcopy de #20 recuperado en la rama; lo que falta está en "Lecciones de los sectores que no tienen una". **Antes:** 2026-11-28, rama `features/soycody/superusuario` (#21): perfil de administración con dos roles, `user` y `admin` ([ADR-0029](adr/0029-perfil-de-administracion-y-dos-roles.md)); sus pendientes están en "Administración". **Antes:** 2026-11-27, rama `feature/microcopy-retos-lecciones-misiones` (#20): el pase de microcopy de los módulos de Josué contra el estándar §10 y la enmienda E-02. **Antes:** 2026-11-25, rama `feature/games-retos-concientizacion` (#19): la propuesta de D11, con la pestaña Retos, 6 actividades que quedan y 3 retos nuevos ([ADR-0028](adr/0028-retos-de-concientizacion-para-jovenes-y-adultos.md)). **Antes:** 2026-11-23, rama `docs/giro-publico-y-cuentas`: giro de producto a plataforma de reportes para jóvenes y público general, con cuentas propias y Google ([ADR-0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md)) y Gotas XP por actividad informativa ([ADR-0027](adr/0027-gotas-xp-por-actividad-informativa.md)); D3 descartada y D10 decidida (MVP al 31 de diciembre de 2026). **Antes:** 2026-11-23, rama `fix/main-post-merge` (`main` coherente tras #13, #14 y #15, ADR de reportes renumerado a [ADR-0025](adr/0025-reportes-en-el-servidor-con-envio-sin-conexion.md)); 2026-11-22, `feature/reports`; 2026-11-20, `feature/learning-lecciones-seed` y `feature/games-minijuegos`; 2026-11-19, `feature/sprint-estabilizacion-cimientos`.

---

## Sprint de estabilización (19 nov – 2 dic 2026)

**Objetivo:** dejar `main` como base segura y verificada antes de seguir con funciones nuevas. Detalle y criterios de salida en [PLAN_DE_IMPLEMENTACION.md](PLAN_DE_IMPLEMENTACION.md) §5. **Debe** cierra el sprint; **Debería** entra si hay tiempo.

### Día 0: sincronizar con el nuevo `main`

`main` se reescribió con force push, así que `git pull` no sirve. Cada integrante, con su trabajo ya guardado:

```bash
git restore -- guardianes_del_rio/windows guardianes_del_rio/linux guardianes_del_rio/macos
git fetch origin --prune --force
git switch main
git reset --hard origin/main
```

Si quedan `windows/`, `linux/` o `macos/` solo con archivos generados, se borran. Después: `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs`, `flutter analyze` y `flutter test`. No se hace merge ni rebase de ramas anteriores a la reescritura: lo pendiente se pasa con `cherry-pick` a una rama nueva.

- [x] Alberto
- [ ] Cody
- [ ] Josué

### Alberto

- [x] **Debe, día 1:** rotar las claves de Firebase `dev`, restringir las nuevas y eliminar las viejas; compartirlas por un canal privado. *Cerrado por Alberto el 2026-11-23.*
- [ ] **Debe:** decidir cómo proteger `main`; hoy GitHub no lo permite en este repo privado. No hacerlo público mientras las claves viejas sigan activas
- [x] **Debe:** recorrido completo en el teléfono, anotado en `TRAZABILIDAD.md`. *Pixel 8, §8.2.*
- [x] **Debe:** tests de `home`, `auth` y `profile`
- [x] **Debe:** `refId` por actividad en `game_completed`. *Hecho y probado ([ADR-0017](adr/0017-refid-por-actividad-en-game-completed.md)); falta la aprobación de los tres.*
- [x] **Debe:** seudonimizar a los menores de `B2` y `C3` en los seeds y recargar `dev`. *Recargado por Alberto el 2026-12-03: 35 documentos con `schemaVersion` 3, `config/gamification`, las 3 lecciones y `GDR` con `GDR-limpiador` y los retos. El mismo día se desplegaron las reglas de `main` en `dev` (`progress/{uid}`, `lessons`, `reports` y `users/{uid}`). Ya no bloquea Render. Recargado otra vez el mismo día, después de #22: 51 documentos, con las 7 lecciones.*
- [x] **Debe:** iniciar Authentication en la consola de Firebase `dev` y activar los proveedores. *Hecho el 2026-11-23: Correo/contraseña, Anónimo y Google activos, y la SHA-1 del keystore de debug de Alberto registrada (Cody y Josué tienen que agregar la suya). Las "cuentas escolares de prueba" ya no aplican: con ADR-0026 cada persona crea su cuenta.*
- [x] **Debe:** decidir D3 y D10, con Cody. *2026-11-23, con el grupo: D3 descartada y D10 = MVP completo al 31 de diciembre de 2026 ([ADR-0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md), plan §3 y §4).*

### Cody

- [ ] **Debe:** `.github/workflows/ci.yml` con app, contenido y reglas; `CODEOWNERS`
- [x] **Debe:** confirmar Mapbox en un teléfono y corregir lo que falle. *Probado en un Pixel 8 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.1).*
- [x] **Debe:** apagar la telemetría de Mapbox en Android. *Comprobado en el Pixel 8: el SDK queda en `TurnstileEventsOnly`.*
- [x] **Debe:** tests de `map`, `rivers` y `RiverRepositoryImpl`
- [ ] **Debería:** FastAPI con `/healthz`, `Dockerfile` y `pytest`. *En la rama `feature/sprint-estabilizacion-cimientos`: FastAPI con `/healthz`, `pytest` y `ruff` en verde. El `Dockerfile` está escrito, pero la imagen no se construyó porque el daemon de Docker estaba apagado: se marca al construirla y probar `/healthz` en el contenedor.*
- [x] **Debería:** tests del validador del seed. *Rama `feature/sprint-estabilizacion-cimientos` (`backend/tests/test_seed_validation.py`); las pruebas del esquema llegan con el esquema.*
- [x] **Fuera del sprint:** reportes en el servidor (ADR-0025). *Rama `feature/reports`; ver Completed.*
- [ ] **Debe, al integrar `feature/reports`:** recorrido de reportes en un teléfono (enviar, sin red, volver la red, "Mis reportes") y desplegar la regla de `reports` en `dev`. *2026-11-23: el recorrido pasó en el emulador de Android contra el Emulator Suite ([TRAZABILIDAD](TRAZABILIDAD.md) §8.7); faltan un teléfono físico y desplegar la regla en `dev`.*

### Josué

- [x] **Debe:** rediseñar `Game` para varias actividades. *Hecho y probado ([ADR-0018](adr/0018-juegos-como-paginas-con-actividades.md)); falta la aprobación de los tres.*
- [x] **Debe:** exportar los juegos a `assets/content/` y sacar su contenido de `fake_game_repository.dart`
- [x] **Debería:** decidir el modelo de lecciones, con ADR. *Josué aceptó [ADR-0019](adr/0019-lecciones-como-coleccion-sembrada-desde-el-periodico.md) el 2026-11-20 y está implementada en la rama `feature/learning-lecciones-seed`: las lecciones salen de `firebase/seeds/lessons/`. Faltan la aprobación de Cody y Alberto, la revisión docente y recargar `dev`.*
- [ ] **Debería:** repetir el recorrido en un Android de gama básica y a 360 de ancho
- [x] **Debería:** volver jugables los minijuegos de la Zona de juegos. *Hecho (2026-11-20, rama `feature/games-minijuegos`, [ADR-0024](adr/0024-minijuegos-jugables-y-adaptaciones.md)): las 11 actividades se juegan y emiten `game_completed`. Faltan la revisión docente de las adaptaciones (`app/game_overlay.json`, `play`) y recargar `dev` para que `POST /events` acepte `GDR-limpiador`.*

### Los tres

- [ ] **Debe:** aprobar ADR-0011, 0012, 0013, 0015, 0016, `API_CONTRACTS.md` §2.1 y la enmienda E-01
- [ ] **Debe:** revisar y aprobar la rama `feature/sprint-estabilizacion-cimientos`: ADR-0009 y ADR-0019 a ADR-0023, las propuestas de `API_CONTRACTS.md`, `DATA_MODEL.md` y `SECURITY.md`, la regla de `progress/{uid}` en `firestore.rules`, los contratos de `core/` y los cambios en `learning` y `games_providers.dart` (Josué)
- [ ] **Debe:** revisar y aprobar la rama `feature/reports`: ADR-0025, la ruta `POST /reports/new`, el `id` generado por la app, la regla de `reports` y los cambios en `API_CONTRACTS.md`, `DATA_MODEL.md` y `SECURITY.md`. Los reportes son de Alberto (API_CONTRACTS §7): necesita su revisión

---

## Avance del MVP

Ramas `feature/mvp-ui` (primera versión, 2026-11-17) y `feature/mvp-cierre` (cierre, 2026-11-18). **Estados:** ✅ hecho · 🟡 parcial · ⏳ pendiente.

**Verificado al 2026-11-18:** `flutter analyze` sin observaciones, 163 tests en verde, contenido al día, APK `debug` y `release` arm64 compiladas y recorrido completo en un Pixel 8 con Mapbox real ([TRAZABILIDAD](TRAZABILIDAD.md) §8). **Sin probar:** Android de gama básica, TalkBack e iOS.

**Verificado al 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`:** `flutter analyze` sin observaciones, 242 tests de Flutter, 160 del backend más 3 contra el Emulator Suite, 17 de reglas, APK `debug` arm64 y el recorrido del modo servidor en el emulador de Android contra los emuladores de Firebase y la API local ([TRAZABILIDAD](TRAZABILIDAD.md) §8.4). **Sin probar:** la API desplegada, `dev` recargado, la imagen de Docker e iOS.

**Verificado al 2026-11-22, rama `feature/reports`:** `flutter analyze` sin observaciones, 247 tests de Flutter, 187 del backend más 4 contra el emulador (uno nuevo de reportes), 23 de reglas y `ruff` en verde. **Sin probar:** el recorrido de reportes en un teléfono contra la API. En esa pasada, `test_concurrent_events_of_one_user_add_up` falló una de dos veces (ítem propio, abajo).

**Verificado al 2026-11-23, sobre `main` después de integrar #13, #14 y #15 (rama `fix/main-post-merge`):** `dart format` sin cambios, `flutter analyze` sin observaciones, 309 tests de Flutter, 221 del backend más 4 contra los emuladores (`emulators:exec`), 29 de reglas, `ruff`, `export_app_content.py --check` y `seed_firestore.py --dry-run` en verde. El merge no rompió nada. `test_concurrent_events_of_one_user_add_up` pasó esta vez. **Sin probar:** la API desplegada, `dev` recargado, la imagen de Docker e iOS.

**Verificado al 2026-11-24, rama `feature/auth-cuentas` (cuentas, ADR-0026):** `dart format` sin cambios, `flutter analyze` sin observaciones, 366 tests de Flutter, 286 del backend más 7 contra los emuladores, 34 de reglas y `ruff` en verde. `test_concurrent_events_of_one_user_add_up` falló una de dos veces. Recorrido en el AVD contra el Emulator Suite (TRAZABILIDAD §8.8). **Sin probar:** Google real en un teléfono.

### Por sprint

| Sprint | Hecho | Falta |
|---|---|---|
| **1** | 🟡 F0.2 completa: tokens en `core/theme/`, Plus Jakarta Sans, íconos, componentes, formulario e insignias, y `DesignSystemScreen` en `/sistema-de-diseno` · F0.1: fuera `windows/`, `linux/`, `macos/`; orientación vertical · FastAPI con `/healthz`, `pytest` y `ruff` (rama de cimientos) | CI, `CODEOWNERS`, flavors · construir la imagen de Docker |
| **2** | 🟡 F0.5: navegación completa, sin pantallas en blanco · Bienvenida y entrada como invitado local · F0.3 en la rama de cimientos: Firebase Auth (invitado anónimo, cuenta escolar por correo y cerrar sesión), `ApiClient` y textos del sistema en español | ~~F0.3: alias, registro y Google~~ en `feature/auth-cuentas` (2026-11-24, ADR-0026; D3 descartada); falta el recorrido manual |
| **3** | 🟡 F1.1: 3 ríos y 13 sectores desde `assets/content/` · F1.4: motor de lecciones con pasos, preguntas y cierre que suma Gotas XP · F2.3: Perfil · sectores y juegos desde Firestore con respaldo empaquetado (rama de cimientos, ADR-0021) · lecciones sembradas desde el periódico, en `assets/content/` y en Firestore (rama de lecciones, ADR-0019) | Revisión docente de las lecciones · recargar `dev` |
| **4** | 🟡 F1.2 y F1.3: mapa con trazado real, hitos, filtros, controles y panel; fichas de río y de sector · F2.1 y F2.2: trivia y lección emiten eventos reales · `POST /events` real con el motor en el backend y la cola sin conexión (rama de cimientos, ADR-0022) | Confirmar Mapbox en un Android de gama básica · desplegar la API y probar contra `dev` |
| **5** | 🟡 F2.4: trivia jugable con retroalimentación y resultado · Eco-Datos editorial (sin proveedor, D5) | Proveedor de calidad del agua · mediciones reales |
| **6** | 🟡 Retos (antes Zona de juegos): 9 actividades jugables, las 2 trivias, 3 juegos del periódico y 4 retos propios con datos del periódico (ADR-0024 y ADR-0028, rama `feature/games-retos-concientizacion`) · insignias (álbum y pantalla) · ranking de muestra · misiones con avance real · reportes en el teléfono (modo local) y en el backend con `POST /reports/new`, "Por enviar" sin conexión y seguimiento desde Firestore (modo servidor, ADR-0025) · firma de fotos en el backend, apagada (ADR-0023) | Aprobación de ADR-0028 y revisión docente de los retos · ranking real · moderación, foto en la app y capa de aprobados · valores de D6 |
| **7–9** | ⏳ | Según el plan |

### Definición de hecho del MVP

- [x] Inicio, Mapa y Perfil con interfaz completa
- [x] Jugar con interfaz completa, en el sistema de diseño
- [x] Lenguaje visual del estándar y de las capturas de Figma (sin acceso directo al archivo de Figma)
- [x] Sistema de diseño reutilizable en Flutter, con su pantalla de muestra
- [x] Skills de diseño consultadas y adaptadas a Flutter
- [x] Navegación entre secciones
- [x] Mapa interactivo confirmado con Mapbox en un teléfono (Pixel 8, TRAZABILIDAD §8.1)
- [x] Detalle de río y de sector
- [x] Un juego jugable: la trivia. Desde el 2026-11-20 se juegan además los 8 minijuegos del periódico y el Limpiador de Ríos (ADR-0024); con ADR-0028 (2026-11-25) los Retos ofrecen 9 actividades
- [x] Pantalla de resultados: aciertos, revisión de respuestas, Gotas XP antes y ahora, insignias y misiones logradas
- [x] Progreso básico visible y en movimiento: trivia, lección y misiones lo cambian
- [x] Perfil básico, con insignias y ranking
- [x] Estados de carga, vacío y error
- [x] Funcionalidad previa conservada
- [x] Recorridos principales probados de punta a punta en el teléfono (Pixel 8, TRAZABILIDAD §8.2)

### Siguiente, en orden

Lo inmediato está en el sprint de estabilización, arriba. Cuando se apruebe la rama `feature/sprint-estabilizacion-cimientos`: recargar `dev`, desplegar la API en Render, D3 (registro y consentimiento), la moderación de reportes, D1 para el escáner y la misión de recorrido, y los minijuegos. Los reportes ya se envían al backend en la rama `feature/reports`.

### Decisiones y configuración nuevas

- **Dependencias:** `mapbox_maps_flutter`, `shared_preferences`, `lucide_icons_flutter`.
- **Decisiones:** [ADR-0015](adr/0015-mvp-local-con-contenido-empaquetado.md) y [ADR-0016](adr/0016-cierre-del-mvp-local.md). `core/` y los módulos de los tres cambiaron: cada PR necesita la revisión de los tres.
- **Features nuevas del cierre:** `gamification` (ranking), `water_quality` (Eco-Datos) y `reports`. Se retiró `MissionRepository`: las misiones salen de `PlayerProgress.missions`.
- **Para compilar:** `guardianes_del_rio/.env` (no el de la raíz), `dart run build_runner build --delete-conflicting-outputs` y `android/app/google-services.json`, que el plugin de Gradle sigue exigiendo aunque Dart lea las claves de `.env`. `MAPBOX_TOKEN` es el token público tal cual, `pk.<carga>.<firma>`: mal copiado, Mapbox responde 403 y la app cae al mapa esquemático, así que conviene que cada integrante revise el suyo.
- **Contenido:** después de tocar `firebase/seeds/`, correr `python backend/scripts/export_app_content.py`. Los textos de nivel 1 de `firebase/seeds/app/` esperan revisión docente (plan §2.2).
- **Pendiente de un asset:** `img_welcome_rio.webp` sale de una captura a 1x; conviene exportarla de Figma a 3x.
- **Rama `feature/sprint-estabilizacion-cimientos`:** la app suma `firebase_auth`, `http` y `flutter_localizations` (y `fake_cloud_firestore` en las pruebas); el backend, `fastapi`, `firebase-admin`, `pydantic-settings` y `cloudinary`. Con `--dart-define=API_BASE_URL=...` y Firebase configurado, la app entra en el modo servidor; sin eso sigue el modo local de siempre (ADR-0020).
- **Rama `feature/auth-cuentas` ([ADR-0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md)):** la app suma `google_sign_in` 7.2 y lee `GOOGLE_SERVER_CLIENT_ID` (opcional) de `.env`: después de agregarlo, `build_runner`. La pantalla de cuenta pasó de `/bienvenida/cuenta-escolar` a `/bienvenida/cuenta`. En el backend no hay dependencias nuevas; la lista de palabras bloqueadas del alias está en `backend/app/data/blocked_words.txt`. Para asignar un rol hace falta un primer `admin`: su claim se pone a mano con el Admin SDK (por ejemplo, un script con `auth.set_custom_user_claims`), y desde ahí, con `POST /admin/users/{uid}/role`.
- **Rama `feature/reports` ([ADR-0025](adr/0025-reportes-en-el-servidor-con-envio-sin-conexion.md)):** sin dependencias nuevas. `ApiClient` pasó a `apiClientProvider` en `core/core_providers.dart`, compartido por progreso y reportes. Para probarla en un teléfono por USB contra los emuladores: `adb reverse` de los puertos 8000, 8080 y 9099, `--dart-define=API_BASE_URL=http://127.0.0.1:8000` y `--dart-define=FIREBASE_EMULATOR_HOST=127.0.0.2`. Con `127.0.0.1` o `localhost`, el plugin de Firebase en Android lo cambia solo por `10.0.2.2` ("Mapping Auth Emulator host…"), que solo existe en el emulador de Android, y el inicio de sesión falla con `network-request-failed`; `127.0.0.2` también es el propio teléfono y la redirección lo atiende. El backend se arranca con `uvicorn app.main:app --reload`, no con `fastapi dev`, y necesita los sectores sembrados o responde `unknown_sector`.

---

## Qué sigue

El calendario **no vive acá**: los nueve sprints están en [PLAN_DE_IMPLEMENTACION.md](PLAN_DE_IMPLEMENTACION.md)
§4 (vista general, con objetivo e hito de cierre) y §5 (detalle por sprint: quién hace qué historia,
con qué tareas, criterio de salida y dependencias nuevas). Esta sección solo dice **dónde estamos
parados contra ese plan** y qué quedó fuera de él.

### Dónde estamos realmente (contra el criterio de salida del Sprint 1 y 2)

| Historia | Dueño | Estado | Qué falta |
|---|---|---|---|
| F0.4 contratos y fakes | Josué | ✅ hecho | — |
| F0.5 navegación | Josué | ✅ hecho | — |
| **F0.1 repositorio, CI y backend** | **Cody** | 🟡 parcial | no existe `.github/` ni `ci.yml` · no existe `CODEOWNERS` ni protección de `main` · FastAPI con `/healthz`, `pytest`, `ruff` y `Dockerfile` en la rama de cimientos, sin construir la imagen |
| **F0.2 sistema de diseño** | **Alberto** | ✅ hecho | `DesignSystemScreen` en `/sistema-de-diseno` y todas las pantallas en los componentes (2026-11-18) |
| **F0.3 sesión** | **Cody + Alberto** | 🟡 parcial | en la rama de cimientos: invitado anónimo, cuenta escolar por correo, cerrar sesión y `ApiClient` (ADR-0020) · falta alias, registro y consentimiento (D3) y Google |

El criterio de salida del Sprint 1 es "la app compila en los tres equipos **y el CI pasa**". Sin
`.github/` no hay CI, así que el Sprint 1 no está cerrado aunque la app compile.

### La anomalía que explica el desorden

El seed de contenido (`firebase/seeds/` y `seed_firestore.py`) es tarea del **Sprint 3, F1.1 de
Cody**. Entró en el PR #1, dos sprints antes de su turno. De ahí viene toda la divergencia que
documenta este archivo: el contenido real llegó mientras `DATA_MODEL.md` seguía escrito para un
sprint que no había empezado. No es culpa de nadie — es la consecuencia de adelantar trabajo — pero
sí es la razón por la que conviene cerrar el modelo **ahora** y no en el Sprint 3.

### Lo inmediato, por dueño

**Cody — cerrar F0.1, y meter la puerta de contenido dentro de ella.** El plan ya le pide
`.github/workflows/ci.yml`; el workflow que valida el seed es una tarea más de ese mismo archivo, no
una invención aparte. Orden sugerido: quitar las tres carpetas de escritorio (diez minutos), después
el CI con format/analyze/test **más** la validación del seed, después `CODEOWNERS` y la protección de
`main`, y al final FastAPI con `/healthz`.

**Alberto — F0.2, y decidir el `refId` a nivel actividad.** Lo segundo es lo único de este archivo
que ya está haciendo daño: cada día que pasa, más código del cliente asume que un juego es una
actividad. Es cambio de contrato, así que necesita a los tres (regla 5). La prueba de que quedó bien:
escribir el `ProgressEvent` de "un niño terminó la sopa de letras de A5" y verificar que su ID
difiere del del chiste de A5.

**Josué — rediseñar `Game` y decidir las lecciones.** Su franja del Sprint 1 y 2 está cerrada, así
que es el que tiene margen. Las dos cosas son correcciones sobre código propio y bloquean al Sprint 3:
`Game` no puede cargar un documento con 6 actividades, y `Lesson` contradice la premisa del diseño de
contenido.

### El orden entre los ítems de este archivo

Solo tres trabajos no dependen de nada: el `refId` (Alberto, con los tres), el esquema con su puerta
(Cody, dentro de F0.1) y el rediseño de `Game` más la decisión de lecciones (Josué). Todo lo demás
cuelga de alguno de esos tres:

- tras el esquema → los tests del validador
- tras el rediseño de `Game` → sacar el contenido del periódico del código Dart
- tras el `refId` → `pointsRule` fuera del documento de juego
- tras los tres, y con la puerta ya en `main` → la cirugía de documentos y el ADR-0014

La cirugía va al final a propósito: si entrara junto con la puerta, una discusión sobre el formato de
ID de eventos retendría también el esquema y el CI, que es la parte que nadie discute. Y para
entonces el `refId` y las lecciones ya tienen respuesta, así que los documentos se escriben una sola
vez en vez de dos.

Sin dependencias y en paralelo a todo: seudonimizar los nombres de menores de B2 y C3 (bloquea
producción, no desarrollo) y los tests de reglas de `zones`/`games`/`content`.

### Lo que explícitamente no se construye todavía

El enfoque C (procedencia por párrafo y renderizador golden offline), el documento índice de
sectores, y `rivers`/`species` como colecciones. Los tres tienen su ítem abajo con el argumento de
por qué esperan: no están olvidados, están decididos como "después". Para el resto del calendario,
el plan manda.

---

## Contenido y modelo de datos

### Lecciones de los sectores que no tienen una

**What:** Escribir una lección para A1, A4, B1, C2, C3, C4 y C5, cada una con su trivia y su misión, y después las tres dificultades por sector que pide el Sprint 8.

**Why:** Explora tiene 7 lecciones: 6 de sectores (A2, A3, B2, B3, C1 y C6) y la de inundaciones, de toda la ciudad. El periódico documenta 13 sectores.

**Context:**
- **Cómo:** una lección es un archivo en `firebase/seeds/lessons/` y su misión, una entrada en `firebase/seeds/app/gamification.json`.
- **Validación:** `export_app_content.py` valida el nivel 1 (2 a 4 frases de hasta 16 palabras), las fuentes y que los IDs de pregunta no se repitan entre lecciones, porque son el `refId` de `question_answered`. También valida que cada misión pida una lección que existe.
- **Cuidado al escribir:**
  - Citar solo párrafos del periódico, no infografías.
  - Evitar abreviaturas con punto ("Av."), que el validador cuenta como fin de frase.
  - Dar el aviso de seguridad "desde un lugar seguro" (E-02).
- **Revisiones pendientes:**
  - Las 4 lecciones del 2026-12-03 esperan la revisión docente.
  - La recompensa de sus misiones (100 Gotas XP, como la del Malacatos) es un valor provisional de D6, de Alberto.
- **Después:** recargar `dev`.

**Effort:** M
**Priority:** P2
**Depends on:** la revisión docente de las 4 lecciones nuevas, para escribir las siguientes con lo que corrija

### El entity `Game` no puede representar los juegos reales del periódico

**What:** Rediseñar `Game` para que un documento `games/{A5|B4|C7}` con varias actividades quepa en el modelo, o partirlo en `Game` (página de zona) + `Activity` (cada reto).

**Why:** Hoy un `Game` tiene exactamente un `GameConfig`, pero `games/A5` es **un** documento con **6** actividades (`joke`, `word_search`, `open_questions`, `maze`, `spot_the_errors`, `quiz`), `B4` tiene 2 y `C7` tiene 6. El modelo actual no puede cargar el contenido que ya está en Firestore.

**Context:** `guardianes_del_rio/lib/features/games/domain/entities/game.dart` modela `Game{id, title, description, config, zone}` con `config` como clase sellada (`TriviaConfig`, `WordSearchConfig`, `CrosswordConfig`). `FakeGameRepository` resuelve el desajuste inventando un `Game` por actividad, con ids que **no existen en el seed** (`sopa-letras-sur`, `trivia-malacatos`) en lugar de `A5` más el `id` de la actividad. Cuando el repositorio real reemplace al fake, esos ids cambian — y con ellos el `refId` de `game_completed`, que es contrato de los tres. Las actividades del seed **ya traen `id`**, así que el arreglo es de forma, no de datos. Empezar por `firebase/seeds/games.json` y contar: 3 documentos, 14 actividades, 13 tipos.

**Estado (2026-11-18):** implementado en [ADR-0018](adr/0018-juegos-como-paginas-con-actividades.md). Falta la aprobación de los tres.

**Effort:** M
**Priority:** P0
**Depends on:** None (pero fijar esto antes de escribir el repositorio real de Firestore)

### `rivers` y `species` como colecciones de primer nivel

**What:** Decidir si vuelven al modelo o se quedan fuera de la v1.

**Why:** `DATA_MODEL.md` §1 las define, pero el seed no las escribe: los sectores traen `rivers[]` como arreglo de slugs y `species[]` embebidas sin id. `API_CONTRACTS.md:40-41` declara `getSectors(String riverId)` y `getSpecies(List<String> ids)`, dos firmas que hoy no se pueden implementar.

**Context:** Dueño: Cody (`features/rivers`). Si quiere fichas de río navegables, `rivers` vuelve como colección de 3 documentos editoriales — **no** como padre de `sectors`, porque un sector toca varios ríos. Las especies se pueden extraer más adelante si hace falta reutilizarlas entre sectores.

**Effort:** S
**Priority:** P2
**Depends on:** La cirugía de `DATA_MODEL.md`

---

## Backend y CI

### Esquema ejecutable del contenido y primera puerta de CI

**What:** `firebase/seeds/schema/content-model.schema.json` + `jsonschema` enganchado en `validate()` + `.github/workflows/content.yml`.

**Why:** Los documentos de arquitectura y los datos cargados divergieron una vez sin que nadie lo notara. Un documento reescrito es una promesa; una build roja es un hecho.

**Context:** Es el PR 1 de la revisión de ingeniería, 6 archivos y una aprobación. Decisiones ya tomadas: **un** archivo de esquema con `$defs` (no cuatro: el `$ref` entre archivos exige un `referencing.Registry` en python-jsonschema); los esquemas validan la salida de `build_documents()`, no los archivos crudos; `additionalProperties: false` para que un typo como `zoneld` rompa el build; `dataQuality` declarado opcional (desde 2026-11-19 `--include-review` ya no existe y lo que se sube tiene la forma de la app, ADR-0021: el esquema debería validar esa forma). **No** agregar `--check`: `--dry-run` ya valida sin credenciales ni red (`get_client` solo se alcanza después de su `return`); solo hay que volver `--project` opcional fuera de la ruta de escritura. El job instala `jsonschema` y nada más — la validación nunca importa `firebase_admin`, cuyos imports son perezosos. `.github/workflows/` lo lidera Cody según `PROJECT_STRUCTURE.md:146-148`.

**Al hacerlo:** sumar a `backend/tests/test_seed_validation.py` las tres pruebas que rompen el esquema; el archivo ya cubre el resto de `validate()` (2026-11-19).

**Effort:** M
**Priority:** P1
**Depends on:** None

### Desplegar la API en Render

**What:** Crear el servicio de Render con `backend/Dockerfile`, sus variables (`FIREBASE_PROJECT_ID`, la service account como secreto, Cloudinary) y el chequeo de salud en `/healthz`.

**Why:** El modo servidor de la app necesita una URL pública. Hoy la API solo corre en una computadora, contra el Emulator Suite.

**Context:** TESTING_DEPLOYMENT §4. El arranque en frío (30–60 s) ya lo cubre la cola de eventos: lo que no llega queda pendiente y se reintenta. Antes hay que recargar `dev`, porque sin `config/gamification` la API responde 503. `PHOTO_UPLOADS_ENABLED` se queda en `false` (D9).

**Effort:** S
**Priority:** P1
**Depends on:** cuenta de Render y recargar `dev`

### Alertas de crecida: probar y cerrar (ADR-0031)

**What:** La rama `feature/notifications-alertas-crecida` tiene las alertas de crecida con el pronóstico de GEOGLOWS: el backend, la regla de `alerts/`, el seed `config/flood_watch`, el cron y la pantalla `/perfil/alertas`. Falta:
- probarla en un teléfono contra `dev`: recargar el seed y desplegar la regla;
- crear el secret `FIREBASE_SERVICE_ACCOUNT_DEV` (y, cuando exista Render, `CRON_KEY`) en GitHub;
- conseguir la aprobación de los tres.

**Why:** RF-10 pide alertas de lluvias intensas o crecidas, y la temporada crítica es de marzo a mayo.

**Context:** Dueño: Alberto. Pendientes:
- el push en iOS necesita APNs, que requiere cuenta de Apple;
- revisar los umbrales (2 y 5 años de periodo de retorno, provisionales) cuando llegue la temporada de marzo a mayo;
- el workflow vive en `.github/workflows/`, que lidera Cody (PROJECT_STRUCTURE), así que hay que avisarle;
- **aviso con la app abierta:** Android no muestra la notificación en primer plano. Falta escuchar `FirebaseMessaging.onMessage` y mostrar un aviso global de seguridad, o una notificación local con canal de importancia alta;
- **retención de `alerts/`:** nada borra las alertas viejas. Purgar las de `expiresAt` de más de 30 días en `flood_check.py`, o documentar la retención;
- **workflow:** fijar las actions por SHA y las dependencias con un lock, porque el job maneja la service account. GitHub apaga los `schedule` tras 60 días sin actividad en repos públicos: revisarlo antes de marzo.

- *(ADR-0032)* **Advertencias del INAMHI:** un `Cancel` del feed CAP no apaga la alerta ya creada (queda hasta su `expires`); abrir el PDF oficial (`url`) desde la tarjeta, con `url_launcher` detrás de un DataSource; evaluar verificar la firma XMLDSig de los mensajes; revisar con la temporada si `pushMinSeverity: Severe` suena demasiado o muy poco.

HydroMet (UNL) y CKAN quedaron descartados: no se usan. El ECU 911 y la Secretaría de Gestión de Riesgos no tienen una fuente legible por máquina (ADR-0032).

**Effort:** S
**Priority:** P1
**Depends on:** aprobar ADR-0031 y ADR-0032

### Moderación de reportes

**What:** `PATCH /admin/reports/{id}` para que un admin cambie el estado (`in_review`, `approved`, `resolved`, `rejected`), con `moderatedBy` y `moderatedAt`, y emitir `report_approved` al aprobar.

**Why:** Desde ADR-0025 los reportes llegan al backend, pero nadie los revisa: todos se quedan en "Recibido". La app ya escucha el estado en Firestore, así que el cambio se verá solo en "Mis reportes".

**Context:** Dueño: Alberto (plan, Sprint 6). API_CONTRACTS §4, SECURITY §9 (nada público sin moderación). El rol sale del custom claim (`CurrentUser.role`); desde ADR-0029 solo existe `admin`, y el guardián `admin_user` de `routers/admin.py` ya sirve. El panel de reportes (`/perfil/admin/reportes`) es donde iría el cambio de estado. El evento `report_approved` usa el ID determinista de §3.2 con el `refId` del reporte. Avisar del cambio por FCM es del Sprint 7.

**Estado (2026-12-03):** hecho en la rama `feature/admin-moderacion-reportes` ([ADR-0030](adr/0030-moderacion-de-reportes-y-retiro-de-reports-all.md)): `PATCH /admin/reports/{id}`, `report_approved` por la vía de servidor (idempotente, sin evento para invitados y sin avanzar la racha) y "Cambiar estado" en el panel. Falta la aprobación de los tres, el valor en Gotas XP (D6) y probarlo en un teléfono.

**Effort:** M
**Priority:** P1
**Depends on:** roles por custom claims en `dev`

### Foto en los reportes

**What:** Encender `PHOTO_UPLOADS_ENABLED`, subir la foto desde la app con la firma de `POST /reports/upload-signature` y mandar su `photoUrl` en `POST /reports/new`.

**Why:** RF-07 la pide y DATA_MODEL la exige salvo en `smell`. El backend ya valida la carpeta `reports/{uid}` y la exige cuando está encendida (ADR-0025).

**Context:** ADR-0023: sin invitados y apagado hasta la moderación (D3 ya no aplica, ADR-0026). El tamaño necesita un *upload preset* de Cloudinary. Ojo con el envío sin conexión: la foto se sube antes que el reporte, así que un reporte "Por enviar" tiene que guardar también la foto pendiente.

**Effort:** M
**Priority:** P2
**Depends on:** la moderación

### Capa de reportes aprobados y `GET /reports`

**What:** Un listado público de reportes `approved` para la capa del mapa, sin `uid` ni `anonymous`.

**Why:** La regla de `reports` deja leer solo los propios: abrir los aprobados a todos expondría el `uid` (regla 7). El equipo reservó `GET /reports` para este listado.

**Context:** Dos salidas: `GET /reports` en la API con un modelo público (`category`, `sectorId`, `status`, fecha, foto ya moderada), o un documento agregado que regenere el backend al moderar, como el ranking. Decidirlo con la moderación.

**Effort:** M
**Priority:** P2
**Depends on:** Moderación de reportes (ya hecha, ADR-0030)

### Desplegar la regla de `reports` en `dev`

**What:** `firebase deploy --only firestore:rules` desde `main`, una vez aprobada la rama `feature/reports`.

**Why:** Sin la regla, la consulta de "Mis reportes" falla por permisos. La app lo aguanta (muestra lo del teléfono y lo registra en la consola), pero un reporte ya enviado no aparece en el seguimiento.

**Context:** CLAUDE.md, comandos de Firebase. Conviene hacerlo junto con la recarga de `dev`.

**Estado (2026-12-03):** desplegada desde `main` por Alberto, junto con la recarga de `dev` (34 tests de reglas en verde antes del deploy). Falta el recorrido de reportes en un teléfono físico (Cody).

**Effort:** S
**Priority:** P1
**Depends on:** aprobar `feature/reports`

### Limitar la frecuencia de llamadas a la API

**What:** Un límite por usuario en `POST /events`, `POST /reports/new` y `POST /reports/upload-signature`.

**Why:** SECURITY §5 lo pide. Un cliente alterado puede llamar sin parar y gastar la cuota diaria de Firestore del proyecto (cada evento lee 2 documentos y escribe 2 o 3; cada reporte nuevo lee el sector y escribe uno, y como el `id` lo elige la app, un cliente puede crear tantos como quiera).

**Context:** En Render gratis hay un solo proceso, así que un límite en memoria alcanza al principio; no hace falta infraestructura nueva.

**Effort:** S
**Priority:** P2
**Depends on:** Desplegar la API

### El test de eventos concurrentes falla a veces contra el emulador

**What:** Que `test_concurrent_events_of_one_user_add_up` (`backend/tests/test_emulator.py`) pase siempre, o explicar por qué no puede.

**Why:** El 2026-11-22 falló una de dos veces, también corrido solo y sin los cambios de reportes: `ValueError: Failed to commit transaction in 5 attempts`. Volvió a fallar una de dos veces el 2026-11-24, en la rama de cuentas. El 2026-12-03 falló **siempre** (4 de 4), también con una copia del `backend/` de `main`: ya no es solo intermitente en esta máquina. Una prueba que falla al azar deja de creerse, y esta es la que cuida que dos eventos simultáneos no se pisen.

**Context:** Varios eventos del mismo usuario en paralelo compiten por `progress/{uid}` en una transacción. El cliente de Python reintenta 5 veces por defecto; con muchos hilos contra el emulador, puede no alcanzar. Opciones: subir `max_attempts` en `FirestoreProgressStore.submit`, o bajar la concurrencia de la prueba a lo que la app hace de verdad (la cola envía de a uno).

**Effort:** S
**Priority:** P2
**Depends on:** None

### Automatizar el recorrido de punta a punta contra los emuladores

**What:** Un `integration_test` de Flutter que recorra invitado → contenido de Firestore → trivia procesada y repetida, contra los emuladores de Auth y Firestore y un `uvicorn` local, lanzado por un script.

**Why:** Hoy ese recorrido es manual (adb en el emulador de Android, TRAZABILIDAD §8.4). Un cambio en la sesión, la API, la cola o el listener de progreso solo se detecta si alguien repite la prueba a mano.

**Context:** Necesita un emulador de Android en el CI de Cody, que en GitHub es lento. Empezar por un script local que levante los emuladores, siembre con `seed_firestore.py --emulator`, inicie `uvicorn` y corra `flutter test integration_test`. Decisión D15 de la revisión de ingeniería del 2026-11-19.

**Effort:** M
**Priority:** P2
**Depends on:** que la rama de cimientos esté en `main` y el CI de Cody

---

## Administración (ADR-0029)

### Que Retos respete los juegos deshabilitados

**What:** Que la feature `games` no muestre (o muestre como "No disponible") una actividad con `enabled: false`, y que `POST /events` no dé Gotas XP por ella.

**Why:** El admin ya puede deshabilitar un juego desde `/perfil/admin/juegos`, pero hoy no pasa nada: Jugar lo sigue ofreciendo y el backend sigue sumando por él (TRAZABILIDAD, desviación 50).

**Context:** Dueño: Josué. El campo vive en `games/{gameId}.activities[].enabled` y vale `true` si falta (DATA_MODEL). En la app, el mapeo de `FirestoreContentSource` y `GameActivity`; en el backend, `FirestoreProgressStore.activity_exists`, que guarda en caché las actividades por juego (5 min). El contenido empaquetado no trae el campo, así que en el modo local todo sigue habilitado.

**Effort:** S
**Priority:** P1
**Depends on:** None

### Cerrar o retirar `GET /reports/all`

**What:** Dejar `GET /reports/all` solo para el rol `admin`, o quitarla ahora que existe `GET /admin/reports`.

**Why:** Hoy cualquier sesión, también un invitado, lee todos los reportes, incluidos los sin moderar con su descripción en texto libre. Choca con "nada público sin moderación" (regla 7; TRAZABILIDAD, desviación 49). No expone el `uid`.

**Context:** La pidió el equipo antes del panel. Si la capa del mapa la necesita, que liste solo `approved` y `resolved` (lo que hacía su primera versión) en vez de abrir todo.

**Estado (2026-12-03):** retirada en la rama `feature/admin-moderacion-reportes` ([ADR-0030](adr/0030-moderacion-de-reportes-y-retiro-de-reports-all.md)): ninguna pantalla la usaba y `GET /admin/reports` cubre al admin. Pendiente de la aprobación del equipo.

**Effort:** S
**Priority:** P1
**Depends on:** decisión del equipo

### Que el seed no deshaga lo que cambió el admin

**What:** Que `seed_firestore.py` conserve `activities[].enabled` y las preguntas editadas, o avise antes de pisarlas.

**Why:** El seed escribe `lessons/` y `games/` con `set()`: recargarlo vuelve a habilitar todos los juegos y devuelve las preguntas a su texto original sin decir nada.

**Context:** Opciones: leer `enabled` antes de escribir y conservarlo; o que las ediciones del admin vayan a `firebase/seeds/` por PR, para que el seed siga siendo la fuente de verdad del contenido revisado por un docente (plan §2.2). La segunda es más coherente con la revisión docente.

**Effort:** S
**Priority:** P2
**Depends on:** None

### Recorrido del panel de administración en un teléfono

**What:** Probar `/perfil/admin` en un Android por USB contra los emuladores y la API: entrar con un admin, eliminar un reporte y una cuenta, editar una pregunta y deshabilitar un juego; y comprobar que una cuenta normal no ve el acceso.

**Why:** Hoy está probado con tests de widgets (360 de ancho, texto al 130 %) y contra los emuladores desde Python, pero no en un teléfono.

**Context:** El primer admin se crea a mano (README de `features/admin`). En un teléfono por USB, `FIREBASE_EMULATOR_HOST=127.0.0.2` (ver la nota de `feature/reports` en "Decisiones y configuración nuevas"). Anotar el resultado en TRAZABILIDAD §8.

**Effort:** S
**Priority:** P1
**Depends on:** None

---

## Gamificación y contratos de eventos

### `refId` a nivel actividad en el esquema de eventos

**What:** Cambiar el ID determinista de `game_completed` para que distinga actividades dentro de una misma página de zona.

**Why:** `API_CONTRACTS.md:118` define `{uid}_{gameId}_game_completed_{yyyymmdd}`. Con tres documentos de juego y 14 actividades, un niño que termina la sopa de letras de A5 y después el laberinto de A5 genera **el mismo ID**: el segundo se descarta por idempotencia y no puntúa. La unidad real de juego es la actividad, no la página.

**Why ahora:** El cliente ya tiene entities de juegos y un repositorio fake con ids inventados. Cada día que pasa, más código asume la granularidad equivocada.

**Context:** Dueño del esquema de eventos: Alberto; los emisores viven en el módulo de Josué, así que la regla 5 del `CLAUDE.md` exige PR aprobado por los tres. Las actividades del seed ya traen `id`, así que no hay que inventar nada: alcanza con `{uid}_{gameId}-{activityId}_..._{yyyymmdd}`. Pendiente dentro de esto: decidir si es un tipo nuevo (`activity_completed`) o `game_completed` cambia de granularidad. Inclinación registrada: cambiar la granularidad y documentarlo, para no multiplicar tipos de evento antes de tener uno funcionando.

**Estado (2026-11-18):** implementado así en [ADR-0017](adr/0017-refid-por-actividad-en-game-completed.md). Los `id` de actividad del seed ya traen el prefijo del juego (`A5-wordsearch`), de modo que ese `id` es el `refId`. Falta la aprobación de los tres.

**Effort:** S (el cambio) / M (ponerse de acuerdo)
**Priority:** P0
**Depends on:** None

### `pointsRule` alimenta el motor de puntos y no existe en ningún documento

**What:** Sacar `pointsRule` del documento de juego y llevarlo a configuración del backend.

**Why:** `API_CONTRACTS.md:136` dice que el backend aplica la `pointsRule` del juego con topes. Ese campo existe en **cero** documentos del seed. El motor de puntos, tal como está documentado, no tiene entrada.

**Context:** Coherente con la decisión D6 del plan: los valores, topes y niveles de las Gotas XP son datos de configuración y nunca se hardcodean en la app. El entity `Game` del cliente ya documenta correctamente que `pointsRule` no llega al cliente, así que el cambio es solo en el documento y en el backend.

**Effort:** S
**Priority:** P1
**Depends on:** El `refId` a nivel actividad

### Validar el `refId` de lecciones y trivias en `POST /events`

**What:** Que el backend compruebe que la lección de `lesson_completed` y `quiz_completed` existe y, cuando las preguntas estén en Firestore, recalcule la trivia.

**Why:** Hoy el backend solo valida el `refId` de `game_completed`. Un cliente alterado puede inventar lecciones y sumar Gotas XP por cada `refId` nuevo (ADR-0022, brecha documentada).

**Context:** API_CONTRACTS §3.4 lo pide. Las reglas actuales dan puntos fijos por tipo, así que el puntaje de la trivia todavía no importa. Desde el 2026-11-20 las lecciones están en `lessons/{id}` y sus preguntas, con `correctIndex`, en `lessons/{id}/questions` (ADR-0019): el backend ya las puede leer.

**Effort:** S
**Priority:** P1
**Depends on:** Nada: las lecciones ya están en el seed. Antes hay que recargar `dev`.

### Topes anti-farming con 14 actividades

**What:** Definir cuántas Gotas XP rinde una zona por día una vez que cada actividad puntúa por separado.

**Why:** Si cada actividad puntúa una vez al día, la Zona Sur rinde 6 eventos diarios y la Norte otros 6. Sin topes, el ranking se vuelve una medida de constancia mecánica.

**Context:** Es la decisión D6 del plan (Sprint 6). El **namespace** de `refId` ya está fijado (ADR-0017).

**Estado (2026-11-20):** ahora urge más. Con ADR-0024 se juegan las 11 actividades de la Zona de juegos, y cada una da 30 Gotas XP provisionales una vez al día: hasta 270 diarias solo con los 9 minijuegos, más las trivias. Un tope por día para `game_completed` en `config/gamification` resolvería lo inmediato.

**Estado (2026-11-25):** con ADR-0028 quedan 9 actividades: 7 juegos con `game_completed` (hasta 210 Gotas XP diarias provisionales) y las 2 trivias. Sigue haciendo falta el tope; D6 ya lo pide (ADR-0027, Alberto).

**Effort:** M
**Priority:** P3
**Depends on:** El `refId` a nivel actividad

---

## Documentos de arquitectura

### Cirugía de los documentos de contenido y ADR-0014

**What:** Reescribir la sección de contenido de `DATA_MODEL.md`, corregir `SECURITY.md` y `API_CONTRACTS.md`, y escribir el ADR que registra la decisión.

**Why:** Hoy tres documentos describen tres realidades distintas y ninguna es la que está en Firestore. El choque más duro: `games/{gameId}` documentado con `name`/`type`/`configJson`/`pointsRule`/`published` contra documentos reales con `id`/`zoneId`/`title`/`activities[]`. Y `SECURITY.md:33-34` documenta reglas que **denegarían** las lecturas reales de la app, porque exigen un campo `published` que no existe y anidan `sectors` bajo `rivers`.

**Context:** Es el PR 2 de la revisión, 5 archivos y las tres aprobaciones. Va **después** de que la puerta de CI esté en `main`, para que una discusión sobre el formato de ID de eventos no retenga también el esquema. El ADR es el **0014**, no el 0009: `PLAN_DE_IMPLEMENTACION.md` §3 reserva el 0009 para D1 (contrato de tótems QR) y el 0010 para D3 (consentimiento de menores), que es la razón por la que faltan en `docs/adr/`. `firebase/firestore.rules` **ya es correcto** — el que miente es `SECURITY.md`, y la regla 6 del `CLAUDE.md` dice que manda el archivo.

**Effort:** M
**Priority:** P1
**Depends on:** El esquema ejecutable y la puerta de CI, en `main`

### Que los documentos citen el esquema en vez de repetir la lista de tipos

**What:** `seeds/README.md` y `DATA_MODEL.md` referencian `content-model.schema.json` como lista normativa de los 13 tipos de actividad.

**Why:** Esa lista vive en cuatro lugares sincronizados a mano: la prosa de `firebase/seeds/README.md:47`, la tabla de `DATA_MODEL.md:216`, el `oneOf` del esquema y la clase sellada de Dart. Quien vea una lista edita una lista.

**Context:** La documentación existente queda como la estructura y el esquema como su verificación, no como su competencia. La clase sellada de Dart debería generarse desde el esquema o llevar un test que afirme que sus subtipos coinciden con el enum — así un tipo nuevo es un error de compilación y no una tarjeta en blanco.

**Effort:** S
**Priority:** P2
**Depends on:** El esquema ejecutable

---

## Infraestructura y herramientas

### Las claves de Firebase `dev` siguen en el historial de git

**What:** Rotar las claves, restringir las nuevas y eliminar las viejas. No se hará otra reescritura del historial.

**Why:** El force push del 2026-11-18 buscaba borrarlas, pero siguen en `firebase_options_dev.dart` y `google-services.json` del commit `a11550e`, presente en `main` y en las ramas de trabajo. Son las mismas que usa hoy el `.env`, y los commits anteriores también siguen accesibles por SHA.

**Context:** Rotarlas deja sin valor lo que quedó en el historial. Después, cada integrante actualiza `.env` y `google-services.json` y vuelve a correr `build_runner` (ADR-0013). La nota de seguridad va en `SECURITY.md`.

**Effort:** S
**Priority:** P0
**Depends on:** None

---

## Producto

### Quitar "con una persona adulta" de los textos de Cody y de `core/` (E-02)

**What:** Cambiar el aviso de seguridad por "desde un lugar seguro", sin acercarse al agua, en los textos que todavía piden ir con una persona adulta.

**Why:** La enmienda E-02, aceptada por el grupo con ADR-0026, lo quita del §10 porque el público ya no es infantil. Los módulos de Josué se corrigieron en #20, que se integró en la rama de retos después de que esta llegara a `main`; la rama `feature/learning-lecciones-sectores` lo recupera.

**Context:** Quedan:
- `features/rivers/presentation/screens/river_detail_screen.dart` y `sector_detail_screen.dart` ("aléjate y avisa a una persona adulta"), de Cody;
- `features/water_quality/presentation/screens/eco_data_screen.dart`, de Cody;
- los `careTip` de `firebase/seeds/app/sector_overlay.json` que la mencionan, de Cody; después, `export_app_content.py`;
- el ejemplo de aviso de `core/widgets/design_system_screen.dart`, compartido.

Cada cambio necesita la revisión de su dueño, y los de contenido, también la revisión docente. La línea F3.4 del plan (jornadas de limpieza) ya pide el aviso nuevo.

**Effort:** S
**Priority:** P2
**Depends on:** nada

### Alinear el público objetivo en la documentación

**Cerrado:** 2026-11-23, rama `docs/giro-publico-y-cuentas` ([ADR-0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md), D14). El grupo decidió jóvenes y público general, sin enfoque infantil: se reescribieron la línea "Público" y la regla 7 de CLAUDE.md, el §2 del plan (checklist de accesibilidad), SECURITY, RF-01 y la enmienda E-02 del estándar.

### Alinear las pantallas con las capturas aprobadas de Figma

**What:** Revisar con el equipo las diferencias entre la app y las capturas de Figma, y decidir cuáles se llevan a la app.

**Why:** La navegación y el flujo coinciden, pero faltan piezas de Inicio, Zona de juegos, Perfil y Reportes. La lista está en [TRAZABILIDAD](TRAZABILIDAD.md) §8.3.

**Context:** La captura de Zona de juegos usa "pts" y la pestaña Misiones, que contradicen D9 y D2, así que hay que corregirla en Figma. Lo demás depende de D1, D5, D6, la firma de fotos y la moderación.

**Effort:** M
**Priority:** P2
**Depends on:** D1, D5 y D6

### Lugares de interés cerca de los ríos en el mapa

**What:** Mostrar en el mapa parques y otros lugares interesantes cercanos a los ríos, con una ficha breve al tocarlos.

**Why:** El equipo lo pidió para el mapa, pero RF-04 solo incluye el recorrido, los sectores, las capas y la geolocalización. Da más razones para explorar el territorio.

**Context:** No entra en el sprint de estabilización, que no agrega funciones. Los 13 sectores traen 70 `landmarks`, pero son solo nombres sin coordenadas, B1 y B2 no tienen ninguno, y la lista mezcla parques con lugares que no convienen a una app para niños (morgue, cementerio, cantera). Hace falta una lista curada en `firebase/seeds/app/` con nombre, tipo, coordenadas y una frase de nivel 1, revisada por un docente (plan §2.2), más una capa o filtro en el mapa y su panel. No conviene encender los `poi*` del estilo base, que `mapbox_river_map.dart` oculta a propósito: no se controla qué muestran. Nada debe sugerir ir al río solo, de noche o durante una crecida. Al aprobarlo, ampliar RF-04.

**Effort:** M
**Priority:** P2
**Depends on:** Que el equipo elija los lugares y un docente los revise

### Enfoque C: procedencia por párrafo y renderizador golden offline

**What:** Bajar `sourcePage` del sector a cada entrada de `sections[]`, y un renderizador web-only que lea `firebase/seeds/` del disco y pinte los 13 sectores y las 14 actividades sin Firestore ni cuota.

**Why:** Es lo único que esta app tiene y ninguna otra app educativa puede tener: 56 páginas de reportaje urbano local verificado, citable párrafo por párrafo. Convierte la restricción en identidad, y convierte el debate de las lecciones en una función — una lección pasa a ser un recorrido guiado por páginas citadas.

**Context:** Aplazado en la sesión de office hours del 2026-11-17 porque es una decisión de producto y merece su propia sesión, no entrar de pasajero en la estandarización. El costo real es volver a pasar las 56 páginas para asignar la página por sección. El renderizador, en cambio, es barato y paga solo: vuelve testeable offline el contenido, el esquema y los 13 widgets de Josué.

**Effort:** L
**Priority:** P3
**Depends on:** El esquema ejecutable

### Documento índice de sectores, si la lista llega a sentirse lenta

**What:** Un documento con nombre, titular y zona de los 13 sectores, aparte de los documentos completos.

**Why:** Medido: los 13 sectores pesan 121.2 KiB y el mayor 12.3 KB. Si la pantalla de Mapa lista los sectores para mostrar nombre y titular, trae 121 KiB para pintar 13 títulos, porque Firestore cobra bytes leídos y el documento entero viaja.

**Context:** **No hacerlo todavía.** La regla del `CLAUDE.md` sobre abstracciones sin necesidad real aplica, y 121 KiB una vez, con caché después, no es un problema en un Android de gama básica. El número queda escrito para que la decisión sea informada si alguna vez molesta; la salida entonces es este documento índice, no una proyección de campos.

**Effort:** S
**Priority:** P4
**Depends on:** Que exista la pantalla de Mapa (Sprint 4, Cody)

---

## Privacidad y cumplimiento

### Recorrido de las cuentas en un teléfono con Google

**What:** Con la SHA-1 registrada, hacer el recorrido del plan de ADR-0026 en un teléfono físico contra `dev`, con una cuenta de Google real. El del AVD contra el Emulator Suite ya se hizo el 2026-11-24 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.8), salvo Google.

**Why:** El AVD no tiene una cuenta de Google y el emulador de Auth no prueba el Google real: "Continuar con Google" solo se probó con dobles y cancelando la ventana. Tampoco se vio el correo real de verificación ni el de restablecimiento.

**Context:** Rama `feature/auth-cuentas`. Antes, en la consola de `dev`: revisar en español las plantillas de verificación y de restablecimiento (Authentication → Plantillas), confirmar el proveedor Google y la SHA-1 de cada keystore de debug, y poner `GOOGLE_SERVER_CLIENT_ID` en `.env` (después, `build_runner`). En iOS, `google_sign_in` además necesita el `REVERSED_CLIENT_ID` como esquema de URL en `Info.plist` (y `GoogleService-Info.plist`); sin eso, "Continuar con Google" falla, y no hay Mac para probarlo. Anotar el resultado en [TRAZABILIDAD](TRAZABILIDAD.md) §8, como en §8.7.

**Estado (2026-12-03):** Google real hecho en un Pixel 8 contra `dev`, con la API local por `adb reverse`: cuenta, `users/{uid}` sin correo, alias, Gotas XP del backend y reporte ([TRAZABILIDAD](TRAZABILIDAD.md) §8.11). **Falta:** crear una cuenta con correo y ver que llegan los correos de verificación y de restablecimiento, revisar las plantillas en español y registrar la SHA-1 de Cody y Josué. Puede hacerlo otro integrante.

**Effort:** S (lo que falta)
**Priority:** P1
**Depends on:** nada

### Avisar cuando no se pudo crear el perfil de la cuenta

**What:** Que la app diga algo si `POST /me` falla, en vez de mostrar el alias de relleno ("Inti") como si nada.

**Why:** En el recorrido del 2026-12-03 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.11), una cuenta de Google nueva sin acceso a la API quedó como "Tu cuenta" con el saludo "¡Hola, Inti!", sin `users/{uid}` y sin ningún aviso. Con la API en Render, el arranque en frío (30–60 s) puede producir lo mismo.

**Context:** `AccountRepositoryImpl._ensure` (`core/data/account/`) reintenta cuando otra pantalla escucha, pero se traga el error. Bastaría con exponer el fallo en `myAccountProvider` y mostrar un aviso con "Reintentar" en Perfil.

**Effort:** S
**Priority:** P2
**Depends on:** nada

### Pedir el resumen de progreso al vincular un invitado

**What:** Que `POST /progress/refresh` se pida al convertir un invitado en cuenta, sin esperar a volver a entrar.

**Why:** En el recorrido del 2026-11-24 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.8), la cuenta recién vinculada no pidió el resumen: el `uid` no cambia, así que `playerProgressProvider` no vuelve a escuchar, y `ApiProgressEventRepository._open` ya había saltado el resumen por ser invitado. Las misiones del día y de la semana no cambian de vigencia hasta el próximo arranque o la próxima entrada.

**Context:** `core/core_providers.dart` (`playerProgressProvider` escucha solo el `uid`) y `core/data/progress/api_progress_event_repository.dart`. Basta con que el progreso dependa también de `isGuest`.

**Effort:** S
**Priority:** P3
**Depends on:** nada

### Borrar del teléfono lo que deja una cuenta eliminada

**What:** Al eliminar la cuenta, vaciar también su cola de eventos (`EventQueue`) y sus reportes "Por enviar" (`LocalReportRepository`) en el teléfono.

**Why:** `DELETE /me` borra todo en el servidor, pero lo que esperaba conexión queda en `SharedPreferences` con ese `uid`. Nunca se envía (la cuenta ya no existe), aunque sigue ocupando lugar en el teléfono.

**Context:** `DeleteAccountUseCase` (`core/domain/usecases/account_usecases.dart`) hoy borra en el servidor y cierra la sesión. Los eventos son de `core/` (un método nuevo en `ProgressEventRepository`); los reportes, de `features/reports` (Cody), así que hace falta un contrato en `core/` o que la feature escuche la eliminación.

**Effort:** S
**Priority:** P2
**Depends on:** nada

### Invitados anónimos huérfanos en Firebase Auth

**What:** Decidir qué hacer con los usuarios anónimos que quedan en Auth cuando un invitado entra con una cuenta de correo existente, o con una de Google que ya existía.

**Why:** Vincular solo sirve al crear la cuenta; al entrar en una existente, el anónimo queda sin uso. No tiene datos (ADR-0026: un invitado no guarda nada), pero se acumulan.

**Context:** `FirebaseSessionRepository._linkOrSignIn` y `signInWithEmail`. Opciones: borrar el anónimo antes de entrar (si la entrada falla, la persona queda sin sesión) o activar la limpieza automática de usuarios anónimos de Identity Platform, si el plan Spark la permite.

**Effort:** S
**Priority:** P3
**Depends on:** nada

### Gotas XP por actividad informativa (ADR-0027)

**What:** Eventos `daily_login` (racha) y `content_viewed` (primera consulta de contenido marcado con `priority: high`: historias de ríos, informes ambientales, lecturas de sensores), en los dos motores y en `progress_cases.json`, con su test de idempotencia.

**Why:** D6 decidida por el grupo: con la app centrada en lo informativo, leer tiene que dar Gotas XP.

**Context:** El motor ya lleva la racha (`streak` en `backend/app/services/points_engine.py`). Cambia el esquema de eventos: PR de los tres. Cody marca el contenido de alta prioridad en los seeds.

**Estado (2026-12-03, rama `feature/gamification-gotas-informativas`):** hecho en los dos motores, con 5 y 10 Gotas XP provisionales. Están marcados los 3 ríos, los 13 sectores y el Eco-Datos de los 3 ríos (19 contenidos en `contentRewards`). Falta lo siguiente:
- que Cody revise las marcas y la emisión en `rivers` y `water_quality`, que son módulos suyos;
- `sensor_reading`, que espera a D5;
- recargar `dev` con el seed nuevo (`config/gamification` con `contentRewards`). Mientras no se recargue, la API responde 422 `unknown_content` y la app descarta el evento;
- el tope diario de D6.

**Effort:** M
**Priority:** P1
**Depends on:** las cuentas (un invitado no emite eventos)

### La transcripción del periódico todavía nombra a una persona menor

**What:** Decidir si se redacta ese nombre en `docs/PERIÓDICO GENERAL TALLER URBANO ARQUITECTÓNICO (2).md` (línea 1082).

**Why:** Los seeds y la app ya no lo traen, pero el repositorio sigue guardándolo en esa transcripción y en el historial de git, que no se reescribe (regla 7).

**Context:** El archivo es la copia fiel del periódico, por eso no se cambió sin decidirlo. Conviene resolverlo antes de abrir el repositorio o compartirlo fuera del equipo.

**Effort:** S
**Priority:** P1
**Depends on:** None

---

## Completed

_Al cerrar un ítem, se mueve a esta sección conservando su contenido y agregando la fecha y el commit o PR que lo cerró._

### Perfil de administración

**What:** Que un admin pueda, desde la app: ver y eliminar reportes; ver y eliminar cuentas; ver las preguntas de los quizzes, editarlas y habilitar o deshabilitar juegos. Con solo dos roles.

**Why:** Hacía falta revisar y limpiar lo que entra y ajustar los juegos sin tocar Firestore a mano.

**Effort:** L
**Priority:** P1
**Depends on:** None

**Cerrado:** 2026-11-28, rama `features/soycody/superusuario` ([ADR-0029](adr/0029-perfil-de-administracion-y-dos-roles.md)), sin integrar.
- **Roles:** `user` y `admin`; se quitó `moderator`.
- **Backend:** 8 rutas bajo `/admin` (reportes, cuentas, quizzes y juegos), todas con 403 `forbidden` sin el claim `admin`. También `GET /reports/all` y el 503 `auth_not_configured` cuando uvicorn arranca sin credenciales.
- **App:** feature `admin` con el panel en `/perfil/admin`, `AdminGate` y el acceso en Perfil solo para un admin. `ApiClient` suma `get`.
- **Pruebas:** 395 de Flutter y 344 del backend, más 14 contra los emuladores (transacciones, borrado y un token real de admin).
- **Falta:** lo de la sección "Administración".

### D11: rediseño de los minijuegos (Josué)

**What:** Propuesta y ADR para reorientar los minijuegos a la concientización ambiental de jóvenes y adultos: qué actividades quedan, cuáles se rehacen o salen, una o dos mecánicas nuevas y si la pestaña Jugar sigue en la barra.

**Why:** Dirección del grupo del 2026-11-23 (ADR-0026). Las 11 actividades actuales se escribieron para niños.

**Context:** Las mecánicas viven en `features/games/domain/entities/*_play.dart`; las adaptaciones, en `firebase/seeds/app/game_overlay.json` y `app_games.json`. Hasta el ADR, los juegos quedan como están, detrás de la cuenta.

**Effort:** M
**Priority:** P1
**Depends on:** acuerdo del grupo

**Cerrado:** 2026-11-25, rama `feature/games-retos-concientizacion` ([ADR-0028](adr/0028-retos-de-concientizacion-para-jovenes-y-adultos.md), propuesta). Josué decidió con la dirección del grupo:
- **Pestaña:** Jugar pasa a llamarse Retos (enmienda E-03).
- **Quedan 6:** el crucigrama, las dos sopas de letras, las dos trivias con preguntas reescritas y el Limpiador, ahora con contrarreloj, récord en el teléfono y un modo sin tiempo.
- **Salen 5:** el laberinto, une con líneas, el reto visual, el detective y encuentra los errores, marcados con `retired` en el overlay. Se borró su código.
- **Nuevos:** "¿Esto se reporta?" (lleva a hacer un reporte), "Mitos y datos" y "¿Cuánto crees?". Cada tarjeta y pregunta cita su fuente en el periódico, y el exportador lo valida.
- **Falta:** la aprobación del grupo en el PR, la revisión docente de los textos y recargar `dev` (`SCHEMA_VERSION` 3).

### Cuentas: registro con correo y Google, CRUD y acceso con cuenta (ADR-0026)

**What:** Registro con correo y contraseña (verificación y "Olvidé mi contraseña") y con Google; `POST/PATCH/DELETE /me` con alias regulado; "Eliminar mi cuenta" que borra todo; roles `user`/`moderator`/`admin` con `POST /admin/users/{uid}/role`; invitado solo para lo informativo (403 `account_required` en `POST /events` y `POST /reports/new`), y reportar con el correo verificado. Ocultar el ranking de muestra (D12).

**Why:** Reemplaza a D3, descartada. Sin esto nadie puede crear su cuenta: hoy solo existen las creadas a mano en la consola.

**Context:** Plan aprobado el 2026-11-23 (PR 2, rama `feature/auth-cuentas`). `SessionRepository` ya tiene `signInAsGuest`, `signInWithEmail` y `signOut`. Google ya está activo en `dev` con la SHA-1 de Alberto, y `GOOGLE_SERVER_CLIENT_ID` va en `.env` (`client_type: 3` de `google-services.json`). Registrarse desde un invitado vincula la credencial (`linkWithCredential`).

**Effort:** L
**Priority:** P0
**Depends on:** este PR de documentos

**Cerrado:** 2026-11-24, rama `feature/auth-cuentas`, sin integrar.
- **App:** `SessionRepository` con `registerWithEmail`, `signInWithGoogle` (`GoogleSignInSource` con `google_sign_in` 7.2), `sendPasswordReset`, `sendEmailVerification`, `refreshUser` y `watchUser`; desde un invitado se vincula. `AccountRepository` en `core/` (`users/{uid}` y `/me`). Bienvenida con cuatro caminos, "Entrar / Crear cuenta" en `/bienvenida/cuenta`, Perfil con alias, verificación, contraseña y "Eliminar mi cuenta" con dos confirmaciones, `AccountGate` en reportes (con el correo verificado), Jugar, Misiones e Insignias. Un invitado no envía eventos (`EventStatus.notCounted`). El ranking sale de Perfil.
- **Backend:** `POST/PATCH/DELETE /me`, `POST /admin/users/{uid}/role`, alias regulado (`services/alias.py` y `app/data/blocked_words.txt`), rol por defecto `user`, y 403 `account_required` y `email_not_verified` donde corresponde.
- **Reglas:** `users/{uid}`: solo su dueño lo lee y nadie lo escribe (5 pruebas).
- **Pruebas:** 366 de Flutter, 286 del backend más 7 contra los emuladores y 34 de reglas.
- **Desviaciones:** TRAZABILIDAD §7, filas 41 a 47.
- **Recorrido en el AVD (2026-11-24):** TRAZABILIDAD §8.8; encontró que eliminar la cuenta volvía a crear el perfil, ya corregido.
- **Falta:** Google real en un teléfono (ítem "Recorrido de las cuentas en un teléfono con Google").

### Textos de reportes que no distinguen el modo servidor

**What:** En el modo servidor, la tarjeta "Versión de prueba" de la confirmación ("Por ahora tus reportes se guardan solo en tu teléfono") y el aviso de privacidad del formulario ("En esta versión de prueba el reporte se guarda en tu teléfono") son falsos: el reporte va a `POST /reports/new`. Mostrar esos textos solo en el modo local, o cambiarlos.

**Why:** Quien reporta lee que su reporte no salió del teléfono cuando sí llegó al servidor. Con ADR-0026 también cambia "Estoy en un lugar seguro y con una persona adulta" por "Estoy en un lugar seguro"; las dos cosas entran en el PR de cuentas. Visto en el emulador el 2026-11-23 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.7).

**Context:** `features/reports/presentation/` (Cody; los reportes son de Alberto según API_CONTRACTS §7). El ViewModel necesita saber el modo sin importar Firebase (regla 1): por ejemplo, un flag del repositorio de reportes.

**Priority:** P2
**Depends on:** nada

**Cerrado:** 2026-11-24, rama `feature/auth-cuentas`. La confirmación y el detalle muestran "Qué pasa con tu reporte" en el modo servidor y "Versión sin servidor" en el local, y el aviso de privacidad del formulario también cambia según el modo (`serverProgressProvider`, de `core/`). La casilla dice "Estoy en un lugar seguro" y donde decía "un docente" ahora dice "la moderación".

### `POST /reports`: enviar los reportes al backend

**What:** Crear un reporte en estado `received` en el backend y que la app lo envíe y lo siga.

**Why:** Hasta ahora los reportes se guardaban solo en el teléfono y nunca llegaban a nadie.

**Context:** API_CONTRACTS §4 y RF-07. La moderación, la foto y la capa del mapa quedan como ítems propios en "Backend y CI".

**Effort:** L
**Priority:** P2
**Depends on:** None

**Cerrado:** 2026-11-22, rama `feature/reports` ([ADR-0025](adr/0025-reportes-en-el-servidor-con-envio-sin-conexion.md)), sin integrar.
- **Backend:** `POST /reports/new` (la ruta `GET /reports` queda para el listado). Valida con `ReportIn` (un `uid` o `status` del cliente es un 422), comprueba el sector en `sectors/` y la foto, y crea `reports/{uid}_{id}` una sola vez: un reenvío recibe 200 con el mismo reporte. `ReportStatus` incluye `rejected`.
- **App:** `ApiReportRepository` guarda el reporte como "Por enviar" antes de enviarlo y lo reintenta con espera creciente y al abrir "Mis reportes". "Mis reportes" escucha `reports where uid == yo` en Firestore y suma los pendientes.
- **Reglas:** cada usuario lee solo sus reportes; nadie escribe desde la app (6 pruebas nuevas).
- **Pruebas:** `test_create_report_api.py`, `test_report_schemas.py`, `test_emulator_reports.py` (contra el emulador) y `api_report_repository_test.dart`.
- **Falta:** el recorrido en un teléfono y desplegar la regla en `dev` (sprint de estabilización, Cody).

### Falta `bun`: seis ayudantes de gstack no corren en esta máquina

**What:** Instalar `bun` en el entorno de desarrollo de Windows.

**Why:** Sin él fallan `gstack-review-log`, `gstack-tasks`, `gstack-plan-reality`, `gstack-redact`, `gstack-office-hours-review` y `gstack-learnings-log`. Consecuencia concreta: las revisiones de plan se completan pero **no se pueden publicar como revisiones guardadas**, así que el tablero de `/ship` nunca las reconoce y el aprendizaje entre sesiones no se acumula.

**Context:** Sí funcionan `gstack-skill-start`, `gstack-skill-end`, `gstack-config`, `gstack-slug`, `gstack-paths` y `gstack-review-read`. La revisión de ingeniería del 2026-11-17 quedó completa en su archivo pero sin registro; su comando de persistencia está al final de ese documento para correrlo cuando `bun` esté disponible.

**Effort:** S
**Priority:** P3
**Depends on:** None

**Cerrado:** 2026-11-19. `bun` 1.4.5 quedó instalado y `gstack-redact`, que lo necesita, corre en esta máquina.

### Traducir los textos del sistema para el lector de pantalla

**What:** Cargar las traducciones de Material en español (`flutter_localizations`).

**Why:** En el Pixel 8 el lector de accesibilidad recibe textos en inglés, como "500 characters remaining" en el contador del reporte y "Dismiss" en las hojas inferiores (RNF-05 y RNF-06).

**Context:** Lo descubrió el recorrido en el teléfono. Conviene probarlo junto con TalkBack, que sigue pendiente.

**Effort:** S
**Priority:** P1
**Depends on:** None

**Cerrado:** 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`. `GuardianesApp` carga `GlobalMaterialLocalizations.delegates` con el locale `es_EC`, que en Flutter usa los textos del español de Latinoamérica: el contador se anuncia "Quedan 500 caracteres" y el cierre de las hojas, "Descartar". `test/app_test.dart` lo comprueba a 360 de ancho y con el texto al 130 %. En iOS se declaró `es` en `CFBundleLocalizations`, sin probar (no hay Mac). Falta oírlo con TalkBack en un teléfono.

### Las reglas de Firestore solo tienen tests para `sectors`

**What:** Extender `firebase/tests/firestore.rules.test.mjs` a `zones`, `games` y `content`.

**Why:** La app lee cuatro colecciones y solo una tiene verificación de reglas. Una regla futura que abra escritura o cierre lectura en las otras tres pasaría sin que nada falle, y el síntoma sería una pantalla vacía.

**Context:** El runner ya existe y no consume cuota (`firebase/package.json` → `npm test`, con emulador y `@firebase/rules-unit-testing`). Son las mismas tres aserciones que ya tiene `sectors`: lectura autenticada sí, lectura anónima no, escritura de nadie — ni con `role: admin`.

**Effort:** S
**Priority:** P2
**Depends on:** None

**Cerrado:** 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`. `firebase/tests/firestore.rules.test.mjs` recorre una tabla con `zones`, `sectors`, `games` y `content` y aplica a cada una las tres aserciones de `sectors` (12 pruebas). Una mutación que deja escribir `games` hace fallar solo su prueba. De paso se corrigió `npm test`: `node --test tests/` falla en Node 22, que trata la carpeta como un archivo; ahora nombra el archivo de pruebas. `firestore.rules` no cambió.

### El validador del seed no tiene ni un test

**What:** `pytest` en `backend/requirements.txt` y `backend/tests/test_seed_validation.py`.

**Why:** `validate()` ya detecta seis clases de error (IDs duplicados, IDs inválidos, documento > 1 MiB, array dentro de array, `zoneId` inexistente, `sectorId` inexistente) y ninguna tiene cobertura. Si un refactor pierde la llamada al esquema, el build sigue verde y la puerta deja de existir sin que nadie se entere.

**Context:** `backend/requirements.txt` solo trae `firebase-admin>=6.5`; no hay pytest ni carpeta de tests, aunque el `CLAUDE.md` lo exige para backend. Cubrir: las tres formas de romper el esquema, las seis clases existentes, y que `--dry-run` sale con código 0 sin credenciales. El plan de pruebas detallado está en el artefacto de la revisión de ingeniería.

**Effort:** M
**Priority:** P1
**Depends on:** El esquema ejecutable

**Cerrado:** 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`. `backend/tests/test_seed_validation.py` cubre las siete clases de error de `validate()` (incluida la edad exacta de un menor, con 18 como límite), los chequeos de juegos y de menores de `export_app_content.py` y que `--dry-run` sale con código 0 sin credenciales. Las tres pruebas que rompen el esquema quedan para cuando exista (ítem "Esquema ejecutable del contenido y primera puerta de CI").

### Errores del seed que salen como excepción en vez de mensaje

**What:** Capturar `JSONDecodeError` en `load_json` y la falta de `id` en `build_documents`.

**Why:** Una coma de más en un sector levanta un traceback de Python; un archivo sin `id` levanta `KeyError`. Las dos cosas pasan **antes** de la ruta de errores, así que el script nunca llega a imprimir su "❌ El seed tiene errores, no se subió nada". En CI eso es un stack trace en vez de una línea que dice qué archivo arreglar.

**Context:** `backend/scripts/seed_firestore.py:36-38` (`load_json`), `:44` y `:50` (indexado de `["id"]`). Todo error de forma del seed debería salir por la lista que devuelve `validate()`.

**Effort:** S
**Priority:** P2
**Depends on:** None

**Cerrado:** 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`. `build_documents()` junta los errores de forma (archivo ausente, no UTF-8, JSON mal formado con línea y columna, lista u objeto esperado, falta de `id`) y el script los muestra en su lista con el archivo, sin traceback. También se corrigió que, con la salida redirigida en Windows (cp1252), el propio "❌" tiraba el script. `export_app_content.py` nombra el archivo cuando un JSON está mal formado. Además, los dos validadores rechazan una edad que no sea un número entero (`"12"` o `12.0` se saltaban la regla de menores).

### Las carpetas de escritorio siguen en el repo

**What:** Quitar `windows/`, `linux/` y `macos/` del proyecto Flutter.

**Why:** El producto es solo móvil, generaban ruido en `git status` y en Windows obligaban a activar el modo desarrollador para compilar con plugins.

**Cerrado:** 2026-11-17, rama `feature/mvp-ui`.

### El "Estado actual" del CLAUDE.md no coincide con el repo

**What:** Reescribir esa sección y dejarla al día.

**Why:** Afirma que `core/` tiene `Failure`, `AppConfig`, `AppUser` y `ProgressEvent` con test, y que las features son "11 carpetas solo con README". En `main` ya hay navegación completa, cuatro widgets compartidos, `retry_policy`, y tres features (games, learning, missions) con domain, data y presentation. Es el primer archivo que lee cualquier agente y cualquier dev nuevo.

**Context:** También quedó desactualizado el apartado de Mapbox: el ADR-0013 movió la configuración del cliente a `.env`, así que `--dart-define=MAPBOX_TOKEN` ya no es la forma. Verificar contra `guardianes_del_rio/lib/core/config/env.dart` y `.env.example`.

**Effort:** S
**Priority:** P2
**Depends on:** None

**Cerrado:** 2026-11-18, rama `feature/mvp-cierre`.

### El contenido del periódico está duplicado dentro del código Dart

**What:** Sacar el contenido literal de `FakeGameRepository` y dejar que los fakes lean del seed o de un fixture generado desde él.

**Why:** `fake_game_repository.dart` copia las 12 palabras y las 13 filas completas de la grilla de la sopa de letras desde `firebase/seeds/games.json`. Es una tercera copia de la misma verdad, además del seed y de Firestore. Si la grilla se corrige en el periódico, la copia en Dart no se entera y nadie lo nota.

**Context:** El fake está bien como andamiaje y lo dice en su propio comentario ("datos simulados"), pero es exactamente el patrón de divergencia que el trabajo de estandarización vino a cerrar. Opción más barata: un fixture JSON en `test/` o `assets/` generado desde `firebase/seeds/` y leído por el fake, de modo que exista un solo origen. Ver el ADR-0014 cuando se escriba.

**Effort:** S
**Priority:** P0
**Depends on:** El rediseño de `Game` de arriba

**Cerrado:** 2026-11-18, rama `feature/games-modelo-actividades`: `FakeGameRepository` salió de `lib/` y los juegos se leen de `assets/content/games.json`.

### Nombres de menores en los sectores B2 y C3

**What:** Seudonimizar a las dos personas menores de edad citadas en los testimonios antes de cualquier carga a producción.

**Why:** La regla 7 del `CLAUDE.md` y la LOPDP de Ecuador exigen minimización de datos de menores, y nada público sin moderación.

**Context:** De las dos salidas posibles (consentimiento firmado o alias con rango de edad) se eligió el alias: no necesita trámite y conserva el testimonio.

**Cerrado:** 2026-11-18, rama `feature/content-seudonimizar-menores`. Los seeds traen `author` como alias y `ageRange`, y los validadores rechazan una edad exacta menor de 18. La carga a `dev` sigue pendiente en el sprint de estabilización.
