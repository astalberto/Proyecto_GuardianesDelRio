# TRAZABILIDAD.md — Matriz de trazabilidad

> Une cada requerimiento con su historia, su diseño, su código y sus pruebas: qué está hecho, dónde y cómo se verificó. Complementa a [PLAN_DE_IMPLEMENTACION.md](PLAN_DE_IMPLEMENTACION.md) (cuándo), [Reparto.md](Reparto.md) (quién) y [requerimientos_app_guardianes_del_rio.md](requerimientos_app_guardianes_del_rio.md) (qué).
>
> **Cuándo se actualiza:** al cerrar cada trabajo (Definición de Hecho, [CONTRIBUTING.md](../CONTRIBUTING.md) §9) y al cerrar cada sprint (plan §9).
> **Última actualización:** 2026-11-17 · Sprint 1 (F0.4) y Sprint 2 (F0.5), parte de Josué (commit "Avance 1", rama `feature/navigation-contratos-sprint1`) · claves del cliente fuera del repo, en `.env` (ADR-0013).

**Estados:** ✅ hecho y probado · 🟡 parcial · ⏳ pendiente · ⛔ bloqueado (se dice por qué).
Las rutas de código son relativas a `guardianes_del_rio/`.

---

## 1. Requerimientos funcionales

| Requerimiento | Historias (dueño) | Diseño | Estado |
|---|---|---|---|
| RF-01 Onboarding y cuenta | F0.3 (Cody + Alberto) | Estándar §9 Onboarding · [SECURITY.md](architecture/SECURITY.md) · D3 | ⏳ Sprint 2; ruta provisional `/bienvenida` |
| RF-02 Pantalla de inicio | F0.5 (Josué) · F1.1 (Cody) · F3.4 (Cody + Josué) | Estándar §9 Dashboard | 🟡 Inicio provisional con accesos a Explora, Misiones y Calidad del agua; falta el dashboard |
| RF-03 Contenido educativo por río y sector | F1.1, F1.3 (Cody) · F1.4 (Josué) | [DATA_MODEL](architecture/DATA_MODEL.md) Lesson y §4 · plan §2.2 (dos niveles) | 🟡 Explora lista 3 lecciones de prueba del periódico; el motor de lecciones (F1.4) es del Sprint 3 y las fichas de sector del 4 |
| RF-04 Mapa interactivo | F1.2 (Cody) | ADR-0005 · Estándar §7.3 | ⏳ Sprint 4; rutas provisionales |
| RF-05 Calidad y estado del agua | RF-05 (Cody) | [API_CONTRACTS](architecture/API_CONTRACTS.md) §5 · D5 | ⏳ Sprint 5; ruta provisional |
| RF-06 Trivias y juegos | F2.4, F3.1 (Josué) | DATA_MODEL Game y Question · API_CONTRACTS §3 (`quiz_completed`, `game_completed`) | 🟡 Zona de juegos con 2 trivias y 3 juegos del periódico (datos simulados); trivia en el Sprint 5, minijuegos en el 6 |
| RF-07 Misiones y acción ciudadana | F3.4 (Cody + Josué) · reportes (Cody) | DATA_MODEL Mission y Report · Estándar §10 (seguridad) | 🟡 Misiones ambientales con las misiones vigentes (datos simulados); faltan el avance, las jornadas y los reportes |
| RF-08 Gamificación y perfil | F2.2, F2.3, F3.2, F3.3 (Alberto) | ADR-0006 · API_CONTRACTS §3 | 🟡 En el cliente solo existe `ProgressEvent` con su ID determinista |
| RF-09 Navegación | F0.5 (Josué) | **D2 reemplaza la barra de RF-09** · Estándar §8.2 y §13 | 🟡 Cuatro pestañas + Escanear y todas las rutas; el botón lima depende de F0.2 |
| RF-10 Notificaciones `F2` | F4.1 (Alberto) | ARCHITECTURE §1.5 | ⏳ Sprint 8 |
| RF-11 Compartir y comunidad `F2` | — | — | ⏳ Fuera de la v1 |

## 2. Requerimientos no funcionales

| Requerimiento | Cómo se atiende | Evidencia | Estado |
|---|---|---|---|
| RNF-01 Plataforma | Flutter con Android prioritario e iOS; web solo para desarrollo (plan §2.5) | ADR-0001 · `android/`, `ios/` | 🟡 Faltan quitar `windows/`, `linux/`, `macos/` y bloquear la orientación (F0.1) |
| RNF-02 Conectividad | Persistencia offline de Firestore + `EventQueue` con ID determinista | ADR-0006 · `ProgressEvent.buildId` | ⏳ `EventQueue` en el Sprint 4, offline en el 8 |
| RNF-03 Rendimiento | Reintentos acotados: un error se muestra en unos 3 s, no en 40 s | [ADR-0011](adr/0011-reintentos-acotados-en-riverpod.md) · `test/core/error/retry_policy_test.dart` | 🟡 Falta medir en gama básica (desde el Sprint 4) |
| RNF-04 Usabilidad (≤ 3 toques) | Rutas jerárquicas: Explora y Misiones a 2 toques desde Inicio, cada juego a 2 toques desde Jugar | `app_router_test.dart` y tests de pantallas | 🟡 Verificado en lo implementado |
| RNF-05 Accesibilidad | `Semantics` en títulos y tarjetas, `liveRegion` en los estados, texto al 130 %, "reducir movimiento" | `test/helpers/pump_app.dart` · `state_views_test.dart` | 🟡 Falta la prueba con TalkBack en un dispositivo |
| RNF-06 Idioma | UI en español, código en inglés (CLAUDE.md) | — | 🟡 Sin infraestructura de traducción todavía |
| RNF-07 Privacidad | Minimización de datos (SECURITY.md); el contenido de prueba no usa nombres de menores | fakes de `learning` | ⏳ F0.3 y F2.3 |
| RNF-08 Seguridad | Reglas deny-by-default con tests de reglas; claves del cliente fuera del repo, en `.env` con `envied` | `firebase/firestore.rules` · `firebase/tests/` · [ADR-0013](adr/0013-configuracion-del-cliente-en-env.md) | 🟡 Las reglas cubren `zones`, `sectors`, `games` y `content` (falta la matriz de SECURITY.md §3); las claves de `dev` siguen en el historial de git y falta restringirlas o rotarlas |
| RNF-09 Escalabilidad | Contenido como datos en Firestore; juegos configurables por datos (`GameConfig`) | DATA_MODEL Game | ⏳ DataSources reales desde el Sprint 3 |
| RNF-10 Identidad visual | Estándar de diseño | [ESTANDAR_DE_DISENO.md](ESTANDAR_DE_DISENO.md) | ⏳ Tema y componentes en F0.2; hoy la UI usa estilos provisionales de Material |

---

## 3. Historias de los sprints 1 y 2: código y pruebas

### F0.1 Repositorio y convenciones — Cody · 🟡
- **En el repositorio:** conexión al proyecto Firebase `dev` (`lib/core/data/firebase/firebase_options_dev.dart`, que desde ADR-0013 lee sus valores de `.env` con `lib/core/config/env.dart`; `google-services.json` ya es local); alias `dev`/`prod` (`firebase/.firebaserc`); reglas deny-by-default con tests (`firebase/`); seeds del periódico y su script de carga (`backend/scripts/seed_firestore.py`).
- **Pendiente:** quitar `windows/`, `linux/` y `macos/` · config web de Firebase (mientras tanto `main.dart` arranca sin Firebase en web) · orientación vertical (Android no la bloquea e iOS permite horizontal) · fijar `minSdk` (hoy usa el de Flutter) · flavors · CI en `.github/workflows/` · `CODEOWNERS` · backend FastAPI con `/healthz` y Dockerfile.

### F0.2 Sistema de diseño — Alberto · ⏳
- Todavía no hay `core/theme/` ni componentes en el repositorio.
- Mientras tanto: tema con la semilla navy (`lib/app.dart`); `Card`, `Chip` y `NavigationBar` de Material, marcados como PROVISIONAL en el código. Los widgets de `core/widgets/` toman colores y tipografía del tema, así adoptan los tokens del estándar en cuanto existan.

### F0.3 Autenticación y sesión — Cody + Alberto · ⏳ Sprint 2

### F0.4 Modelo de datos y contratos — todos · 🟡 parte de Josué hecha, falta la aprobación

| Pieza | Código | Pruebas |
|---|---|---|
| Errores del dominio (`Failure`) | `lib/core/error/failure.dart` | Casos de error de todos los tests |
| Zonas (`Zone`: sur, centro, norte) | `lib/core/domain/entities/zone.dart` | `test/features/games/data/fake_game_repository_test.dart` |
| Evento de progreso con ID determinista | `lib/core/domain/events/progress_event.dart` | `test/core/domain/events/progress_event_test.dart` |
| learning: lecciones, preguntas y quiz | `lib/features/learning/domain/` · `lib/features/learning/data/repositories/` | `test/features/learning/data/` |
| games: juegos y su configuración | `lib/features/games/domain/` · `lib/features/games/data/repositories/` | `test/features/games/data/` |
| missions: misiones y avance | `lib/features/missions/domain/` · `lib/features/missions/data/repositories/` | `test/features/missions/domain/mission_test.dart` |

Tipos de los contratos: [API_CONTRACTS.md §2.1](architecture/API_CONTRACTS.md). **Pendiente:** la aprobación de los tres (criterio de F0.4), los contratos y fakes de Cody y Alberto y la decisión D1 (tótems).

### F0.5 Esqueleto de navegación — Josué · 🟡

| Pieza | Código | Pruebas |
|---|---|---|
| Router, rutas y barra inferior (provisional) | `lib/core/navigation/` | `test/core/navigation/app_router_test.dart` (recorre todas las rutas) |
| Estados de carga, vacío y error con la mascota | `lib/core/widgets/state_views.dart` · `mascot.dart` | `test/core/widgets/state_views_test.dart` |
| Encabezado interno (§8.3) y título de sección | `lib/core/widgets/screen_header.dart` · `section_title.dart` | Tests de pantallas |
| Reintentos acotados (ADR-0011) | `lib/core/error/retry_policy.dart` · `lib/main.dart` | `test/core/error/retry_policy_test.dart` |
| Formato de recompensas (D9) | `lib/core/utils/formatters.dart` | `test/core/utils/formatters_test.dart` |
| Explora | `lib/features/learning/`: `GetLessonsUseCase`, `ExploreViewModel`, `ExploreScreen` | `get_lessons_usecase_test.dart` · `explore_screen_test.dart` |
| Zona de juegos | `lib/features/games/`: `GetGamesUseCase`, `GamesHubViewModel`, `GamesHubScreen` | `get_games_usecase_test.dart` · `games_hub_viewmodel_test.dart` · `games_hub_screen_test.dart` |
| Misiones ambientales | `lib/features/missions/`: `GetActiveMissionsUseCase`, `MissionsViewModel`, `MissionsScreen` | `get_active_missions_usecase_test.dart` · `missions_screen_test.dart` |

**Pendiente:** el botón Escanear lima y las variantes de la barra (componente de F0.2) · el dashboard de Inicio · datos simulados en las pantallas de Cody y Alberto (esperan sus fakes).

**Verificación al 2026-11-17:** 48 pruebas en verde (`flutter test`), `flutter analyze` sin observaciones y `flutter build web` correcto.

---

## 4. Pantallas y rutas

Implementación: `lib/core/navigation/app_routes.dart` (rutas) y `app_router.dart` (árbol). "Provisional" = `PlaceholderScreen`, que el dueño reemplaza por su pantalla sin cambiar la ruta.

| Pantalla | Ruta | Sección | Feature (dueño) | Estado |
|---|---|---|---|---|
| Bienvenida | `/bienvenida` | Fuera de la barra | auth (Alberto) | Provisional |
| Inicio (Dashboard) | `/inicio` | Inicio | Por definir (combina varios módulos) | Provisional |
| Sensores y calidad del agua | `/inicio/calidad-agua` | Inicio | water_quality (Cody) | Provisional |
| Explora (Historia y Eco-Datos) | `/inicio/explora` | Inicio | learning (Josué) | ✅ Real, datos simulados |
| Lección ¹ | `/inicio/explora/lecciones/:lessonId` | Inicio | learning (Josué) | Provisional (F1.4, Sprint 3) |
| Misiones ambientales | `/inicio/misiones` | Inicio | missions (Josué) | ✅ Real, datos simulados |
| Mapa del recorrido | `/inicio/misiones/:missionId/recorrido` | Inicio | missions (Cody + Josué) | Provisional (F3.4) |
| Escáner QR | `/inicio/escanear` | Inicio ² | Por definir (D1) | Provisional, "próximamente" (D2) |
| Misión QR completada | `/inicio/qr-completado` | Inicio | Por definir (D1) | Provisional |
| Mapa de cuencas | `/mapa` | Mapa | map (Cody) | Provisional |
| Detalle de cuenca | `/mapa/cuenca/:riverId` | Mapa | rivers (Cody) | Provisional |
| Ficha de sector ³ | `/mapa/sector/:sectorId` | Mapa | rivers (Cody) | Provisional |
| Nuevo reporte | `/mapa/reportes/nuevo` | Mapa | reports (Cody) | Provisional |
| Confirmación | `/mapa/reportes/confirmacion` | Mapa | reports (Cody) | Provisional |
| Detalle de reporte | `/mapa/reportes/:reportId` | Mapa | reports (Cody) | Provisional |
| Zona de juegos | `/jugar` | Jugar | games (Josué) | ✅ Real, datos simulados |
| Trivia en progreso | `/jugar/trivia/:quizId` | Jugar | learning (Josué) | Provisional (F2.4, Sprint 5) |
| Resultado de trivia | `/jugar/resultado/:quizId` | Jugar | learning (Josué) | Provisional (F2.4) |
| Minijuego | `/jugar/minijuego/:gameId` | Jugar | games (Josué) | Provisional (F3.1, Sprint 6) |
| Perfil y progreso | `/perfil` | Perfil | profile (Alberto) | Provisional |
| Premios e insignias | `/perfil/insignias` | Perfil | gamification (Alberto) | Provisional |
| Ranking ³ | `/perfil/ranking` | Perfil | gamification (Alberto) | Provisional |

¹ El §13 no ubica las lecciones (F0.5 sí las pide): viven en Explora, el hub de aprendizaje. Desde la ficha de un río se llega con `context.go`, que cambia a la pestaña Inicio.
² El botón Escanear abre esta pantalla y nunca queda activo (estándar §8.2): la pestaña marcada es Inicio.
³ No aparecen en el §13: la ficha de sector viene del plan (Sprint 4) y el ranking de F0.5 y RF-08.
Las rutas de resultado y confirmación son hermanas, no hijas, de su formulario: el "atrás" vuelve a la sección y no reabre la trivia ni el reporte.

---

## 5. Decisiones y dónde se aplican

| Decisión | Documento | En el código | Estado |
|---|---|---|---|
| D1 Tótems QR | Plan §3 | Rutas `/inicio/escanear` (mensaje "próximamente") y `/inicio/qr-completado` | ⏳ Sin aprobar |
| D2 Barra inferior | Plan §3 · Estándar §8.2 | `lib/core/navigation/app_shell.dart` | 🟡 Falta el botón lima (F0.2) |
| D6 Recompensas | Plan §3 | `FakeQuizRepository.provisionalPoints = 20`, solo en el fake | ⏳ Sprint 6 |
| D8 Mascota | Plan §3 | `Mascot`, una gota provisional | ⏳ Sprint 7 |
| D9 Gotas XP | Plan §3 · Estándar §10 | `formatReward()` → `+50 Gotas XP` | ✅ |
| D3, D4, D5, D7, D10 | Plan §3 | Sin impacto en el código todavía | ⏳ |
| ADR-0002 Riverpod | [adr/](adr/) | `flutter_riverpod` 3.5; ViewModels como `AsyncNotifier` | ✅ |
| ADR-0006 Eventos idempotentes | adr/ | `ProgressEvent.buildId` | 🟡 Envío y cola en el Sprint 4 |
| ADR-0007 Infraestructura dentro de data | adr/ | Fakes en `features/*/data/repositories/` | ✅ |
| ADR-0011 Reintentos acotados | [adr/0011](adr/0011-reintentos-acotados-en-riverpod.md) | `appRetryPolicy` en el `ProviderScope` de `main.dart` | Propuesta |
| ADR-0012 Raíces de composición | [adr/0012](adr/0012-raices-de-composicion.md) | `features/*/*_providers.dart` · `core/navigation/app_router.dart` | Propuesta |
| ADR-0013 Config del cliente en `.env` | [adr/0013](adr/0013-configuracion-del-cliente-en-env.md) | `core/config/env.dart` (`envied`) · `firebase_options_dev.dart` · `.env.example` · `build.yaml` | Propuesta; en uso |

ADR-0009 y ADR-0010 quedan reservadas para D1 y D3 (plan §3).

---

## 6. Checklist infantil (plan §2.1) en lo implementado

| Criterio | Cómo se cumple | Verificación |
|---|---|---|
| Una idea, una acción | Los estados tienen un solo botón primario; cada tarjeta es una sola acción | `state_views_test.dart` |
| Máximo 3 toques | Ver RNF-04 | Tests de pantallas |
| Toque cómodo | Enlace de regreso de 44 × 44 como mínimo, botones de 50 de alto, tarjetas tocables completas | Revisión de código; opciones de 48 desde el Sprint 5 |
| Texto al 130 % | Todos los tests de pantallas corren a 360 de ancho con el texto al 130 %; un desborde los hace fallar | `test/helpers/pump_app.dart` |
| Lector de pantalla | Títulos con `Semantics(header)`, tarjetas leídas como un solo botón, flechas no leídas, mascota excluida | Revisión de código; ⏳ TalkBack en dispositivo |
| Ningún estado solo con color | Dificultad y tipo de misión escritos en palabras | `explore_screen_test.dart` · `missions_screen_test.dart` |
| Error amable | Mensaje según el tipo de `Failure`, sin detalles técnicos, con "Intentar otra vez" y una salida | `state_views_test.dart` · `explore_screen_test.dart` |
| Sin presión | — | Aplica desde la trivia (Sprint 5) |
| Seguridad física visible | Las lecciones dicen "míralo de lejos y con una persona adulta"; las jornadas de limpieza llevan un aviso fijo | `missions_screen_test.dart` |
| Privacidad explícita | — | Aplica a formularios y ranking |
| Movimiento con moderación | Sin indicador animado con "reducir movimiento" | `state_views_test.dart` |
| Android de gama básica | — | ⏳ Pendiente en dispositivo |

---

## 7. Desviaciones y cambios respecto a los documentos

| # | Qué cambió | Por qué | Dónde quedó documentado | Estado |
|---|---|---|---|---|
| 1 | El plan §1 y CLAUDE.md daban por hechos `Failure`, `AppUser`, `ProgressEvent` y los README de las features, que no estaban en el repositorio | `Failure` y `ProgressEvent` se crearon en el Sprint 1; `AppUser` llega con F0.3; se crearon los README de `learning`, `games` y `missions` | Plan §1 · CLAUDE.md | Corregido |
| 2 | Nuevo `NotFoundFailure` | `getLesson` y `getGame` con un ID inexistente | ARCHITECTURE §2.3 · PROJECT_STRUCTURE · `core/README.md` | Pendiente de aprobación |
| 3 | `LessonStep` suma `moreInfo` (nivel 2) y `altText` | Dos niveles de lectura (plan §2.2) y lector de pantalla | DATA_MODEL | Pendiente de aprobación |
| 4 | La trivia es un tipo de juego: `TriviaConfig(lessonId)` | Listarla en Zona de juegos sin que `games` importe `learning` (regla 4) | DATA_MODEL Game · API_CONTRACTS §2.1 | Pendiente de aprobación |
| 5 | Las lecciones viven en Inicio → Explora | El §13 no las ubica | §4 de este documento | Pendiente de revisión |
| 6 | RF-09 queda reemplazado por D2 | Decisión D2 | Requerimientos, RF-09 | Decidido |
| 7 | Reintentos acotados en Riverpod | Riverpod 3 reintenta 10 veces (unos 40 s) | ADR-0011 · ARCHITECTURE §2.3 | Propuesta |
| 8 | Raíces de composición | Dónde se crean los providers y quién importa las pantallas | ADR-0012 · PROJECT_STRUCTURE §2 | Propuesta |
| 9 | En web la app arranca sin Firebase | `firebase_options_dev.dart` no tiene config web | `lib/main.dart` · TESTING_DEPLOYMENT §3 | Temporal: lo resuelve F0.1 |
| 10 | Misiones sin barra de avance | `watchMissionProgress` necesita el uid de la sesión (F0.3) | `missions_viewmodel.dart` | Pendiente |
| 11 | Lecciones y preguntas de prueba en los fakes | Desarrollar con datos del periódico | `fake_lesson_repository.dart` | Falta la revisión docente antes de pasarlas a un seed (plan §2.2) |
| 12 | Estados de carga, vacío y error | Los requerimientos (§6.4) los marcaban como faltantes | Estándar, enmienda E-01 | Propuesta |
| 13 | TESTING_DEPLOYMENT nombraba los proyectos `guardianes-rio-dev/prod` | Los reales son `guardianes-del-rio-dev/prod` (`firebase/.firebaserc`) | TESTING_DEPLOYMENT §3 | Corregido |
| 14 | Las claves de Firebase `dev` salen del repo: `.env` + `envied`, y `google-services.json` local. SECURITY.md §6 decía que se commiteaban | Estaban publicadas en GitHub desde `d282938` | ADR-0013 · SECURITY.md §6 · README · TESTING_DEPLOYMENT §2–4 | Hecho en el código; **pendiente restringir o rotar las claves** en Google Cloud Console (siguen en el historial) |
