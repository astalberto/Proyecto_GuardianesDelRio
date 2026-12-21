# TRAZABILIDAD.md — Matriz de trazabilidad

> Une cada requerimiento con su historia, su diseño, su código y sus pruebas: qué está hecho, dónde y cómo se verificó. Complementa a [PLAN_DE_IMPLEMENTACION.md](PLAN_DE_IMPLEMENTACION.md) (cuándo), [Reparto.md](Reparto.md) (quién), [requerimientos_app_guardianes_del_rio.md](requerimientos_app_guardianes_del_rio.md) (qué) y [TODOS.md](TODOS.md) (qué quedó pendiente y por qué).
>
> **Cuándo se actualiza:** al cerrar cada trabajo (Definición de Hecho, [CONTRIBUTING.md](../CONTRIBUTING.md) §9) y al cerrar cada sprint (plan §9). La sección **Estado** se reescribe, no se le agregan entradas: lo anterior queda en el historial de git.

---

## Estado (2026-12-21)

El **único lugar** con el estado del proyecto. CLAUDE.md lo resume y enlaza aquí; TODOS, el plan y los demás documentos no lo repiten. La lista y el estado de las ADR están en [adr/README.md](adr/README.md).

**En `main` (hasta #43).** Desde #39, las entregas entraron sin la revisión de sus dueños, que sigue pendiente.

**En la rama `feature/core-firebase-dev-funcional` (ADR-0043, propuesta).** Prepara el modo servidor para `dev`:
- **La API, lista para Render:** `render.yaml` crea el servicio, y la service account llega por `FIREBASE_SERVICE_ACCOUNT`. La imagen de Docker arranca con los límites del plan gratuito.
- **Nada se pierde con la API dormida:** la app la despierta al abrirse, y el apodo elegido al registrarse espera en el teléfono hasta que el servidor lo recibe.
- **Eventos simultáneos:** las transacciones que chocan esperan un tiempo al azar antes de reintentar.
- **Cuentas:** los correos se piden en español, y al convertir un invitado en cuenta se pide su resumen de progreso.
- **Claves:** `dart tool/google_services.dart` arma `google-services.json` desde `.env`.
- **Guarda en `dev`** con la API en una computadora y la service account (§8.22). Para que funcione en cualquier teléfono falta desplegar la API (TODOS, "Encender `dev` de punta a punta").

Revisan: Alberto (sesión, cuenta y transacciones), Cody (Render) y los tres (`core/`).

**Destapa el puente, arrastrando (ADR-0044, propuesta; rama `feature/games-destapa-puente-arrastrando`).** Era igual al Limpiador. Ahora el puente ya está tapado y se arrastra cada cosa a su sitio, sin reloj, mientras baja el agua. También se juega tocando.

**Menos carga visual (#43: ADR-0042 y E-12 a E-14, propuestas).** Reduce la carga visual y de información, pensando en el mismo público:
- **La seguridad, una vez:** Eco-Datos, que ahora se llama "Cómo están los ríos", repetía cuatro veces el consejo de seguridad y dos el botón del 911. Ahora van en un solo recuadro, "Qué hacer si el río crece", al final de la pantalla o debajo de las alertas cuando hay una vigente. Lo que indica el INAMHI se pliega en "Ver detalle".
- **Eco-Datos, una cosa a la vez (E-13):**
  - debajo del carrusel, tres pestañas del río elegido: Caudal, Alertas y Periódico. La elegida se mantiene al cambiar de río;
  - Caudal muestra un tramo a la vez, que se elige con unas pastillas ("Sur", "Centro"), con su peligro, el caudal y una o dos frases. La fuente y los sectores pasan a "Ver los próximos 3 días", y los sensores se pliegan en "¿Y los sensores?";
  - Alertas muestra las del río elegido y las de toda la ciudad;
  - Periódico es una lista corta en la que cada dato se abre al tocarlo y dice qué significa.
- **Inicio sin repetir:** el saludo dice el nivel y cuánto falta, sin el total de Gotas XP de la cabecera. Salen el río destacado y los accesos rápidos, y entra "Sigue aprendiendo", con su propio título, cuántas lecciones lleva la persona y el botón "Ver las lecciones" (E-14).
- **Lecciones en una tabla (E-14):** "N.º · Lección · Dificultad", una banda por zona de sur a norte y una fila por lección, numerada del 1 al 14, sin el ícono repetido.
- **Perfil:** las 3 insignias más cerca de lograrse, en filas, y "Ver todas las insignias".
- **Fichas:**
  - la del sector muestra 3 secciones del periódico, con "Ver las N secciones", y pliega los titulares;
  - la del río pone sus sectores, en una lista, justo después del resumen, y pliega el trazado.
- **Resultado:** a 360 de ancho, Eco-Datos baja de 5,8 pantallas a 1,9 en la pestaña que se abre primero (2,5 la más larga), Inicio de 2,6 a 1,7, Lecciones de 2,8 a 2,6, Perfil de 2,3 a 1,6, la ficha del sector de 2,2 a 1,7 y la del río de 3,8 a 3,2 (§8.21).

Revisan: Cody (`water_quality` y `rivers`), Alberto (`profile`, `PlayerHeroCard`, `BadgeTile` y E-12 a E-14), otro integrante `learning`, que es de Josué, y los tres (`core/`: `FloodSafetyBox`, las alertas con su filtro por río, `PlayerProgress.nextBadges` y la ranura `keepLearning` del router; y `home`).

**Caudal estimado en Eco-Datos (#39: ADR-0039, ADR-0040, E-09 y E-10, propuestas).** Trae:
- **Caudal estimado en Eco-Datos**, en lugar del "Pronto" de los sensores. Lo calcula el modelo de GEOGLOWS: siempre dice "Estimado" y avisa si el dato está atrasado.
- **Un río por tarjeta (ADR-0040).** Un carrusel con la foto de cada río, su caudal de ahora y qué tan peligroso está ("Peligro alto", "Peligro moderado" o "Sin crecida prevista"). Se desliza o se toca para elegir el río; reemplaza los filtros. Debajo, cada tramo, empezando por el que más preocupa, con una escala de peligro de tres pasos, el caudal de ahora y el máximo, qué significa y los sectores cercanos. El gráfico y los días van en "Ver los próximos 3 días".
- **Alertas sin backend (ADR-0040).** En el modo local, la app saca las alertas del mismo pronóstico, con la regla del backend. Se ven en Inicio, en el mapa y en Eco-Datos, con el río y su peligro, solo con la app abierta.
- **El push** dice el río, el nivel, el peligro, el pico y su hora ("Río Malacatos (centro): alerta de crecida" · "Peligro alto. El pronóstico llega a 44.6 m³/s el 16/12 a las 05:00…").
- **De dónde sale:** en el modo servidor, la misma pasada que decide las alertas guarda el caudal en `riverFlows/`, con su regla. En el modo local, la app se lo pide a GEOGLOWS.
- **"Sensores en los ríos":** quién los mide (la red HydroMet de la UNL), que la app todavía no recibe esas lecturas y un enlace a su página.
- **Corregido de paso:**
  - el lector de pantalla recibía los textos y el botón de un bloque como un solo elemento, en todas las pantallas con `GdrScreen`; ahora van por separado;
  - las alertas nombran los sectores como el resto de la app ("La Tebaida", no "Sector La Tebaida");
  - "Sin alertas" ya no promete una revisión cada 3 horas, porque el cron todavía no escribe en `dev`.

Revisan: Cody (`water_quality` y el exportador), Alberto (`flood_watch` y el texto del push) y los tres (la regla, los contratos, E-09, E-10 y `core/`: `GdrScreen`, `AppColors.threshold`, `formatters.dart`, las alertas y el caudal, que pasa a `core/data/flows/`).

**Los ríos hoy y listas compactas (#40 y #41: ADR-0041 y E-11, propuestas).** Mejora la UI pensando en el público de la app:
- **"Los ríos hoy" en Inicio:** una fila por río, con su caudal y su peligro, que abre Eco-Datos con ese río.
- **Eco-Datos empieza por los ríos.** Las alertas van primero solo si hay una vigente o no cargan, y de dónde salen se pliega en "¿De dónde salen las alertas?".
- **Listas compactas:** las lecciones, los retos y las misiones especiales van en filas con su dificultad, su zona o su avance, y las Gotas XP que dan.
- **El avance a la vista:** Lecciones dice "3 de 14" con una barra, y Misiones cuántas quedan y cuántas especiales se cumplieron.
- **Textos:** la cabecera dice "Gotas XP" donde cabe, y ya no queda "con una persona adulta" (E-02).

Revisan: Cody (`water_quality` y los consejos de los sectores), Alberto (`GdrNavList`, la cabecera y E-11), Josué (Lecciones, Retos y Misiones) y los tres (`core/` y el orden de Eco-Datos).

| Qué | PR | Decisiones |
|---|---|---|
| MVP local, cimientos con Firebase y `POST /events`, juegos y lecciones, reportes en el servidor | #12 a #16 | ADR-0015 a ADR-0025 |
| Cuentas con correo y Google, CRUD de la cuenta y acceso con cuenta | #18, apodo en #27 | ADR-0026 |
| Retos (D11) | #19 | ADR-0028 · E-03 |
| Panel de administración con dos roles | #21 | ADR-0029 |
| Lecciones de sectores y microcopy de #20 | #22 | ADR-0019 |
| Moderación de reportes | #24 | ADR-0030 |
| Gotas XP por actividad informativa | #25 | ADR-0027 |
| Alertas de crecida (GEOGLOWS e INAMHI) | #29 | ADR-0031 · ADR-0032 |
| Refinamiento de UI | #30 | E-04 · E-05 |
| Fotos de los ríos con licencia libre | #31 | ADR-0033 · E-06 |
| Cierre del MVP: juegos deshabilitados, aviso honesto y "Qué hacer", historial y push del reporte, capa de aprobados en el mapa, 14 lecciones y foto del reporte | #32 | ADR-0023 · ADR-0034 · ADR-0035 |
| Niveles del río y tope diario de lo repetible | #33 | ADR-0036 |
| Reorganización de la información de la app | #34, lo menor de la revisión en #35 | ADR-0037 · E-07 |
| Validación de la lección, la pregunta y las respuestas de los eventos de lecciones en `POST /events` | #36 | ADR-0022 · desviación 29 |
| Retos ambientales y fuentes oficiales | #37 | ADR-0038 |
| Revisión de toda la app: errores, arquitectura y métricas con el texto grande | #38 | E-08 |
| Caudal estimado en Eco-Datos, un río por tarjeta y alertas sin backend | #39 | ADR-0039 · ADR-0040 · E-09 · E-10 |
| Los ríos hoy en Inicio y listas compactas con el avance | #40 y #41 | ADR-0041 · E-11 |
| Menos carga visual, Eco-Datos por pestañas y lecciones en una tabla | #43 | ADR-0042 · E-12 a E-14 |

**Pruebas (2026-12-21, en la rama `feature/core-firebase-dev-funcional`):** 690 de Flutter, 633 del backend, 20 más del backend contra los emuladores y 44 de las reglas. `test_concurrent_events_of_one_user_add_up`, que fallaba a veces, pasó además tres veces seguidas (ADR-0043). `flutter analyze` y `dart format` no dieron observaciones. arch-lint no se corrió, porque `verify.mjs` no está en este checkout. En su lugar, un script recorrió los imports de `lib/`: SDKs fuera de `datasources/` y `core/data/`, features que se importan entre sí, `core/` que importa features, dominio que importa `data` o `presentation`, ViewModels que leen repositorios y `kIsWeb`. No encontró nada. Solo se anota el último conteo; los anteriores están en git.

**Probado en dispositivo:** el modo local en un Pixel 8 (§8.2); el modo servidor en el emulador de Android contra el Emulator Suite (§8.4 a §8.8 y §8.12); Google real en un Pixel 8 contra `dev` (§8.11); Eco-Datos con el caudal estimado, en los dos modos, en el emulador de Android (§8.18), el carrusel de ríos con datos reales en el emulador y la crecida simulada en capturas (§8.19), y "Los ríos hoy" y las listas compactas en el emulador y en capturas (§8.20); lo de ADR-0042, en capturas y en el emulador de Android (§8.21). **Falta** el recorrido en un teléfono de lo que entró desde #21 (administración, moderación, Gotas XP, UI, fotos, cierre del MVP y niveles del río), de la reorganización de ADR-0037 (barra con Reportar, avisos por zona en el canal de importancia alta y con la app abierta), de los retos ambientales de ADR-0038 (solo en capturas, §8.16), de la revisión de la app (solo en capturas, §8.17) y del caudal estimado, y un Android de gama básica.

**Infraestructura:**
- **Firebase `dev`:** correo, anónimo y Google habilitados. El 2026-12-21 se desplegaron las reglas de `main` y se recargó el contenido: 80 documentos, `schemaVersion` 4, 14 lecciones y los tramos de las alertas, comprobados uno por uno al leerlos de vuelta. No se tocaron usuarios, progreso ni reportes. Ese día también corrió a mano `flood_check.py`: 5 caudales y 1 advertencia del INAMHI. Para que se actualicen falta el secret del cron.
- **Secretos de `dev`:** las claves del cliente se rotaron el 2026-11-23 (siguen en el historial, ADR-0013). La service account existe desde el 2026-12-21, fuera del repo. Faltan el secret y el preset de Cloudinary con `PHOTO_UPLOADS_ENABLED=true`: hasta entonces la foto del reporte se descarta sin avisar. `PUSH_TOPIC_SECRET` lo genera Render.
- **API:** sin desplegar en Render. `render.yaml` está listo, y la imagen arranca en unos 4 segundos con 65 MB, con 512 MB y 0,5 CPU de límite.
- **CI:** solo el cron de las alertas (`.github/workflows/flood-check.yml`); la batería se corre a mano. `main` no está protegida.
- **Cron de las alertas:** corre cada 3 horas, pero todavía no escribe nada en `dev`: falta el secret `FIREBASE_SERVICE_ACCOUNT_DEV`, y sin él solo simula la pasada. Los tramos ya están en `dev`. De 69 corridas entre el 4 y el 12 de diciembre fallaron 10, porque GEOGLOWS o el INAMHI no respondieron bien (TODOS).
- **Mapbox:** telemetría apagada en Android; falta iOS.

**Lo que sigue:** [TODOS.md](TODOS.md), por dueño; lo que falta aprobar, en TODOS, "Los tres".

---

**Estados:** ✅ hecho y probado · 🟡 parcial · ⏳ pendiente · ⛔ bloqueado (se dice por qué).
Las rutas de código son relativas a `guardianes_del_rio/`.

---

## 1. Requerimientos funcionales

| Requerimiento | Historias (dueño) | Diseño | Estado |
|---|---|---|---|
| RF-01 Onboarding y cuenta | F0.3 (Cody + Alberto) | Estándar §9 Onboarding y E-02 · [SECURITY.md](architecture/SECURITY.md) · ADR-0020 · ADR-0026 | 🟡 Bienvenida con cuatro caminos (crear cuenta, Google, ya tengo cuenta, explorar sin cuenta); registro con correo con verificación y "Olvidé mi contraseña"; Google; registrarse desde un invitado vincula su sesión; alias regulado por la API; "Crear cuenta" pide el apodo y el invitado se llama "Anónimo"; Perfil con alias, verificación, cambio de contraseña y "Eliminar mi cuenta"; acceso con cuenta para reportar, jugar, misiones e insignias. En el modo local, sin cuentas. Falta el recorrido en el AVD y en un teléfono con Google real |
| RF-02 Pantalla de inicio | F0.5 (Josué) · F1.1 (Cody) · F3.4 (Cody + Josué) | Estándar §9 Dashboard | ✅ Dashboard en el orden de ADR-0037: alerta vigente, saludo con Gotas XP, Misión del día con "Ver misiones", Mis reportes, río destacado y accesos a Lecciones y Eco-Datos (el mapa, Retos y Reportar están en la barra). *(ADR-0042, rama `feature/ui-menos-carga`)* El saludo ya no repite el total de Gotas XP, y el río destacado y los accesos dan lugar a "Sigue aprendiendo", con su título y su avance (E-14) |
| RF-03 Contenido educativo por río y sector | F1.1, F1.3 (Cody) · F1.4 (Josué) | [DATA_MODEL](architecture/DATA_MODEL.md) · plan §2.2 (dos niveles) · ADR-0015 | 🟡 Fichas de río y de sector con pestañas; motor de lecciones completo. Las 14 lecciones (una por cada uno de los 13 sectores, más la de toda la ciudad) salen de `firebase/seeds/lessons/`, citan al periódico en cada paso y esperan revisión docente (ADR-0019). Con Firebase, sectores, juegos y lecciones se leen de Firestore, con lo empaquetado como respaldo (ADR-0021) |
| RF-04 Mapa interactivo | F1.2 (Cody) | ADR-0005 · Estándar §7.3 | 🟡 Mapbox con trazado real, hitos, filtros y respaldo esquemático, probado en un Pixel 8 y en el emulador (§8.1), con la telemetría apagada en Android. Falta la geolocalización |
| RF-05 Calidad y estado del agua | RF-05 (Cody) | [API_CONTRACTS](architecture/API_CONTRACTS.md) §5 · D5 · ADR-0016 · ADR-0039 · ADR-0040 · Estándar E-09 y E-10 | 🟡 Eco-Datos con las alertas de crecida y "Qué hacer" (ADR-0037), un río por tarjeta con su caudal estimado y su peligro (ADR-0040), quién lo mide con sensores (ADR-0039) y los indicadores editoriales del periódico, enlazados a su sector, con su fuente y la regla del estado. Faltan la calidad del agua y las lecturas de los sensores: no hay proveedor (D5) |
| RF-06 Trivias y juegos | F2.4, F3.1 (Josué) | DATA_MODEL Game y Question · API_CONTRACTS §3 | ✅ Trivias con retroalimentación y resultado, que suman Gotas XP. Los Retos ofrecen 12 actividades. Hay 5 del periódico: el crucigrama, dos sopas y dos trivias. Hay 7 propias: "¿Esto se reporta?", "Mitos y datos", "¿Cuánto crees?", el Limpiador con contrarreloj, "Destapa el puente", "Antes de que llegue al río" y "Ribera viva". Las propias usan datos del periódico y de fuentes oficiales (ADR-0038). Cada una emite `game_completed` o `quiz_completed` (ADR-0018, ADR-0024, ADR-0028 y ADR-0038). Falta la revisión docente de los textos |
| RF-07 Misiones y acción ciudadana | F3.4 (Cody + Josué) · reportes (Cody) | DATA_MODEL Mission y Report · Estándar §10 · ADR-0016 | 🟡 Misiones con avance real; reporte con seguridad primero y seguimiento. En el modo local se guarda en el teléfono; en el modo servidor va a `POST /reports/new`, espera conexión como "Por enviar" y "Mis reportes" lo sigue desde Firestore (ADR-0025). Foto obligatoria salvo en «Mal olor», que solo ve la moderación (ADR-0023, apagada en `dev` hasta encenderla); historial con fechas y push al cambiar de estado (ADR-0034); los aprobados en el mapa sin datos de quien reportó (ADR-0035). Faltan el recorrido en un teléfono y las jornadas |
| RF-08 Gamificación y perfil | F2.2, F2.3, F3.2, F3.3 (Alberto) | ADR-0006 · ADR-0015 · ADR-0022 · API_CONTRACTS §3 | 🟡 Puntos, niveles, racha, insignias y misiones los calcula el backend (`POST /events`) en el modo servidor y el simulado en el modo local; los mismos casos prueban que coinciden. 10 niveles con su pantalla, la celebración y el tope diario de lo repetible (ADR-0036). El ranking de muestra se borró (D12, ADR-0037) y falta desplegar la API |
| RF-09 Navegación | F0.5 (Josué) · F0.2 (Alberto) | **D2 reemplaza la barra de RF-09** · Estándar §8.2 y §13 | ✅ Cuatro pestañas y Reportar en lima en el centro (enmienda E-07, ADR-0037; Escanear vuelve con D1); todas las rutas de §4 |
| RF-10 Notificaciones `F2` | F4.1 (Alberto) | ARCHITECTURE §1.5 · ADR-0031 · ADR-0032 | 🟡 Alertas de crecida (pronóstico de GEOGLOWS y advertencias oficiales del INAMHI, #29), el aviso honesto, "Qué hacer" con cada alerta y el push del cambio de estado de un reporte (ADR-0034); faltan los recordatorios |
| RF-11 Compartir y comunidad `F2` | — | — | ⏳ Fuera de la v1 |

## 2. Requerimientos no funcionales

| Requerimiento | Cómo se atiende | Evidencia | Estado |
|---|---|---|---|
| RNF-01 Plataforma | Android e iOS; web solo para desarrollo. Sin carpetas de escritorio; orientación vertical | `main.dart` (`setPreferredOrientations`) · ADR-0001 | 🟡 Falta probar en un Android de gama básica |
| RNF-02 Conectividad | Modo local: todo queda en el teléfono. Modo servidor: los eventos esperan en una cola por usuario y se reintentan solos; Firestore guarda el progreso, el contenido y el último caudal (con su fecha) para usarlos sin red | ADR-0015 · ADR-0020 · `core/data/local/event_queue.dart` · `api_progress_event_repository_test.dart` · `trivia_flow_test.dart` · `eco_data_test.dart` (sin conexión) | 🟡 Probado en el emulador de Android con la API caída (§8.4) y sin red en Eco-Datos (§8.18); falta cortar la red real de un teléfono |
| RNF-03 Rendimiento | Reintentos acotados (ADR-0011); mapa esquemático si Mapbox no carga | `test/core/error/retry_policy_test.dart` | 🟡 Falta medir en gama básica |
| RNF-04 Usabilidad (≤ 3 toques) | Trivia a 2 toques desde Jugar; lección a 2 desde Inicio; reporte a 1 desde Inicio | Tests de flujo (`trivia_flow_test.dart`, `lesson_flow_test.dart`, `reports_test.dart`) | ✅ En lo implementado |
| RNF-05 Accesibilidad | `Semantics` en títulos, opciones y tarjetas; estado en texto; `liveRegion` en retroalimentación; cada texto y cada botón de un bloque se lee aparte (`GdrScreen`); texto al 130 %; "reducir movimiento" | `test/helpers/pump_app.dart` · `state_views_test.dart` · `gdr_screen_test.dart` | 🟡 Falta la prueba con TalkBack en un dispositivo |
| RNF-06 Idioma | UI en español, código en inglés. Los textos del sistema de Material (contador de caracteres, cierre de hojas, botones del sistema) también en español, con `flutter_localizations` y el locale `es_EC` | `lib/app.dart` · `test/app_test.dart` | ✅ La app es solo en español; falta oírla con TalkBack (RNF-05) |
| RNF-07 Privacidad | Solo alias; el ranking muestra alias y nada más; el reporte usa el sector y no el GPS ni fotos; los seeds y el contenido traen a los menores solo con alias y rango de edad. En el modo servidor, `progress/{uid}` solo lo lee su dueño y Perfil e Insignias dicen dónde se guarda el avance | `reports_test.dart` · `ranking_test.dart` · `content_privacy_test.dart` · `profile_screen_test.dart` · `firebase/tests/` (`progress/{uid}` y `reports`: cada uno lee solo lo suyo) · `backend/tests/test_seed_validation.py` (edad exacta de menores rechazada, también si viene como texto o decimal) | 🟡 Falta el consentimiento de representantes (D3) |
| RNF-08 Seguridad | Reglas deny-by-default con tests; claves del cliente en `.env` (ADR-0013). El backend verifica el ID token de Firebase, nunca acepta puntos del cliente y guarda el secret de Cloudinary solo en el entorno | `firebase/tests/` (las colecciones editoriales, `progress/{uid}`, `reports`, `publicReports`, `alerts` y `riverFlows`) · `backend/tests/test_auth.py` · `test_events_api.py` (un campo `points` es un 422) · `test_reports_api.py` · `test_create_report_api.py` (`uid` y `status` del cliente son un 422) · ADR-0013 | 🟡 Las claves de `dev` siguen en el historial de git: restringirlas o rotarlas. Falta limitar la frecuencia de llamadas (SECURITY §5) |
| RNF-09 Escalabilidad | Contenido como datos (`assets/content/` generado desde `firebase/seeds/`); reglas de Gotas XP en `gamification.json`. Con Firebase, sectores y juegos salen de Firestore si traen el `schemaVersion` del contenido empaquetado | ADR-0015 · ADR-0021 · `firestore_content_source_test.dart` | 🟡 Corregir sectores y juegos ya no exige publicar la app; falta recargar `dev` con el seed nuevo (service account) |
| RNF-10 Identidad visual | Sistema de diseño en `core/theme/` y `core/widgets/`, con su pantalla de muestra | `core/widgets/design_system_screen.dart` (ruta `/sistema-de-diseno`) | ✅ Sin acceso directo al archivo de Figma: se siguió el estándar y sus capturas |

---

## 3. Historias: código y pruebas

### F0 Cimientos

| Historia | Estado | Código | Pruebas |
|---|---|---|---|
| F0.1 Repositorio (Cody) | 🟡 | Firebase `dev` con claves en `.env` (ADR-0013); reglas y seeds en `firebase/`; sin carpetas de escritorio · `backend/`: FastAPI con `GET /healthz`, `Dockerfile` para Render y configuración de `pytest` y `ruff` (`pyproject.toml`) | `firebase/tests/` (`zones`, `sectors`, `games`, `content`) · `backend/tests/test_health.py` · `backend/tests/test_seed_validation.py` · falta CI, `CODEOWNERS`, flavors, construir la imagen de Docker (no se verificó: el daemon estaba apagado) y el despliegue en Render |
| F0.2 Sistema de diseño (Alberto) | ✅ | `lib/core/theme/` · `lib/core/widgets/` (botones, tarjetas, chips, progreso, filtros, formulario, insignias, estados) · `DesignSystemScreen` | Recorrido de rutas (`app_router_test.dart`) |
| F0.3 Sesión y cuentas (Cody + Alberto) | 🟡 | `SessionRepository` en `core/` con `FirebaseSessionRepository` (correo, Google con `GoogleSignInSource`, vínculo del invitado, verificación) y `LocalSessionRepository` · `AccountRepository` en `core/` con `AccountRepositoryImpl` (`users/{uid}` y `/me`) · `CheckAccountAccessUseCase` y `AccountGate` · ruta de carga y redirección en `app_router.dart` · `WelcomeScreen`, `LoginScreen` (Entrar / Crear cuenta) · Perfil con la cuenta (ADR-0020, ADR-0026) · backend: `routers/me.py`, `routers/admin.py`, `services/accounts.py`, `services/alias.py`, `repositories/firestore_users.py` | `session_usecases_test.dart` · `account_usecases_test.dart` · `session_repositories_test.dart` · `account_repository_impl_test.dart` · `api_client_test.dart` · `session_redirect_test.dart` · `login_test.dart` · `account_gate_test.dart` · `account_test.dart` · `sign_out_test.dart` · `welcome_test.dart` · `backend/tests/test_me_api.py` (POST idempotente, borrado en cascada) · `test_alias.py` · `test_admin_api.py` · `test_auth.py` · `test_emulator_accounts.py` · `firebase/tests/` (`users`) · falta el recorrido manual |
| F0.4 Contratos (todos) | 🟡 | [API_CONTRACTS.md §2.1](architecture/API_CONTRACTS.md) · `lib/core/domain/` | Tests de cada repositorio · falta la aprobación de los tres |
| F0.5 Navegación (Josué) | ✅ | `lib/core/navigation/` · `lib/core/widgets/state_views.dart` | `app_router_test.dart` (recorre las 24 rutas) · `state_views_test.dart` |

### F1–F3 Contenido, progreso y juego

| Historia | Estado | Código | Pruebas |
|---|---|---|---|
| F1.1 Catálogo de ríos (Cody) | 🟡 | `lib/core/data/content/` con un `ContentSource`: lo empaquetado (ADR-0015) o `FirestoreContentSource` con respaldo (ADR-0021) · el seed sube sectores, juegos y lecciones con la forma de la app y `config/gamification` | `river_repository_impl_test.dart` (contenido real: 3 ríos y 13 sectores) · `content_mappers_test.dart` · `firestore_content_source_test.dart` · `backend/tests/test_seed_validation.py` · carga al emulador comprobada · falta recargar `dev` |
| F1.2 Mapa (Cody) | 🟡 | `lib/features/map/` · `lib/core/data/map/mapbox_river_map.dart` · `core/widgets/map/` | `map_content_test.dart` · `map_viewmodel_test.dart` · `map_screen_test.dart` (cámara y panel) · Pixel 8 y emulador (§8.1) · falta gama básica |
| F1.3 Fichas (Cody) | ✅ *(fotos, ADR-0033, #31)* | `lib/features/rivers/presentation/screens/` · *(fotos)* `presentation/widgets/river_photo_gallery.dart` y `river_photo_viewer.dart`, `core/domain/entities/content_photo.dart`, `core/widgets/content_photo_view.dart`, la portada en "Río destacado" de Inicio, `photos[]` en `firebase/seeds/app/rivers.json` y 6 WebP en `assets/images/` (Malacatos y Jipiro; el Zamora, sin fotos) | `river_details_test.dart` · recorrido de rutas · *(fotos)* `river_detail_screen_test.dart`, `home_test.dart`, `content_mappers_test.dart` y `validate_river_photos` en `test_seed_validation.py` |
| F1.4 Motor de lecciones (Josué) | ✅ | `lib/features/learning/`: `GetLessonUseCase`, `LessonViewModel`, `LessonScreen`, `AnswerOptions` · `LessonRepositoryImpl` y `lesson_mappers.dart` leen el `ContentSource` (ADR-0019) · Explora por zona: `GetExploreSectionsUseCase` cruza las lecciones con los sectores del `RiverRepository` de core · *(ADR-0041, #40 y #41)* cada lección es una fila (`lessonNavItem`, en `lesson_row.dart`, antes `LessonCard`) con su dificultad y su sector, y "Tu avance" cuenta las lecciones distintas terminadas · *(E-14, rama `feature/ui-menos-carga`)* `LessonTable` (`lesson_table.dart`, reemplaza a `lesson_row.dart`): la tabla numerada con una banda por zona; `KeepLearningCard`, "Sigue aprendiendo" de Inicio | `lesson_flow_test.dart` · `progress_usecases_test.dart` · `lesson_repository_impl_test.dart` (contenido real) · `get_explore_sections_usecase_test.dart` · `explore_screen_test.dart` (zonas en orden, a 360 y al 130 %; con ADR-0041, el detalle de cada fila y el avance, que no cuenta dos veces la misma lección; con E-14, la cabecera de la tabla, las bandas como encabezados, el número de cada fila y su frase para el lector de pantalla) · `home_test.dart` ("Sigue aprendiendo") |
| F1.5 Carga de contenido (Josué) | 🟡 | `firebase/seeds/lessons/` (7 lecciones y 21 preguntas) · `export_app_content.py` arma el "Saber más" con el texto que cita y valida referencias, frases, lecciones pedidas, preguntas repetidas entre lecciones y las lecciones que piden las misiones · `seed_firestore.py` sube `lessons/{id}` y `lessons/{id}/questions` · reglas de `lessons` | `backend/tests/test_seed_validation.py` (un caso por comprobación) · `firestore.rules.test.mjs` (lecciones y preguntas) · `firestore_content_source_test.dart` · carga al emulador (§8.6) · falta `POST /admin/content/*`, la revisión docente y recargar `dev` |
| F2.1 Registro de progreso (Josué) | 🟡 | Learning emite `question_answered`, `quiz_completed` y `lesson_completed` por `ProgressEventRepository`; en el modo servidor van a `POST /events` y, sin conexión, la trivia queda pendiente (`QuizSubmissionStatus.pending`) · *(#36)* `POST /events` valida la lección, la pregunta y las respuestas contra `lessons/` y guarda solo lo validado (`ProgressService._check_lesson_event`, `FirestoreProgressStore.lesson_catalog()`) | `progress_usecases_test.dart` · `quiz_repository_impl_test.dart` · `trivia_flow_test.dart` · recorrido del modo servidor (§8.4) · *(#36)* `backend/tests/test_events_api.py` (cada 422 nuevo y el payload que se guarda) y `test_emulator.py` (el catálogo y su caché) · *(revisión de la app)* un 422 termina sin Gotas XP y sin ofrecer reintentar (`LessonSave`, `QuizSubmissionStatus.rejected`, `GameOutcome.rejected`): `lesson_flow_test.dart`, `trivia_flow_test.dart`, `game_play_flow_test.dart` y `game_activity_viewmodel_test.dart`, con `test/helpers/scripted_progress.dart` |
| F2.2 Motor de puntos (Alberto) | 🟡 | `backend/app/services/points_engine.py` (un pliegue, ADR-0022) con `POST /events` y `POST /progress/refresh`; `ApiProgressEventRepository` y su cola en el modo servidor; `SimulatedProgressRepository` y `gamification.json` en el modo local · *(ADR-0027, #25)* `daily_login` y `content_viewed` con `contentRewards` · *(niveles, ADR-0036)* `repeatCap` (`_event_points`, `State.repeat_*`), `levels` y `repeats` en el resumen y la regla `level` de las insignias, en los dos motores; `export_app_content.py` valida la escalera y el tope | `backend/tests/test_points_parity.py` y `test/core/data/progress_parity_test.dart` (los mismos casos) · `test_points_engine.py` (idempotencia) · `test_events_api.py` · `test_emulator.py` (transacción y token reales) · `api_progress_event_repository_test.dart` · `simulated_progress_repository_test.dart` · *(ADR-0027)* casos de ingreso diario y de primera lectura en `progress_cases.json`, `test_events_api.py` (idempotencia y 422 `unknown_content`), `informative_progress_usecases_test.dart` e `informative_progress_viewmodels_test.dart` · *(niveles)* el caso de tope en `progress_cases.json`, `test_points_engine.py` (reenviar no gasta el tope dos veces, sin tope repetir suma siempre, la insignia de nivel), `test_seed_validation.py` (escalera y tope), `progress_mapper_test.dart` (resumen nuevo y anterior) y `player_progress_test.dart` · falta desplegar la API |
| F2.3 Perfil (Alberto) | ✅ | `lib/features/profile/` | `profile_screen_test.dart` |
| RF-02 Inicio (equipo) | ✅ | `lib/features/home/` · *(ADR-0041, #40 y #41)* la ranura `riversToday`, que el router llena con `RiversTodayCard` de `water_quality` · *(E-14)* la ranura `keepLearning`, que llena con `KeepLearningCard` de `learning` | `home_test.dart` (*con ADR-0042:* lo que ya no se repite, "Sigue aprendiendo" y el saludo que abre los niveles; *con E-14,* "Sigue aprendiendo" como sección, debajo de "Mis reportes", con su avance) · *(ADR-0041)* `rivers_today_test.dart` (el use case, cada fila, la crecida, sin conexión y el toque que abre el río) · *(ADR-0042)* sale `GetHomeContentUseCase`, que solo armaba el río destacado |
| F2.4 Trivia (Josué) | ✅ | `TriviaViewModel`, `TriviaScreen`, `TriviaResultScreen`, `QuizRepositoryImpl`, `RewardSummary` (en `core/` desde ADR-0024) | `trivia_flow_test.dart` (juega, se equivoca, ve el resultado, repite sin sumar) |
| F3.1 Minijuegos (Josué) | ✅ | `features/games/`: cinco mecánicas en `domain/entities/*_play.dart` (sopa de letras, crucigrama, clasificar tarjetas, estimar y el Limpiador de Ríos con contrarreloj), `game_activity_usecases.dart` (`game_completed` por actividad), el récord del Limpiador en el teléfono (`BestScoreRepository` y `best_score_usecases.dart`), `GamePlayScreen` y sus vistas, y los Retos con métricas, reto destacado, retos del río y juegos del periódico por zona (ADR-0024 y ADR-0028) · *(ADR-0038, #37)* tres mecánicas más:<br>• `bridge_play.dart`, con `BridgeView`: Destapa el puente, arrastrando (ADR-0044);<br>• `drain_play.dart`, con `DrainView`: Antes de que llegue al río;<br>• `riverbank_play.dart`, con `RiverbankView`: Ribera viva.<br>Además: `SourceNote` con "Fuente oficial" y "Ver la fuente"; `CategoryButtons` y `GameModeButtons` en `game_widgets.dart`; los íconos nuevos en `core/theme/app_icons.dart`; el registro `firebase/seeds/app/external_sources.json` y su validación en `export_app_content.py` · *(ADR-0041, #40 y #41)* cada reto es una fila (`gameNavItem`, antes `PlayableGameCard`) con su tipo, su dificultad y su recompensa; sin la retícula | `word_search_play_test.dart` · `crossword_play_test.dart` · `mechanics_play_test.dart` · `best_score_usecases_test.dart` · `best_score_repository_impl_test.dart` · `game_activity_usecases_test.dart` · `game_activity_viewmodel_test.dart` · `game_play_flow_test.dart` (se juega cada mecánica en la app) · `game_content_playable_test.dart` (cada reto del contenido real se puede terminar y cita su fuente) · `games_hub_*_test.dart` (con ADR-0041, el detalle de cada fila y la lista también en un teléfono ancho) · `backend/tests/test_seed_validation.py` (retiradas, tipos que la app ya no juega y cada error de los retos nuevos) · *(ADR-0038)*:<br>• `environment_plays_test.dart` cubre las tres mecánicas: desborde, modo sin tiempo, lo que llega al río y opciones descartadas.<br>• `environment_games_flow_test.dart` juega cada reto en la app a 360 con el texto al 130 %, incluidos el desborde, "Reducir movimiento", la fuente oficial y la lectura de cada tramo.<br>• En `game_content_playable_test.dart`, los tres retos reales se terminan.<br>• En `test_seed_validation.py` hay un caso por cada error de los tres `play` y del registro: host no oficial, dominio parecido, http, fecha mal escrita y entrada sin citar. |
| F3.2 Insignias (Alberto) | 🟡 | `BadgesScreen`, `BadgeTile` (en `core/widgets/`) · *(niveles, ADR-0036)* `LevelsScreen` (`features/gamification`), `LevelUpListener` y la hoja "¡Subiste de nivel!" (`core/widgets/level_up_sheet.dart`, en el `AppShell`), `LevelUpTracker` (`core/domain/events/`), la tarjeta héroe con lo que falta y "Ver niveles", y las insignias de hito «Ya eres río» y «Leyenda del río» | `trivia_flow_test.dart` y `lesson_flow_test.dart` (insignias nuevas) · *(niveles)* `levels_test.dart` (pantalla, tope alcanzado, celebración con "Ver los niveles" y "Seguir", sin celebrar al abrir, accesos desde Inicio y Perfil) y `level_up_tracker_test.dart` |
| F3.3 Ranking (Alberto) | ⏳ Se borró la pantalla de muestra hasta decidir D12 (ADR-0037) | — | — |
| F3.4 Misiones (Cody + Josué) | 🟡 | `lib/features/missions/`: `WatchMissionsUseCase` sobre `PlayerProgress.missions` (ADR-0016) · una misión especial por lección nueva en `gamification.json` (recompensa provisional de D6) · *(ADR-0041, #40 y #41)* "Para hoy y esta semana" en tarjetas y las especiales en filas (`missionNavItem`), las pendientes primero | `missions_test.dart` (orden, avance en vivo, destino, meta en singular o plural; con ADR-0041, los conteos de cada sección y la especial cumplida sin destino) · faltan las jornadas y el recorrido |
| RF-05 Eco-Datos (Cody) | 🟡 | `lib/features/water_quality/`: `GetEcoDataUseCase`, `EcoDataScreen` · *(ADR-0039 y ADR-0040, #39)* `WatchRiverFlowsUseCase`, `RiverFlowOverview` (el tramo que más preocupa de cada río), `RiverFlowsViewModel`, `RiverCarousel`, `DangerScale`, `RiverFlowBlock`, `FlowChart`, `SensorsBlock` y `flow_texts.dart` · en `lib/core/`: `ReachForecast` y `ReachFlow`, el contrato `RiverFlowRepository`, y en `data/flows/` `FirestoreRiverFlowRepository` (modo servidor) y `GeoglowsRiverFlowRepository` (modo local, reusa 30 minutos) con sus DataSources · `assets/content/flow_reaches.json`, que genera `export_app_content.py` · *(ADR-0041, #40 y #41)* `RiverToday`, `WatchRiversTodayUseCase`, `RiversTodayViewModel` y `RiversTodayCard` (la tarjeta de Inicio), `dangerTitle` y `dangerColor` en `danger_scale.dart`, y el orden de `EcoDataScreen`: los ríos primero, salvo con una alerta vigente o si las alertas no cargan · *(ADR-0042, rama `feature/ui-menos-carga`)* el título "Cómo están los ríos", la tarjeta del tramo más corta, `SensorsBlock` plegado y lo del periódico en una lista (`_IndexList`), con `FloodSafetyBox` de `core/`; con E-13, las pestañas Caudal, Alertas y Periódico (`_RiverExplorer`), un tramo a la vez con pastillas (`reachPlace`), las filas del periódico que se abren (`_IndexRow`) y `FloodAlertsBlock` filtrado por río | `eco_data_test.dart` (el carrusel al tocar y al deslizar, el texto al 200 %, la crecida, sin conexión y que cambiar de río o de pestaña no repite la petición; con ADR-0041, los dos órdenes y el paso de uno a otro al reintentar; con E-13, las tres pestañas, el 911 una vez en cada una y la fila que se abre) · `rivers_today_test.dart` · *(ADR-0039 y ADR-0040)* `river_flow_test.dart` (también `RiverFlowOverview`) · `flow_texts_test.dart` · `test/core/data/flows/geoglows_river_flow_repository_test.dart` (la misma respuesta real que prueba el backend, y la media hora sin repetir) · `test/core/data/flows/firestore_river_flow_repository_test.dart` · `river_flow_block_test.dart` (escala, tarjeta, gráfico, sensores y, con E-13, las pastillas de tramo) · `test_seed_validation.py` (los tramos) · emulador de Android (§8.18 a §8.21) · falta el proveedor (D5) |
| RF-07 Reportes (Cody) | 🟡 | `lib/features/reports/`: `CreateReportUseCase`, `LocalReportRepository` (modo local), `ApiReportRepository` con `ReportApiDataSource` y `ReportFirestoreDataSource` (modo servidor, ADR-0025), 4 pantallas · backend: `POST /reports/new` (`services/reports.py`, `repositories/firestore_reports.py`) y `POST /reports/upload-signature` (ADR-0023, apagado en `dev`) · regla de `reports` en `firebase/firestore.rules` | `reports_test.dart` (validación, guardado y flujo completo) · `api_report_repository_test.dart` (envío, "Por enviar" y reenvío con el mismo ID, rechazo, estado en vivo, solo los propios) · `backend/tests/test_create_report_api.py` · `test_report_schemas.py` · `test_emulator_reports.py` (un reenvío no duplica, contra el emulador) · `test_reports_api.py` · `firebase/tests/` (6 pruebas de `reports`) · `test_moderate_report_api.py` (estados, idempotencia de `report_approved`, invitado, 503 y reparación, `POST /events` lo sigue rechazando) · `test/features/admin/` (moderar en cada capa) · falta el recorrido en un teléfono de la foto, el historial y la capa de aprobados (#32) |
| Administración (Cody) · ADR-0029 | 🟡 | `lib/features/admin/`: `AdminRepository` con `AdminApiDataSource`, 8 use cases, 4 ViewModels, `AdminGate` y 6 pantallas · `ApiClient.get` en `core/` · backend: `routers/admin.py`, `services/content_admin.py`, `repositories/firestore_content_admin.py` y los listados y borrados de `services/reports.py` y `services/accounts.py` | `test/features/admin/` (use cases, repositorio, ViewModels y pantallas a 360 de ancho) · `backend/tests/test_admin_management_api.py` (solo un admin entra a cada ruta; cada acción) · `test_emulator_admin.py` (transacciones, borrado y un token real de admin) · `test_list_reports_api.py` |
| F4.1 Alertas de crecida (Alberto) · ADR-0031 · ADR-0032 | 🟡 En `main` (#29); falta el recorrido en un teléfono contra `dev` | Backend: `services/hydrology.py` (`GeoglowsClient`), `services/official_alerts.py` (`InamhiCapClient`, CAP 1.2), `services/flood_watch.py`, `repositories/firestore_alerts.py`, `repositories/fcm_messenger.py`, `routers/notifications.py` (`POST /notify/flood-check`), `scripts/flood_check.py` y `.github/workflows/flood-check.yml` · `firebase/seeds/app/flood_watch.json` (5 tramos de GEOGLOWS) · regla de `alerts/` · *(ADR-0039)* cada pasada guarda el caudal de los tramos con `repositories/firestore_flows.py`, y la regla de `riverFlows/` · app: en `lib/core/` la entidad `FloodAlert`, su repositorio, `WatchRecentFloodAlertsUseCase` y `flood_alert_widgets.dart` (ADR-0037), y *(ADR-0040)* `ForecastFloodAlertRepository`, que en el modo local saca las alertas del pronóstico, con el peligro en palabras (`floodDanger`); en `lib/features/notifications/`, `FloodNoticesScreen` + `FloodAlertsViewModel`, la suscripción por zona, `ForegroundPushListener` e `IncomingPush` | `test_flood_watch.py` (idempotencia, reintento del push, mismo pico en 3 días, con ADR-0039 que guardar el caudal no detiene la alerta y, con ADR-0040, que el push dice el río, el peligro y cuándo) · `test_flood_check_api.py` · `test_emulator_alerts.py` · tests de reglas `alerts` y `riverFlows` · `flood_alerts_test.dart` · `test/core/flood_alerts_test.dart` (con ADR-0040, la alerta del modo local, las 72 horas y el aviso de Inicio) · `test_official_alerts.py` (con mensajes CAP reales del INAMHI) · `flood_check.py --dry-run` contra GEOGLOWS y el INAMHI reales (2026-12-03) |

---

## 4. Pantallas y rutas

Implementación: `lib/core/navigation/app_routes.dart` y `app_router.dart`. "Próximamente" = `ComingSoonScreen`: dice qué llegará y ofrece una salida, sin simular que funciona. Desde ADR-0037 ninguna ruta lo usa; se conserva para el escáner (D1).

| Pantalla | Ruta | Sección | Feature (dueño) | Estado |
|---|---|---|---|---|
| Carga de la sesión | `/cargando` | Fuera de la barra | core (ADR-0020) | ✅ Solo mientras Firebase restaura la sesión |
| Bienvenida | `/bienvenida` | Fuera de la barra | auth (Alberto) | ✅ |
| Entrar / Crear cuenta | `/bienvenida/cuenta` (`?modo=crear`) | Fuera de la barra | auth (Alberto) | ✅ Solo con Firebase; un invitado también la abre desde "Necesitas una cuenta". En el modo local la Bienvenida explica que no hay cuentas |
| Inicio (Dashboard) | `/inicio` | Inicio | home | ✅ Orden de ADR-0037: alerta vigente, saludo con Gotas XP, *(ADR-0041, #40 y #41)* los ríos hoy (ranura del router), Misión del día, Mis reportes (ranura del router), río destacado y accesos a Lecciones y Eco-Datos. *(ADR-0042, rama `feature/ui-menos-carga`)* Saludo compacto, sin el río destacado ni los accesos, y al final "Sigue aprendiendo" (ranura del router, con su título y su avance, E-14) |
| Cómo están los ríos (Eco-Datos; antes "Sensores y calidad del agua") | `/inicio/calidad-agua` (`?rio=`) | Inicio | water_quality (Cody) | ✅ Alertas (core), un río por tarjeta con su caudal y su peligro y, del río elegido, sus tramos, quién lo mide con sensores y lo que documenta el periódico, con el enlace a cada sector (ADR-0037, ADR-0039 y ADR-0040). Con ADR-0041 (#40 y #41), los ríos van antes que las alertas si no hay una vigente. Con ADR-0042 (rama `feature/ui-menos-carga`), qué hacer y el 911 una sola vez y el detalle plegado; con E-13, el caudal, las alertas y el periódico del río elegido van en pestañas debajo del carrusel |
| Lecciones (antes Explora) | `/inicio/explora` | Inicio | learning (Josué) | ✅ Con ADR-0041 (#40 y #41), "Tu avance" y una fila por lección. Con E-14 (rama `feature/ui-menos-carga`), una tabla numerada, con una banda por zona |
| Lección ¹ | `/inicio/explora/lecciones/:lessonId` | Inicio | learning (Josué) | ✅ |
| Trivia de la lección | `/inicio/explora/lecciones/:lessonId/trivia` | Inicio | learning (Josué) | ✅ Vuelve a Lecciones (ADR-0037) |
| Resultado de la trivia de la lección | `/inicio/explora/lecciones/:lessonId/resultado` | Inicio | learning (Josué) | ✅ "Seguir con las lecciones" |
| Mapa de los ríos | `/mapa` | Mapa | map (Cody) | ✅ Mapbox o esquemático; aviso de alerta vigente y, con "Inundación", los sectores en alerta |
| Ficha del río | `/mapa/cuenca/:riverId` | Mapa | rivers (Cody) | ✅ Con "Estado de este río" (ADR-0037) |
| Ficha de sector ³ | `/mapa/sector/:sectorId` | Mapa | rivers (Cody) | ✅ Con "Lección de este sector" (ADR-0037) |
| Reportar (centro de reportes y Mis reportes) | `/reportes` | Reportar ² | reports (Cody) | ✅ Local; en el modo servidor, desde Firestore más los "Por enviar" |
| Nuevo reporte | `/reportes/nuevo?sector=` | Reportar | reports (Cody) | ✅ En el modo servidor, con `POST /reports/new` y la foto (ADR-0023, #32) |
| Confirmación | `/reportes/confirmacion?reporte=` | Reportar | reports (Cody) | ✅ |
| Detalle de reporte | `/reportes/:reportId` | Reportar | reports (Cody) | ✅ |
| Retos (antes Zona de juegos, ADR-0028) | `/jugar` | Retos | games (Josué) | ✅ Con la sección Misiones arriba de las métricas (ADR-0037). Con ADR-0041 (#40 y #41), una fila por reto |
| Misiones ambientales | `/jugar/misiones` | Retos | missions (Josué) | ✅ Antes en Inicio. Con ADR-0041 (#40 y #41), las especiales en filas |
| Trivia en progreso | `/jugar/trivia/:quizId` | Retos | learning (Josué) | ✅ |
| Resultado de trivia | `/jugar/resultado/:quizId` | Retos | learning (Josué) | ✅ |
| Minijuego (un reto) | `/jugar/minijuego/:activityId` | Retos | games (Josué) | ✅ 7 retos (las trivias usan su propia ruta) |
| Perfil y progreso | `/perfil` | Perfil | profile (Alberto) | ✅ Progreso (lecciones, retos y misiones), insignias, Mis reportes (ranura del router) y el enlace a la cuenta |
| Premios e insignias | `/perfil/insignias` | Perfil | gamification (Alberto) | ✅ |
| Niveles del río | `/perfil/niveles` | Perfil | gamification (Alberto) | ✅ Con cuenta (ADR-0036) |
| Cuenta y privacidad | `/perfil/cuenta` | Perfil | profile (Alberto) | ✅ Alias, correo, contraseña, avisos, privacidad, salir y eliminar (ADR-0037) |
| Avisos de crecida | `/perfil/cuenta/avisos` | Perfil | notifications (Alberto) | ✅ Activar y elegir la zona; para todos, también un invitado (ADR-0031 y ADR-0037) |
| Panel de administración | `/perfil/admin` | Perfil | admin (Cody) | ✅ Solo con el rol `admin`; el acceso aparece en Perfil (ADR-0029) |
| Reportes (admin) | `/perfil/admin/reportes` | Perfil | admin (Cody) | ✅ Filtro por estado y eliminar con confirmación |
| Usuarios (admin) | `/perfil/admin/usuarios` | Perfil | admin (Cody) | ✅ Sin correo; eliminar con confirmación |
| Juegos (admin) | `/perfil/admin/juegos` | Perfil | admin (Cody) | ✅ Interruptor por actividad |
| Preguntas (admin) | `/perfil/admin/quizzes` | Perfil | admin (Cody) | ✅ |
| Editar pregunta | `/perfil/admin/quizzes/:lessonId/:questionId` | Perfil | admin (Cody) | ✅ |
| Sistema de diseño | `/sistema-de-diseno` | Fuera de la barra | core (Alberto) | ✅ Herramienta del equipo |

¹ El §13 no ubica las lecciones (F0.5 sí las pide): viven en Explora, el hub de aprendizaje.
² El botón central de la barra (E-07). Escanear, el escáner QR y el recorrido de misión se borraron hasta que se apruebe D1 y exista F3.4; el ranking de muestra, por D12 (ADR-0037).
³ No aparece en el §13 original: viene del plan (Sprint 4). E-07 propone el árbol nuevo.
Las rutas de resultado y confirmación son hermanas, no hijas, de su formulario: el "atrás" vuelve a la sección y no reabre la trivia ni el reporte.

---

## 5. Decisiones y dónde se aplican

| Decisión | Documento | En el código | Estado |
|---|---|---|---|
| D1 Tótems QR | Plan §3 | Sin código: ADR-0037 borró sus pantallas "Próximamente" | ⏳ Sin aprobar |
| D2 Barra inferior | Plan §3 · Estándar §8.2 | `core/widgets/gdr_bottom_bar.dart` · `app_shell.dart` | ✅ |
| D4 Texto de lectura 16 | Plan §3 | `AppText.reading`, usado en las lecciones | Propuesta en uso |
| D5 Proveedor de calidad del agua | Plan §3 | Sin proveedor. Eco-Datos muestra lo que documenta el periódico (ADR-0016) y el caudal que calcula GEOGLOWS, siempre como "Estimado" (ADR-0039). HydroMet (UNL) tiene sensores, pero no se encontró una API: hay que pedir acceso (TODOS) | ⏳ |
| D6 Recompensas | Plan §3 · ADR-0027 | Valores provisionales en `assets/content/gamification.json`; la app no los escribe en código. Decidida: suma `daily_login` (5) y `content_viewed` (10), provisionales. *(niveles)* 10 niveles y tope diario de 100 a lo repetible (ADR-0036) | Decidida; código en `main` (#25); *(niveles)* niveles y tope propuestos, en `main` (#33); faltan los canjes |
| D8 Mascota | Plan §3 | `Mascot`: gota dibujada en código, estática | ⏳ Sprint 7 |
| D9 Gotas XP | Plan §3 · Estándar §10 | `formatReward()` → `+50 Gotas XP` | ✅ |
| D3 Cuentas de menores | Plan §3 · ADR-0026 | — | ❌ Descartada |
| D7 | Plan §3 | Sin impacto en el código todavía | ⏳ |
| D10 Duración | Plan §3 y §4 | MVP completo al 31 de diciembre de 2026 | ✅ |
| D11 Minijuegos | Plan §3 · ADR-0028 · ADR-0038 | Retos con 12 actividades, detrás de la cuenta; las deshabilitadas no se ofrecen (#32) | Propuesta de Josué, en `main` (#19 y #37); falta la aprobación del grupo |
| D12 Ranking | Plan §3 · ADR-0026 | Sin código: el ranking de muestra se borró (ADR-0037, #34) | ⏳ Solo si hace falta |
| ADR-0002 Riverpod | [adr/](adr/) | `flutter_riverpod` 3.5; ViewModels como `AsyncNotifier`/`StreamNotifier` | ✅ |
| ADR-0006 Eventos idempotentes | adr/ | `ProgressEvent.buildId`; `POST /events` crea el evento solo si no existe (ADR-0022) y el progreso simulado descarta duplicados | ✅ |
| ADR-0011 Reintentos acotados | [adr/0011](adr/0011-reintentos-acotados-en-riverpod.md) | `appRetryPolicy` | Propuesta |
| ADR-0012 Raíces de composición | [adr/0012](adr/0012-raices-de-composicion.md) | `features/*/*_providers.dart` · `core/core_providers.dart` · `app_router.dart` | Propuesta |
| ADR-0013 Config del cliente en `.env` | [adr/0013](adr/0013-configuracion-del-cliente-en-env.md) | `core/config/env.dart` (`envied`) | Propuesta; en uso |
| ADR-0015 MVP local | [adr/0015](adr/0015-mvp-local-con-contenido-empaquetado.md) | `assets/content/` · `SimulatedProgressRepository` · mapa esquemático | Propuesta; en uso |
| ADR-0016 Cierre del MVP local | [adr/0016](adr/0016-cierre-del-mvp-local.md) | Trivia y lección con eventos; misiones desde el progreso; reportes locales; ranking de muestra; Eco-Datos editorial | Propuesta; en uso |
| ADR-0017 `refId` por actividad | [adr/0017](adr/0017-refid-por-actividad-en-game-completed.md) | `ProgressEvent.gameActivityCompleted` · `progress_event_test.dart` | Propuesta |
| ADR-0018 Juegos con actividades | [adr/0018](adr/0018-juegos-como-paginas-con-actividades.md) | `features/games/` · `assets/content/games.json` · `app/game_overlay.json` | Propuesta; en uso |
| ADR-0019 Lecciones sembradas desde el periódico | [adr/0019](adr/0019-lecciones-como-coleccion-sembrada-desde-el-periodico.md) | `firebase/seeds/lessons/` · `export_app_content.py` y `seed_firestore.py` · `features/learning/data/` · `FirestoreContentSource` · `firestore.rules` | Aceptada por Josué (2026-11-20); falta la aprobación de Cody y Alberto |
| ADR-0020 Sesión con Firebase Auth y modos local y servidor | [adr/0020](adr/0020-sesion-con-firebase-auth-y-modos-local-y-servidor.md) | `SessionRepository` · `core/core_providers.dart` · `core/navigation/app_router.dart` | Propuesta |
| ADR-0021 Contenido en Firestore con la forma de la app | [adr/0021](adr/0021-contenido-en-firestore-con-la-forma-de-la-app.md) | `backend/scripts/seed_firestore.py` · `core/data/content/` | Propuesta |
| ADR-0022 Motor de puntos en el backend | [adr/0022](adr/0022-motor-de-puntos-en-el-backend.md) | `backend/app/` · `core/data/progress/` · `firebase/seeds/app/progress_cases.json` | Propuesta |
| ADR-0023 Fotos de reportes con firma de Cloudinary | [adr/0023](adr/0023-fotos-de-reportes-con-firma-de-cloudinary.md) | `POST /reports/upload-signature` · foto en `features/reports/` · `PhotoStore` del backend (#32) | Propuesta; apagada en `dev` hasta poner el secret y el preset |
| ADR-0024 Minijuegos jugables y adaptaciones | [adr/0024](adr/0024-minijuegos-jugables-y-adaptaciones.md) | `features/games/domain/entities/*_play.dart` · página `GDR` en `app/app_games.json` | Propuesta; sus cinco adaptaciones salen con ADR-0028 |
| ADR-0025 Reportes en el servidor, sin conexión y seguidos desde Firestore | [adr/0025](adr/0025-reportes-en-el-servidor-con-envio-sin-conexion.md) | `POST /reports/new` · `ApiReportRepository` · regla de `reports` | Propuesta |
| ADR-0026 Plataforma de reportes para jóvenes, con cuentas propias y Google | [adr/0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md) | Plan §2, CLAUDE.md, SECURITY, API_CONTRACTS, DATA_MODEL, estándar E-02. Código en `main` (#18): sesión y cuenta en `core/`, Bienvenida y cuenta en `auth`, Perfil, `AccountGate`, `/me`, `/admin/users/{uid}/role` y la regla de `users/{uid}` | Aceptada por el grupo; contratos en propuesta hasta aprobar el PR |
| ADR-0028 Retos de concientización para jóvenes y adultos (D11) | [adr/0028](adr/0028-retos-de-concientizacion-para-jovenes-y-adultos.md) | `retired` en `app/game_overlay.json` · retos en `app/app_games.json` · `export_app_content.py` (fuentes y tipos que la app juega) · `classify_play.dart`, `estimate_play.dart`, `river_cleaner_play.dart` · pestaña Retos (enmienda E-03) | Propuesta de Josué; falta la aprobación del grupo y la revisión docente |
| ADR-0027 Gotas XP por actividad informativa | [adr/0027](adr/0027-gotas-xp-por-actividad-informativa.md) | API_CONTRACTS §3 (`daily_login`, `content_viewed`) · `priority`/`ecoPriority` en los seeds y `contentRewards` en `export_app_content.py` · `event_ids.py`, `points_engine.py` y `progress.py` · `RecordDailyVisitUseCase` y `RecordContentViewUseCase` en `core/domain/usecases/`, emitidos por Inicio, las fichas de río y sector, y Eco-Datos | Aceptada por el grupo; código en `main` (#25); esquema en propuesta hasta la aprobación de los tres |
| ADR-0029 Perfil de administración y dos roles | [adr/0029](adr/0029-perfil-de-administracion-y-dos-roles.md) | `features/admin/` · `backend/app/routers/admin.py` · `Role` con `user` y `admin` | Propuesta; en `main` (#21) |
| ADR-0030 Moderación de reportes y retiro de `GET /reports/all` | [adr/0030](adr/0030-moderacion-de-reportes-y-retiro-de-reports-all.md) | `PATCH /admin/reports/{id}` · "Cambiar estado" en `features/admin/` · `report_approved` por la vía del servidor · `GET /reports/all` retirada | Propuesta; en `main` (#24) |
| ADR-0031 Alertas de crecida con GEOGLOWS | [adr/0031](adr/0031-alertas-de-crecida-con-el-pronostico-de-geoglows.md) | `features/notifications/` · `backend/app/services/flood_watch.py` · `routers/notifications.py` · regla de `alerts/` · `.github/workflows/flood-check.yml` | Propuesta; en `main` (#29) |
| ADR-0032 Advertencias oficiales del INAMHI (CAP) | [adr/0032](adr/0032-advertencias-oficiales-del-inamhi-en-cap.md) | `backend/app/services/official_alerts.py` · `services/flood_watch.py` · `config/flood_watch.official` · tarjeta «Oficial · INAMHI» en `features/notifications/` | Propuesta; en `main` (#29) |
| ADR-0033 Fotos de los ríos con licencia libre, empaquetadas | [adr/0033](adr/0033-fotos-de-los-rios-con-licencia-libre-empaquetadas.md) | `photos[]` en `firebase/seeds/app/rivers.json` · `validate_river_photos` en `export_app_content.py` · `ContentPhoto` y `ContentPhotoView` en `core/` · galería y visor en `features/rivers/` · portada en Inicio · enmienda E-06 del estándar | Propuesta; en `main` (#31); falta la revisión de Cody (`rivers`) y la aprobación de los tres (`core/`) |
| ADR-0034 Historial del reporte y aviso por un tema opaco | [adr/0034](adr/0034-historial-del-reporte-y-aviso-por-tema-opaco.md) | `reports/{id}.history` · push al tema `acct-` + HMAC con `PUSH_TOPIC_SECRET` · `pushTopic` en `POST /me` · historial en "Mis reportes" · suscripción en `features/notifications/` | Propuesta; en `main` (#32); falta `PUSH_TOPIC_SECRET` en `dev` |
| ADR-0035 Capa pública de reportes aprobados | [adr/0035](adr/0035-capa-publica-de-reportes-aprobados.md) | `publicReports/{publicId}` sin `uid` ni foto, escrito por el backend al moderar · su regla · filtro «Reportes» del mapa · `ReportCategory` en `core/domain/` | Propuesta; en `main` (#32); la revisa Cody (`map`) |
| ADR-0037 Reorganización de la información de la app | [adr/0037](adr/0037-reorganizacion-de-la-informacion-de-la-app.md) · enmienda E-07 | Barra con Reportar (`/reportes`) · ranuras de reports en Inicio y Perfil · alertas en `core/` · Eco-Datos con alertas, sensores y periódico · `/perfil/cuenta` · Misiones en Retos · temas de FCM por zona y canal `flood_alerts` · ranking borrado | Propuesta; en `main` (#34), sin aprobación de los tres |
| ADR-0038 Retos ambientales y fuentes oficiales | [adr/0038](adr/0038-retos-ambientales-y-fuentes-oficiales.md) | Las mecánicas `bridge_play.dart`, `drain_play.dart` y `riverbank_play.dart` con sus vistas · los retos en `app/app_games.json` · el registro `app/external_sources.json` · `export_app_content.py` (el registro, `sourceUrl` y `SCHEMA_VERSION` 4) · `SourceNote` con "Ver la fuente" · los íconos de `core/theme/app_icons.dart` | Propuesta de Josué; en `main` (#37); faltan la revisión de Cody y de los tres y la revisión docente |
| ADR-0039 Caudal estimado en Eco-Datos | [adr/0039](adr/0039-caudal-estimado-en-eco-datos.md) · enmienda E-09 | `riverFlows/{tramo}`, que guarda `backend/app/services/flood_watch.py` en cada pasada, y su regla · `flowSaved` en `POST /notify/flood-check` · `core/data/flows/` (Firestore en el modo servidor, GEOGLOWS en el local) y `features/water_quality/` · `assets/content/flow_reaches.json` desde `export_app_content.py` · `AppColors.threshold` | Propuesta; en `main` con #39; la revisan Cody, Alberto y los tres |
| ADR-0040 Un río por tarjeta y alertas sin backend | [adr/0040](adr/0040-un-rio-por-tarjeta-y-alertas-de-crecida-sin-backend.md) · enmienda E-10 | `features/water_quality/presentation/widgets/river_carousel.dart` y `danger_scale.dart`, `domain/entities/river_flow_overview.dart` · `core/data/alerts/forecast_flood_alert_repository.dart` · `core/data/flows/` · `floodDanger` en `core/widgets/flood_alert_widgets.dart` · `message_for` en `backend/app/services/flood_watch.py` | Propuesta; en `main` con #39; la revisan Cody, Alberto y los tres |
| ADR-0041 Los ríos hoy en Inicio y listas compactas | [adr/0041](adr/0041-los-rios-hoy-en-inicio-y-listas-compactas.md) · enmienda E-11 | `features/water_quality/presentation/widgets/rivers_today_card.dart` con su use case y su ViewModel, y el orden de `eco_data_screen.dart` · la ranura `riversToday` de `home_screen.dart` y `app_router.dart` · `core/widgets/gdr_nav_list.dart` (la fila con detalle) y `brand_header.dart` · `lesson_row.dart`, `gameNavItem` y `missionNavItem` · los consejos de `firebase/seeds/app/sector_overlay.json` | Propuesta; en `main` con #40 y #41; la revisan Cody, Alberto, Josué y los tres |
| ADR-0042 Menos carga visual y de información | [adr/0042](adr/0042-menos-carga-visual-y-de-informacion.md) · enmiendas E-12 a E-14 | `core/widgets/flood_alert_widgets.dart` (`FloodSafetyBox`, "Ver detalle" y, con E-13, `FloodAlertsBlock` con `riverId` e `inTab`), `player_hero_card.dart` (`compact`) y `badge_tile.dart` (`badgeNavItem`) · `PlayerProgress.nextBadges` · `eco_data_screen.dart`, `river_flow_block.dart`, `sensors_block.dart` y `flow_texts.dart` · `home_screen.dart` y `home_providers.dart` · `profile_screen.dart` · `sector_detail_screen.dart` y `river_detail_screen.dart` · con E-14, `lesson_table.dart`, `keep_learning_card.dart`, `explore_screen.dart` y la ranura `keepLearning` de `app_router.dart` | Propuesta; en la rama `feature/ui-menos-carga`; la revisan Cody, Alberto, otro integrante (`learning`) y los tres |
| ADR-0043 Firebase `dev` y la API en marcha | [adr/0043](adr/0043-poner-en-marcha-firebase-dev-y-la-api.md) | `render.yaml` · `backend/app/firebase.py` · `backend/app/repositories/firestore_repo.py` · `core/data/local/pending_alias_source.dart` · `apiWakeUpProvider` · `tool/google_services.dart` | Propuesta |
| ADR-0044 Destapa el puente, arrastrando | [adr/0044](adr/0044-destapa-el-puente-arrastrando.md) | `bridge_play.dart` y `bridge_view.dart` de `games` · `app/app_games.json` · `export_app_content.py` (`SCHEMA_VERSION` 5) | Propuesta |
| ADR-0009 Tótems QR (D1) | [adr/0009](adr/0009-totems-qr.md) | Sin código | Propuesta |

ADR-0010 queda sin usar, porque D3 se descartó, y ADR-0014 está reservada para la cirugía de los documentos de contenido (TODOS.md). ADR-0009 ya es la propuesta de D1. La lista completa, con el estado de cada una, está en [adr/README.md](adr/README.md).

---

## 6. Checklist de accesibilidad (plan §2.1) en lo implementado

| Criterio | Cómo se cumple | Verificación |
|---|---|---|
| Una idea, una acción | Un solo botón primario por bloque; "Confirmar respuesta" → "Siguiente pregunta" → "Ver mi resultado" | Tests de flujo |
| Máximo 3 toques | Ver RNF-04 | Tests de flujo |
| Toque cómodo | Opciones de respuesta de 52 de alto (mínimo de juegos: 48); botones de 50; píldoras y casillas de 44. En los juegos: opciones de 112 de alto, casillas del laberinto de 45, flechas de 60 y objetos del Limpiador de 64. Excepción: las letras de la sopa miden unos 25, y el tablero entero funciona como un control (desviación 32) | Revisión de código y capturas |
| Texto al 130 % | Todos los tests de pantallas corren a 360 de ancho con el texto al 130 %; un desborde los hace fallar | `test/helpers/pump_app.dart` |
| Lector de pantalla | Opciones con "Opción B: …, correcta"; retroalimentación en `liveRegion`; tarjetas leídas como un botón; mascota excluida; cada texto y cada botón de un bloque, por separado (`GdrScreen`); el gráfico del caudal, en una frase | `gdr_screen_test.dart` · `river_flow_block_test.dart` · el árbol de accesibilidad de Android en 5 pantallas (§8.18); ⏳ TalkBack en dispositivo |
| Ningún estado solo con color | "Correcta" y "Tu respuesta" con ícono y texto; estado de reportes y de insignias en palabras; en los juegos, "Encontrada", "No era", "Con color" y las palabras halladas con un ícono de visto | `trivia_flow_test.dart` · `reports_test.dart` · `game_play_flow_test.dart` |
| Error amable | "Era la B: Falso" con una bombilla, nunca en rojo; repetir la trivia explica por qué no suma | `trivia_flow_test.dart` |
| Sin presión | Trivias y retos sin vidas. Los retos con tiempo dejan elegir "Sin tiempo" antes de empezar:<br>• **El Limpiador** (60 s; tocar un ser vivo resta 3). Sin tiempo, la basura que no se toca vuelve y tocar un animal no castiga (ADR-0028).<br>• **Destapa el puente** no tiene tiempo ni se pierde (ADR-0044).<br>• **Antes de que llegue al río** (12 s por objeto). Sin tiempo, el objeto espera.<br>Perder la racha no quita lo ganado | `trivia_flow_test.dart` · `mechanics_play_test.dart` · `game_play_flow_test.dart` · `environment_plays_test.dart` · `environment_games_flow_test.dart` · `SimulatedProgressRepository` |
| Seguridad física visible | Formulario de reporte con la seguridad primero y casilla obligatoria; avisos en Eco-Datos y Misiones; la lección del Malacatos ("Si el río está crecido, míralo desde lejos") y "¿Esto se reporta?", que ante una crecida o un deslave pide alejarse antes de reportar (ADR-0028). El aviso de Misiones dice "desde un lugar seguro, sin acercarte al agua" (E-02) | `reports_test.dart` · `missions_test.dart` |
| Privacidad explícita | Nota en el formulario, el ranking, Perfil e Insignias: qué no se guarda | `ranking_test.dart` · capturas |
| Movimiento con moderación | Animaciones de 120 a 260 ms que se apagan con "reducir movimiento"; el río del Limpiador se mueve lento, solo después de "Empezar a limpiar", y se queda quieto con "reducir movimiento". En "Destapa el puente" solo se anima el nivel del agua. Los relojes se pausan con la app en segundo plano (ADR-0038) | `state_views_test.dart` · `game_play_flow_test.dart` · `environment_games_flow_test.dart` |
| Android de gama básica | — | ⏳ Pendiente en dispositivo |

---

## 7. Desviaciones y cambios respecto a los documentos

| # | Qué cambió | Por qué | Dónde quedó documentado | Estado |
|---|---|---|---|---|
| 1 | El plan §1 y CLAUDE.md daban por hechos `Failure`, `AppUser`, `ProgressEvent` y los README de las features | No estaban en el repositorio | Plan §1 · CLAUDE.md | Corregido |
| 2 | Nuevo `NotFoundFailure` | IDs inexistentes | ARCHITECTURE §2.3 · `core/README.md` | Pendiente de aprobación |
| 3 | `LessonStep` suma `moreInfo` (nivel 2) y `altText` | Dos niveles de lectura y lector de pantalla | DATA_MODEL | Pendiente de aprobación |
| 4 | La trivia es un tipo de juego: `TriviaConfig(lessonId)` | Listarla en Zona de juegos sin que `games` importe `learning` | DATA_MODEL Game · API_CONTRACTS §2.1 | Pendiente de aprobación |
| 5 | Las lecciones viven en Inicio → Explora | El §13 no las ubica | §4 de este documento | Pendiente de revisión |
| 6 | RF-09 queda reemplazado por D2 | Decisión D2 | Requerimientos, RF-09 | Decidido |
| 7 | Reintentos acotados en Riverpod | Riverpod 3 reintenta 10 veces (unos 40 s) | ADR-0011 | Propuesta |
| 8 | Raíces de composición | Dónde se crean los providers | ADR-0012 | Propuesta |
| 9 | En web la app arranca sin Firebase | No hay config web | `lib/main.dart` · TESTING_DEPLOYMENT §3 | Temporal: lo resuelve F0.1 |
| 10 | Misiones sin barra de avance | Faltaba la sesión | — | **Resuelto** por ADR-0016: el avance llega en `PlayerProgress` |
| 11 | Lecciones y preguntas de prueba en el fake | Desarrollar con datos del periódico | `firebase/seeds/lessons/` (ADR-0019) | **Resuelto** (2026-11-20): salen del seed y citan al periódico; falta la revisión docente (plan §2.2) |
| 12 | Estados de carga, vacío y error | Faltaban en el wireframe | Estándar, enmienda E-01 | Propuesta |
| 13 | TESTING_DEPLOYMENT nombraba los proyectos `guardianes-rio-dev/prod` | Los reales son `guardianes-del-rio-dev/prod` | TESTING_DEPLOYMENT §3 | Corregido |
| 14 | Las claves de Firebase `dev` salen del repo | Estaban publicadas en GitHub | ADR-0013 · SECURITY.md §6 | **Pendiente restringir o rotar las claves** (siguen en el historial) |
| 15 | Se retira `MissionRepository`: las misiones llegan en `PlayerProgress.missions` | Había dos fuentes de misiones con datos distintos | ADR-0016 · API_CONTRACTS §2.1 · DATA_MODEL Mission | Propuesta |
| 16 | Eco-Datos muestra indicadores editoriales y un estado derivado con su regla, no mediciones | No hay sensores ni proveedor (D5) y el periódico solo trae datos cualitativos | ADR-0016 · requerimientos §6.3 | Propuesta |
| 17 | Reportes locales, en "Recibido", sin foto, sin moderación y sin capa en el mapa | En el modo local no hay API; la firma de Cloudinary existe, apagada (ADR-0023) | ADR-0016 · DATA_MODEL Report | En el modo servidor se resolvió el envío (ADR-0025), la moderación (ADR-0030) y, en `feature/mvp-cierre`, la foto (ADR-0023) y la capa (ADR-0035). El modo local sigue sin moderación |
| 18 | Ranking con guardianes de muestra | No hay ranking real; las cuentas escolares ya existen (ADR-0020) | ADR-0016 · DATA_MODEL Ranking | Temporal hasta F3.3 |
| 19 | Los minijuegos del periódico seguían como "Próximamente" | RF-06 los marca como fase 2 | Este documento · TODOS.md | **Resuelto** (2026-11-20, ADR-0024): se juegan todos |
| 20 | La telemetría de Mapbox se apaga desde `MainActivity.kt` con `TelemetryUtils.setEventsCollectionState(false)`, no con `MapTelemetry` | El plugin 3.35.0 no la expone en Dart y, en el SDK 11.35.0, `MapTelemetry` solo se obtiene de un `MapView` o de un proveedor interno; por dentro hace esa misma llamada | Plan §2.4 · §8.1 de este documento | Hecho en Android; falta iOS |
| 21 | Componentes de formulario (§8.9), `BadgeTile` y `DesignSystemScreen` en `core/widgets/` | Los usan varias features; F0.2 pedía la pantalla de muestra | PROJECT_STRUCTURE §2 | Hecho |
| 22 | La trivia no tiene vidas, aunque RF-06 y el Sprint 5 las piden | Sin rango de edad (D3) se aplica la regla de `child` del plan §2.3 y el criterio "sin presión" del §2.1; equivocarse muestra la respuesta correcta y se sigue | Plan, Sprint 5 | Pendiente: revisar con D3 (vidas que se recargan para `child`) |
| 23 | `game_completed` se registra por actividad | Dos actividades del mismo juego compartían ID y la segunda no puntuaba | ADR-0017 · API_CONTRACTS §3.2 | Propuesta |
| 24 | `Game` es la página de una zona y contiene actividades; los juegos salen de `assets/content/games.json` | El modelo anterior no podía cargar `A5`, `B4` ni `C7` | ADR-0018 · API_CONTRACTS §2.1 · DATA_MODEL | Propuesta |
| 25 | Algunos textos del sistema se leían en inglés con el lector de pantalla | La app no cargaba las traducciones de Material | `lib/app.dart` (`es_EC`) · `test/app_test.dart` | **Resuelto** (2026-11-19); falta oírlo con TalkBack |
| 26 | Las lecciones serían una colección sembrada desde el periódico, no una vista sobre `sections[]` (premisa P3 del diseño de estandarización) | La vista ya es la ficha de sector, y `sections[]` no tiene nivel 1 ni preguntas | ADR-0019 | Propuesta (decide Josué) |
| 27 | Los reportes se crean con `POST /reports/new`, no `POST /reports`; el ID lo genera la app y el documento es `reports/{uid}_{id}` | `GET /reports` queda para el listado; reenviar sin conexión no debe duplicar | ADR-0025 · API_CONTRACTS §4 · DATA_MODEL Report | Propuesta |
| 28 | La regla de `reports` deja leer solo los propios, no los `approved` como decía SECURITY | El documento trae el `uid` (regla 7); la capa del mapa necesita un modelo público | ADR-0025 · SECURITY §3 · ADR-0035 | Propuesta: la capa lee `publicReports` |
| 27 | Hay dos motores de Gotas XP: el del backend (modo servidor) y el simulado (modo local) | El modo local sigue sirviendo para la web de desarrollo, las pruebas y las demos sin red | ADR-0020 · ADR-0022 · `firebase/seeds/app/progress_cases.json`, que corren los dos | Propuesta |
| 28 | Firestore guarda sectores y juegos con la forma de la app, filtrados por privacidad y con `schemaVersion` | El seed crudo saltaba el filtro de la exportación, y los juegos crudos se leían sin error pero sin sus trivias | ADR-0021 · DATA_MODEL §5 | Propuesta |
| 29 | `POST /events` todavía no valida el `refId` de lecciones y trivias ni recalcula su puntaje | Las lecciones aún no están en Firestore | ADR-0022 · API_CONTRACTS §3.4 · TODOS.md | Corregido en `main` (#36) salvo el puntaje: el backend valida el `refId` y las respuestas, y la trivia sigue sin puntuarse en el servidor hasta D6 (TODOS) |
| 30 | La fecha del ID es la del teléfono, pero los puntos y las misiones cuentan el día en que el backend procesa el evento, que acepta fechas de hasta 7 días atrás (D7) | Los resultados pueden esperar sin red | ADR-0022 · API_CONTRACTS §3.2 | Propuesta |
| 31 | Laberinto, encuentra los errores, une con líneas y reto visual se juegan sin la ilustración del periódico, con una adaptación escrita en el overlay (`play`); el detective, con opciones en vez de respuestas abiertas | La app no tiene esas ilustraciones, y una respuesta abierta de un niño no se puede corregir ni conviene guardarla | ADR-0024 · `firebase/seeds/app/game_overlay.json` | Propuesta; falta la revisión docente |
| 32 | Las letras de la sopa miden unos 25 a 360 de ancho, por debajo del mínimo de 44 | Una grilla de 13 × 13 no cabe de otro modo. El tablero entero es el control: se arrastra o se toca la primera y la última letra, y hay una pista | ADR-0024 · checklist §6 | Aceptado; probarlo con niños |
| 33 | El Limpiador de Ríos no viene del periódico: va en la página propia `GDR`, sin zona y destacada | Lo piden el estándar (§13) y RF-06 ("Atrapa la basura"), y no conviene atribuírselo al taller | ADR-0024 · `firebase/seeds/app/app_games.json` · DATA_MODEL | Propuesta; hay que recargar `dev` para que `POST /events` lo acepte |
| 34 | `RewardSummary` y los widgets de recompensa pasan de learning a `core/` | Los usan learning y games (regla 4) | ADR-0024 · `core/README.md` | Propuesta |
| 35 | El "Saber más" de cada lección es el texto del periódico que cita el paso, de 33 a 95 palabras, y ya no un resumen escrito a mano | Así el periódico no se copia a mano y cada paso tiene su fuente (ADR-0019) | ADR-0019 · DATA_MODEL LessonStep | Propuesta; revisar con docentes si es largo para el nivel 2 |
| 36 | El `source` de una lección puede citar la portada (`home`) y, en las preguntas, una actividad de juego, además de una sección de sector | Las seis causas de las inundaciones están en la portada, y cuatro preguntas salen del quiz de A5 y del verdadero o falso de C7 | ADR-0019 (Implementación) · DATA_MODEL · `firebase/seeds/README.md` | Propuesta |
| 37 | El público pasa a jóvenes y público general; sale el enfoque infantil (checklist infantil, contenido en dos niveles, rango de edad, vista docente y familia) | Decisión del grupo | ADR-0026 · plan §2 · estándar E-02 | Aceptada |
| 38 | Las cuentas las crea cada persona (correo con verificación o Google); se quita la cuenta escolar creada por un admin | Sin enfoque infantil no hay consentimiento del representante (D3 descartada) | ADR-0026 · ADR-0020 · SECURITY §1 | Aceptada; código en `feature/auth-cuentas` |
| 39 | Un invitado solo lee; reportar, jugar y ganar Gotas XP piden cuenta, y reportar, el correo verificado | Antes un invitado podía reportar (ADR-0025) y sumar puntos | ADR-0026 · API_CONTRACTS §3 y §4 | Aceptada; código en `feature/auth-cuentas` |
| 40 | Roles `user`, `moderator` y `admin`, en vez de `child`, `teacher`, `parent` y `admin` | Sin enfoque infantil | ADR-0026 · SECURITY §2 | Reemplazada por ADR-0029: quedan `user` y `admin` |
| 41 | `AccountRepository` y sus use cases viven en `core/`, no en `features/profile/` como decía el plan | Los usan la Bienvenida (al registrarse), Inicio (el alias) y Perfil, y una feature no importa a otra (regla 4) | API_CONTRACTS §2.1 · `core/README.md` | Propuesta |
| 42 | El alias inicial lo propone el servidor en `POST /me` (fauna de Loja y cuatro cifras, como `Colibrí 4821`), no la app | Así la regla del alias vive en un solo lugar (regla 8) y la app no envía nada | API_CONTRACTS §4 · `backend/app/services/alias.py` | Propuesta; matizada por la 57 |
| 43 | "Eliminar mi cuenta" está en `AccountRepository.deleteAccount` (`DELETE /me`) y luego cierra la sesión; `SessionRepository` no tiene `deleteAccount`. Suma `watchUser`, `refreshUser` y `supportsGoogleSignIn` | El borrado lo hace la API con el Admin SDK, sin pedir que la persona vuelva a entrar; la app solo necesita saber cuándo cambia la verificación | API_CONTRACTS §2.1 | Propuesta |
| 44 | El correo verificado solo se pide para reportar; jugar, misiones e insignias piden una cuenta | Es lo que exige el backend (ADR-0026, decisión 4): `POST /events` acepta una cuenta sin verificar | ADR-0026 · `core/navigation/app_router.dart` | Propuesta |
| 45 | En el modo local no se pide cuenta para nada | No hay cuentas sin Firebase y el progreso se queda en el teléfono (ADR-0015) | `CheckAccountAccessUseCase` | Propuesta |
| 46 | Un invitado en el modo servidor recibe `EventStatus.notCounted`: la app no guarda ni envía su evento, y `POST /progress/refresh` también le responde 403 | Sin cuenta no hay progreso, y la cola no debe reintentar un 403 para siempre | API_CONTRACTS §3 y §4 | Propuesta |
| 47 | Entrar con correo desde un invitado, o con una cuenta de Google que ya existía, deja huérfano al usuario anónimo en Auth | Vincular solo sirve al crear la cuenta; el invitado no tiene datos | TODOS.md | Temporal |
| 48 | La pestaña Jugar pasa a llamarse Retos, con el mismo lugar, la misma pantalla y las mismas rutas (`/jugar`) | D11: los juegos se reorientan a la concientización para jóvenes y adultos | ADR-0028 · enmienda E-03 del estándar | Propuesta |
| 49 | Cinco actividades del periódico dejan de ofrecerse: el laberinto, une con líneas, el reto visual, el detective y encuentra los errores. Se marcan `retired` en `app/game_overlay.json`: el seed conserva su texto, pero no se exportan, y el backend deja de aceptar su `game_completed` | Eran adaptaciones de ilustraciones con tono infantil; el detective y los errores se rehacen en "¿Esto se reporta?" y "Mitos y datos" | ADR-0028 | Propuesta |
| 50 | Cada tarjeta y pregunta de los retos propios cita su fuente (`source`), y el exportador agrega `sourceLabel`. Un dato que el periódico solo trae en una infografía, como el 40 % de agua tratada de C6, no se usa como número | Que los datos de un reto se puedan verificar contra el periódico | ADR-0028 · DATA_MODEL | Propuesta |
| 51 | El Limpiador tiene contrarreloj (60 s, tocar un ser vivo resta 3) y un récord por cuenta que se guarda en el teléfono, nunca en el backend ni como Gotas XP. Se mantiene el modo sin tiempo | E-02 quitó la regla de temporizadores apagados; el modo sin tiempo queda por accesibilidad | ADR-0028 · plan §2.1 | Propuesta |
| 52 | `SCHEMA_VERSION` pasa a 3 | Hay tipos y `play` nuevos: una app vieja no los sabría leer de Firestore, y esta no debe leer el contenido viejo de `dev` | ADR-0021 · ADR-0028 | Hecho; hay que recargar `dev` |
| 53 | Las preguntas de las dos trivias se reescriben para jóvenes y adultos, con su fuente. La lección del Malacatos ya no dice "con una persona adulta" | El público nuevo (ADR-0026) y la enmienda E-02 | `firebase/seeds/lessons/` · ADR-0028 | Falta la revisión docente |
| 54 | Sin rol `moderator`: un `admin` hace todo lo de administración | Nadie usaba `moderator` porque la moderación todavía no existe | ADR-0029 · SECURITY §2 | Propuesta |
| 55 | ~~`GET /reports/all` deja ver a cualquier sesión todos los reportes, también los sin moderar~~ | Resuelta el 2026-12-03: la ruta se retiró (ADR-0030) | ADR-0030 · regla 7 | Cerrada |
| 56 | Un juego deshabilitado sigue apareciendo en Retos y sumando con `POST /events` | El campo `enabled` ya existe, pero la app y el motor todavía no lo leen | ADR-0029 · TODOS.md | Corregido en `feature/mvp-cierre` (`b615f45`) |
| 57 | El apodo lo elige la persona al registrarse ("Crear cuenta" con correo o con Google) y el invitado se llama "Anónimo" | Lo pidió el equipo: el nombre que se ve en Inicio, Perfil y el ranking es el que la persona eligió. La app revisa largo y caracteres antes de crear la cuenta y lo guarda con `POST /me` y `PATCH /me`, sin cambiar el contrato; la API sigue validándolo. `POST /me` conserva el alias propuesto como respaldo (Google desde la Bienvenida o "Necesitas una cuenta", o si el `PATCH` falla). Una cuenta cuyo perfil no llegó se muestra como "Guardián", y Perfil avisa con "Intentar otra vez" | ADR-0026 · API_CONTRACTS §4 · `core/domain/usecases/session_usecases.dart` · `core/data/account/` | Propuesta; código en `feature/auth-apodo-registro` |
| 58 | Las alertas de crecida salen a cualquier hora, aunque el plan prohíbe notificaciones de 20:00 a 07:00 | Son un aviso de seguridad; los recordatorios siguen respetando el horario | ADR-0031 · plan §2.3 | Propuesta |
| 59 | Las alertas van por un tema de FCM (`flood-alerts`, o el de la zona elegida desde ADR-0037), sin `POST /notify/register` ni tokens guardados, y se leen de `alerts/`, no de la bandeja `notifications/{uid}` | Es un aviso para todos: no hace falta identificar el teléfono (minimización, regla 7) | ADR-0031 · ADR-0037 · API_CONTRACTS §2 y §4 | Propuesta |
| 60 | La fuente es el caudal modelado de GEOGLOWS, no sensores. HydroMet (UNL) y CKAN se descartaron | HydroMet no tiene API pública y CKAN solo tiene datos estáticos | ADR-0031 · API_CONTRACTS §5.1 | Propuesta |
| 61 | La regla de `alerts/` pide sesión (`signedIn()`), no lectura abierta | Igual que el resto del contenido; la app siempre tiene sesión, aunque sea de invitado | ADR-0031 · `firestore.rules` | Propuesta |
| 62 | Las alertas suman una segunda fuente, las advertencias oficiales del INAMHI en CAP; el ECU 911 y la SGR no se integran | El INAMHI publica CAP 1.2 abierto; el ECU 911 y la SGR no tienen una fuente legible por máquina | ADR-0032 · API_CONTRACTS §5.2 | Propuesta |
| 63 | *(ui)* Refinamiento de UI sin cambiar comportamiento: sombras sin recortar en lo tocable; regreso más grande (flecha en un círculo y el nombre a 14) con área de 44, y Alertas de crecida con regreso; Retos en una columna a 360 con el texto al 130 %; destinos de Perfil en una lista (`GdrNavList`); grupos de tarjetas en sector y cuenca; "Juegos" → "Retos" en Inicio. El detalle, en el registro de implementación | La auditoría (14/20) encontró defectos de acabado y medidas pensadas para 390 aplicadas a 360 | `docs/ui-refinamiento/` · enmiendas E-04 y E-05 del estándar | Propuesta; revisan Josué (`games`) y Cody (`rivers`, `water_quality`) |
| 64 | *(fotos)* Las fotos de los ríos van empaquetadas en la app (`photos[]` en `rivers.json`), no como `imageUrls[]` en Firestore. Solo CC0, CC BY o CC BY-SA, con crédito, y el Zamora queda sin fotos | Los ríos ya viajan solo en el empaquetado. No hay ninguna foto libre del Zamora en Loja: las que hay son de río abajo o NC | ADR-0033 · DATA_MODEL River · estándar E-06 | Propuesta |
| 65 | *(cierre)* La capa del mapa lee la colección `publicReports`, que escribe el backend al moderar, y no `GET /reports` | La API todavía no está en Render y la regla 8 pide leer con el SDK; la copia no trae `uid`, descripción ni foto | ADR-0035 · DATA_MODEL PublicReport · SECURITY §3 | Propuesta |
| 66 | *(cierre)* El aviso de un reporte va al tema opaco de la cuenta; `POST /notify/register` se retira y no se guardan tokens | Lo decidió el equipo el 2026-12-04: un HMAC con secret no deja adivinar el tema de otra cuenta | ADR-0034 · API_CONTRACTS §4 · SECURITY §8 | Propuesta |
| 67 | *(cierre)* La foto del reporte solo la ve la moderación y no se publica en el mapa; en Cloudinary se llama `reports/{uid}/{id}` | Privacidad de menores (regla 7), y reintentar o borrar sabe cuál es la foto | ADR-0023 · DATA_MODEL Report · SECURITY §4 | Propuesta |
| 68 | *(niveles)* 10 niveles con nombres del agua (Gota a Leyenda del río) en lugar de los 6 «Explorador de …»; «Nivel 4 · Explorador de Cobre» del estándar §10 queda solo como formato. Repetir preguntas, trivias y retos suma hasta 100 Gotas XP por día, y `progress/{uid}` publica `levels` y `repeats` | Con la economía actual se llegaba al último nivel en días, y repetir daba más que aprender algo nuevo | ADR-0036 · DATA_MODEL `progress/{uid}` y `config/gamification` · API_CONTRACTS §3.4 | Propuesta; revisan Alberto (D6) y Cody (exportador) |
| 69 | *(info)* El botón central de la barra es Reportar, no Escanear; las rutas de reportes salen de Mapa (`/reportes/...`) | Reportar es la acción principal (ADR-0026) y Escanear estaba en "Próximamente" (D1). Escanear vuelve cuando se apruebe D1 | ADR-0037 · enmienda E-07 | Propuesta |
| 70 | *(info)* Se borran `/inicio/escanear`, `/inicio/qr-completado`, `/inicio/misiones/:id/recorrido` y el ranking de muestra (`/perfil/ranking`, D12) | Rutas sin salida (H12): no se enlazaban o solo decían "Próximamente" | ADR-0037 | Propuesta |
| 71 | *(info)* Las alertas de crecida pasan a `core/`; Eco-Datos las muestra con "Qué hacer", Inicio y el mapa avisan de la vigente y Perfil solo guarda la preferencia | La información de inundaciones estaba en tres pestañas sin enlazarse (H3); la regla 4 no deja que Eco-Datos importe notifications | ADR-0037 · TRAZABILIDAD §4 | Propuesta |
| 72 | *(info)* Inicio y Perfil muestran "Mis reportes" con un widget que les pasa el router (ranura), sin importar la feature reports | Regla 4; el router ya es la única pieza de `core/` que importa features (ADR-0012) | ADR-0037 · `core/navigation/app_router.dart` | Propuesta |
| 73 | *(info)* Misiones pasa a Retos (`/jugar/misiones`) y la trivia de una lección se queda en Inicio, con regreso a Lecciones | Misiones tenía dos casas (H6) y la lección saltaba de pestaña (H4) | ADR-0037 · enmienda E-07 | Propuesta |
| 74 | *(info)* Perfil se divide en Perfil y "Cuenta y privacidad" (`/perfil/cuenta`), con los avisos de crecida en `/perfil/cuenta/avisos` | Perfil mezclaba progreso, cuenta, seguridad y administración (H8) | ADR-0037 | Propuesta |
| 75 | *(info)* Avisos de crecida por zona: temas `flood-alerts-{sur,centro,norte}` además de `flood-alerts`, canal de Android `flood_alerts` de importancia alta y aviso con la app abierta | La idea H11 del análisis; la zona la elige la persona y no se usa su ubicación; el backend no la guarda y FCM solo sabe a qué tema está suscrito el token, sin `uid` ni cuenta (regla 7) | ADR-0037 · API_CONTRACTS `POST /notify/flood-check` | Propuesta; falta probarlo en un teléfono |
| 76 | *(info)* Se aplicó sin la aprobación de los dueños ni de los tres | Lo pidió Alberto el 2026-12-04 ("aplica todo sin aprobación"), con la revisión del subagente de arquitectura | ADR-0037 · TODOS, "Los tres" | Pendiente de aprobación |
| 77 | *(ambientales)* Un reto puede citar, además del periódico, una fuente oficial con `{"externalId": id}`, que apunta a `app/external_sources.json`. Solo se aceptan https de `*.gob.ec` o `faolex.fao.org`, con la fecha de revisión y lo que respalda la fuente. La app muestra "Fuente oficial" y "Ver la fuente" | El periódico no trata las pilas ni las medicinas; el dato tiene que seguir siendo verificable (ADR-0028) | ADR-0038 · DATA_MODEL `games/{gameId}` | Propuesta; revisa Cody (exportador) |
| 78 | *(ambientales)* `SCHEMA_VERSION` pasa a 4 | Tres tipos y `play` nuevos y `sourceUrl`: una app con el esquema 3 no los sabría leer | ADR-0021 · ADR-0038 | Hecho, en `main` (#37); hay que recargar `dev` |
| 79 | *(ambientales)* Dos retos más con tiempo: "Destapa el puente" (60 s) y "Antes de que llegue al río" (12 s por objeto). Los dos tienen el modo "Sin tiempo" | La presión del tiempo es parte del mensaje (la basura se acumula, el objeto llega al río); el modo sin tiempo queda por accesibilidad, como en el Limpiador | ADR-0038 · plan §2.1 | Propuesta |
| 80 | *(revisión de la app)* `GdrRow` apila las métricas cuando una no cabe en su columna sin partir una palabra | Con el texto al 130 %, las fichas del río y del sector partían palabras ("registrada-s") | E-08 del estándar · §8.17 | Propuesta |
| 81 | *(caudal)* Eco-Datos muestra el caudal que calcula un modelo, siempre como "Estimado", en lugar del "Pronto" de los sensores | La app ya consultaba ese pronóstico para las alertas y lo descartaba. RF-05 pide el estado del agua, y ADR-0016 no deja inventar mediciones | ADR-0039 · API_CONTRACTS §5.1 · DATA_MODEL `riverFlows/{tramo}` | Propuesta; revisan Cody y Alberto |
| 82 | *(caudal)* En el modo local, la app le pide el caudal a GEOGLOWS, aunque la API externa solo la debía conocer el backend | Sin backend no hay quien lo guarde. La petición no lleva clave ni ningún dato de la persona | ADR-0039 · ARCHITECTURE §2.1 · SECURITY §8 | Propuesta |
| 83 | *(caudal)* El gráfico marca el máximo, no el último punto (estándar §7.3), y los litros van sin punto de miles | En un pronóstico importa el máximo, y "7.100 litros" al lado de "7.1 m³/s" parece el mismo número | Estándar, enmienda E-09 | Propuesta |
| 84 | *(caudal)* `GdrScreen` separa para el lector de pantalla los textos y los botones de cada bloque | Los recibía como un solo elemento, y tocar cualquier texto abría el botón | `core/widgets/gdr_common.dart` · `gdr_screen_test.dart` | Hecho; falta oírlo con TalkBack |
| 85 | *(caudal)* HydroMet (UNL) se enlaza, pero la app no toma datos de su página | Mide con sensores el nivel del agua y el caudal, y es de acceso libre desde junio de 2026, pero no se encontró una API pública | ADR-0039 · TODOS | Propuesta |
| 86 | *(caudal)* En el modo local, la app calcula las alertas de crecida con la misma regla que el backend | Sin backend nadie crea `alerts/`, y el modo que hoy funciona no avisaba nunca. La regla 8 pide no duplicar lógica: se acepta solo en el modo local, con los umbrales como datos y pruebas en los dos lados | ADR-0040 · regla 8 de CLAUDE.md · ARCHITECTURE §2.1 | Propuesta; revisan los tres |
| 87 | *(caudal)* El contrato del caudal, sus entidades y sus repositorios pasan de `water_quality` a `core/` | Los usan las alertas, que viven en `core/` (regla 4) | ADR-0040 · API_CONTRACTS · PROJECT_STRUCTURE | Propuesta; revisan los tres |
| 88 | *(caudal)* En el modo local con Firebase, las alertas ya no se leen de `alerts/` | Las crea el backend, y ese modo no lo tiene: en `dev` la colección está vacía mientras el cron no escriba | ADR-0040 | Propuesta |
| 89 | *(caudal)* El carrusel no sigue el patrón de filtros del estándar para elegir el río | Lo pidió Josué, parecido al de HydroMet; la foto lleva una capa sólida y no un degradado (§3.4) | Estándar, enmienda E-10 | Propuesta; revisa Alberto (sistema de diseño) |
| 90 | *(UI)* Eco-Datos ya no empieza siempre por las alertas: van primero solo con una alerta vigente o si no cargan | Con los ríos tranquilos, la pantalla empezaba diciendo que no pasa nada, y el río aparecía recién en la segunda pantalla | ADR-0041 (cambia ADR-0037) · enmienda E-11 | Propuesta; revisan los tres |
| 91 | *(UI)* Las lecciones, los retos y las misiones especiales van en filas, no en una tarjeta cada uno, y Retos deja la retícula de dos columnas | Las listas medían entre 2470 y 3560 px a 360 de ancho; ahora, entre 1610 y 1970 | ADR-0041 · enmienda E-11 (reemplaza la retícula de E-04) · estándar §9, patrón Listado / Hub | Propuesta; revisan Alberto y Josué |
| 92 | *(UI)* El avance de Lecciones es de todas las lecciones, no por zona, y ninguna lección ni reto dice si ya se terminó | El progreso solo trae conteos. Marcar cada uno cambia el contrato del progreso | ADR-0041 · TODOS ("Los tres") | Pendiente de decidir |
| 93 | *(UI)* En Eco-Datos, qué hacer y el 911 van una sola vez, en un recuadro al final de las alertas, y no en cada alerta vigente | Se repetían cuatro veces el consejo y dos el botón: lo repetido se termina saltando. Sigue siendo de primer nivel (principio 4 del estándar) | ADR-0042 (cambia ADR-0040) · enmienda E-12 | Propuesta; revisan los tres |
| 94 | *(UI)* Inicio ya no sigue todo el patrón Dashboard del estándar §9: sin río destacado ni accesos rápidos | Repetían "Los ríos hoy", el mapa y la barra | ADR-0042 · enmienda E-12 | Propuesta; revisan los tres |
| 95 | *(UI)* En Eco-Datos, el caudal, las alertas y el periódico ya no van uno debajo del otro, sino en pestañas del río elegido; el caudal muestra un tramo a la vez, y el título de la sección ya no lleva "Estimado" | Aun con el primer recorte, la pantalla medía 3,8 pantallas y mostraba todo a la vez, aunque se hubiera elegido un río. Una alerta vigente sigue arriba, fuera de las pestañas, y la nota del caudal sigue diciendo que es un modelo | ADR-0042 (cambia el orden de ADR-0041) · enmienda E-13 (cambia E-09 a E-12) | Propuesta; revisan Cody, Alberto y los tres |

---

## 8. Verificación en teléfono y emulador

**Teléfono:** Pixel 8, Android 17 (API 37), texto del sistema al 115 %, APK `debug` arm64. **Emulador:** AVD `Pixel_7`, Android API 37, x86_64, 411 de ancho, y además 360 × 640 con el texto al 130 %. La app se manejó con toques por `adb` y capturas de pantalla. El Pixel 8 no es de gama básica: esa prueba sigue pendiente (plan §2.5).

### 8.1 Mapa con Mapbox (SDK 11.35.0, 2026-11-18)

**Por qué salía el respaldo esquemático:** el `MAPBOX_TOKEN` del `.env` estaba copiado con el prefijo y la firma repetidos, Mapbox respondía 403 y la app mostraba el esquemático, que era lo correcto. Se reprodujo con `main` y se corrigió en el `.env` local, que no va al repositorio: cada integrante debe revisar el suyo. Ahora la app avisa en el log si el token no tiene la forma `pk.<carga>.<firma>`.

| Qué se probó | Pixel 8 | Emulador |
|---|---|---|
| Mapa real con los 3 ríos y los 13 hitos | ✅ | ✅ |
| Tocar un hito: panel y hito centrado sobre el panel | ✅ | ✅ Corregido: quedaba detrás del panel |
| Tocar un río: panel y encuadre sobre el panel | ✅ | ✅ Corregido por la misma causa |
| Acercar, alejar y "Ver todos los ríos" | ✅ Acercar y ver todos; alejar se tocó, sin captura propia | ✅ Corregido: los 13 hitos no cabían sobre el panel |
| Filtros: Inundación (11), Contaminación (13) y Deslaves (4), con los demás hitos atenuados | ✅ | ✅ |
| Panel: arrastrar, elegir de la lista, abrir la ficha y volver con "atrás" conservando lo elegido | ✅ | ✅ |
| 360 × 640 con texto al 130 % | No aplica | ✅ Corregido: el panel tapaba el mapa y "Malacatos" se cortaba |
| Sin red ni caché: mapa esquemático, que se puede mover y tocar | ✅ | ✅ |
| Sin red, con caché: Mapbox abre con lo guardado | ✅ | ✅ |
| Se pierde la red con el mapa abierto: sigue respondiendo | ✅ | ✅ |
| Vuelve la red en la misma sesión | 🟡 Sigue el esquemático hasta reabrir la app | 🟡 Igual |
| Telemetría apagada al abrir la app: el SDK informa `TurnstileEventsOnly` | ✅ | ✅ |

Mapbox sigue enviando el evento de usuario activo con el que factura: no se puede apagar. La telemetría de iOS sigue pendiente.

### 8.2 Recorrido completo en el Pixel 8 (2026-11-18)

Se hizo dos veces: una antes de integrar las ramas y otra sobre el código final. La segunda repitió todo salvo la entrada por "Ya tengo cuenta escolar", las pestañas del sector, "Saber más", el álbum de insignias y el texto libre del reporte, que se vieron en la primera. La hoja de cuenta escolar se corrigió después y quedó cubierta por `welcome_test.dart`. Ninguna pasada tuvo cierres inesperados.

| Paso | Qué se comprobó | Resultado |
|---|---|---|
| Bienvenida | "¡Empezar aventura!" y "Ya tengo cuenta escolar" entran a Inicio | ✅ |
| Inicio | Avance, río destacado, mapa, reto diario, accesos y "Generar reporte" | ✅ |
| Mapa | Lo de §8.1 | ✅ |
| Río y sector | Detalle del río, ficha del sector, pestañas y vuelta con "atrás" | ✅ |
| Lección | 4 pasos, "Saber más", preguntas, error amable y +186 Gotas XP con sus logros | ✅ |
| Trivia y resultado | 3 preguntas, una fallada, +20 Gotas XP y revisión de respuestas | ✅ |
| Zona de juegos | 2 trivias jugables y 8 minijuegos "Próximamente" | ✅ | *(2026-11-18; desde el 2026-11-20 se juegan todos)*
| Misiones | Desde Inicio y desde Perfil, con el reto diario cumplido | ✅ |
| Perfil | 206 Gotas XP, nivel 2, cifras, insignias y puesto 5 en el ranking | ✅ |
| Reporte | Botón bloqueado hasta completar, teclado sin tapar el campo, confirmación y seguimiento | ✅ |
| Reabrir la app | Conserva el avance y no repite la Bienvenida | ✅ |
| APK `release` | Bienvenida, Mapbox, Zona de juegos y trivia abren, con la telemetría apagada | ✅ |

**Sin probar:** Android de gama básica, TalkBack con el dispositivo e iOS.

### 8.3 Diferencias con las capturas de Figma aprobadas

Comparación con las pantallas compartidas el 2026-11-18. No se cambiaron en este sprint.

| Pantalla | Figma | App | Motivo |
|---|---|---|---|
| Inicio | Caudal "En vivo" | Río destacado editorial | Sin proveedor de datos (D5) |
| Zona de juegos (Retos desde ADR-0028) | Métricas, desafío diario y retícula con dificultad | Métricas (retos terminados y Gotas XP), el reto destacado, los retos del río y los juegos del periódico por zona, con dificultad y Gotas XP (2026-11-25) | El desafío diario está en Inicio y en Misiones. La captura usa "pts" y la pestaña Misiones, contra D9 y D2; la pestaña se llama Retos (enmienda E-03) |
| Perfil | "Puntos de juego" aparte de XP y "Mis contribuciones" | Gotas XP, cifras, insignias y accesos | Una sola economía (D9) |
| Reportes | Foto, ajuste en el mapa y caso resuelto | Sector y descripción, en "Recibido" | Sin firma de fotos ni moderación |
| Escáner y tótem | Pantallas completas | "Próximamente" | D1 sin decidir |

### 8.4 Modo servidor en el emulador de Android (2026-11-19)

Rama `feature/sprint-estabilizacion-cimientos`, sin credenciales ni cuota:

- **Dispositivo:** AVD `Pixel_7` (API 37, x86_64), manejado por adb.
- **App:** APK `debug` compilado con `API_BASE_URL=http://10.0.2.2:8000` y `FIREBASE_EMULATOR_HOST=10.0.2.2`.
- **Firebase:** los emuladores de Auth y Firestore, con `firestore.rules` y sembrados con `seed_firestore.py --emulator`.
- **API:** `uvicorn` en la misma computadora.

| Paso | Qué se comprobó | Resultado |
|---|---|---|
| Bienvenida | "¡Empezar aventura!" crea un invitado anónimo en el emulador de Auth y entra a Inicio | ✅ |
| Inicio | El progreso sale de `progress/{uid}`: Nivel 1, 0 Gotas XP | ✅ |
| Contenido | Una actividad renombrada en el emulador de Firestore aparece así en Jugar | ✅ |
| Trivia | Las 3 respuestas y la trivia van a `POST /events` (200): +76 Gotas XP, lo mismo que da el modo local con esas reglas | ✅ |
| Repetirla | "Hoy ya sumaste Gotas XP…": `duplicate` y el total sigue en 76 | ✅ |
| API caída | La trivia del Zamora queda pendiente: "Tus Gotas XP se suman cuando vuelva el internet" y el aviso "Sin internet" | ✅ |
| Cerrar sesión con pendientes | Avisa "Tienes 5 avances que todavía no se enviaron…" y deja quedarse | ✅ Corregido: decía "se pierde" con 5 avances |
| Vuelve la API | La cola reenvía sola los 5 eventos, unos 50 s después, y el total pasa a 179 | ✅ |
| Reabrir la app | El invitado se restaura y entra directo a Inicio con 179 Gotas XP (D4) | ✅ |
| `POST /progress/refresh` | Una vez por arranque | ✅ Corregido: cada pantalla con progreso pedía el suyo |
| Privacidad | Perfil dice "Tu avance se guarda con tu sesión y solo tú lo ves" | ✅ |
| Cerrar sesión | Vuelve a la Bienvenida | ✅ |
| Cuenta escolar | Entra con una cuenta creada en el emulador de Auth y ve su propio progreso, no el del invitado | ✅ |

**Sin probar:** contra `dev` (faltan recargarlo y activar los proveedores), con la API desplegada y cortando la red real de un teléfono.

### 8.5 Zona de juegos en el emulador de Android (2026-11-20)

Rama `feature/games-minijuegos`, en modo servidor contra el Emulator Suite:

- **Dispositivo:** AVD `Small_Phone`, de 360 × 640 dp (720 × 1280 px).
- **Firebase:** los emuladores de Auth y Firestore, sembrados con `seed_firestore.py --emulator`, que subió 4 juegos, `GDR` incluido, con `schemaVersion` 2.
- **API:** `uvicorn` en la misma computadora.
- **App:** APK `debug` con `API_BASE_URL=http://10.0.2.2:8000` y `FIREBASE_EMULATOR_HOST=10.0.2.2`.

| Paso | Qué se comprobó | Resultado |
|---|---|---|
| Entrar | Sin el Emulator Suite, el invitado no entra contra `dev`: "Algo no salió bien", porque el modo servidor usa Firebase Auth en cuanto hay config y `dev` no tiene activado el proveedor anónimo (TODOS.md). Con el Emulator Suite, entra | ✅ con emuladores · ⛔ contra `dev` |
| Zona de juegos | Lee los juegos de Firestore: métricas, el Limpiador destacado y la retícula con dificultad y Gotas XP | ✅ |
| Limpiador, con movimiento | "Empezar a limpiar" pone el río en marcha, a unos 43 dp/s | ✅ |
| Limpiador, sin animaciones de Android | El río queda quieto, con los 6 objetos dentro del panel. Tocar el pez dice que es parte del río; con 10 basuras aparece "¡Lo lograste!" | ✅ |
| Resultado | `POST /events` (200) con `GDR-limpiador`: +30 Gotas XP del backend, antes 0 y ahora 30, y la cabecera muestra 30 XP | ✅ |
| Sopa de letras | Arrastrar por la primera columna marca CONTAMINACIÓN. Tocar la primera y la última letra marca TEBAIDA, en diagonal y al revés. Una línea equivocada dice "Ahí no hay una palabra…" | ✅ |
| Desplazar la pantalla | Arrastrar sobre el tablero marca letras y no desplaza: hay que deslizar fuera de él (desviación 32) | ✅ Así está diseñado |

**Sin probar en el emulador:** crucigrama, detective, laberinto, encuentra los errores, une con líneas y reto visual. Se juegan de punta a punta en `game_play_flow_test.dart` y se revisaron en capturas a 360 con el texto al 130 %.

### 8.6 Lecciones en el Emulator Suite (2026-11-20)

Rama `feature/learning-lecciones-seed`, contra los emuladores de Auth y Firestore de la misma computadora:

| Paso | Qué se comprobó | Resultado |
|---|---|---|
| Seed | `seed_firestore.py --emulator` sube 3 lecciones y sus 8 preguntas en `lessons/{id}/questions`, y al releer están todas | ✅ |
| Reglas | `firestore.rules.test.mjs` contra el emulador: con sesión se leen la lección y sus preguntas; sin sesión, no; nadie escribe, ni con `role: admin` | ✅ 23 de 23 |
| Lectura en la app | `FirestoreContentSource` junta cada lección con su subcolección; probado con `fake_cloud_firestore` | ✅ en prueba |

**Sin probar:** la app en el emulador de Android leyendo las lecciones de Firestore (el emulador se cerró antes de instalar la APK) y contra `dev`, que sigue sin recargar.

### 8.7 Reportes en el modo servidor, en el emulador de Android (2026-11-23)

AVD `Pixel_7`, sobre `main` con #13, #14 y #15 (rama `fix/main-post-merge`). Emulator Suite (`auth`, `firestore`) con `--project guardianes-del-rio-dev`, sembrado con `seed_firestore.py --emulator`, y la API local con `uvicorn`. App con `--dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2`.

| Paso | Qué se vio | Resultado |
|---|---|---|
| Entrar como invitado | Sesión anónima; `POST /progress/refresh` 200; Inicio con 0 Gotas XP | ✅ |
| Mapa con Mapbox | Los 13 sectores; el hito El León abre su panel y su ficha | ✅ |
| Reporte con red | "Crear un reporte aquí" (pestaña Cuidados) con el sector elegido; `POST /reports/new` 201; `reports/{uid}_{id}` con `status: received` | ✅ |
| Reporte sin red | Modo avión, wifi y datos apagados: la confirmación dice "Por enviar" y "Se enviará cuando haya internet" | ✅ |
| Vuelve la red | Al abrir "Mis reportes" se reenvía solo (`POST /reports/new` 201), pasa a "Recibido" y hay 2 documentos, sin duplicado | ✅ |
| Seguimiento | Se cambió `status` a `in_review` en el emulador y "Mis reportes" mostró "En revisión" sin recargar | ✅ |

**Observado:** en el modo servidor, la tarjeta "Versión de prueba" de la confirmación y el aviso de privacidad del formulario todavía dicen que el reporte se guarda solo en el teléfono (TODOS). **Sin probar:** contra `dev` (falta recargarlo y desplegar la regla de `reports`) y en un teléfono físico.

### 8.8 Cuentas en el modo servidor, en el emulador de Android (2026-11-24)

AVD `Pixel_7`, rama `feature/auth-cuentas`. Emulator Suite (`auth`, `firestore`) con `--project guardianes-del-rio-dev`, sembrado con `seed_firestore.py --emulator`, y la API local con `uvicorn` apuntando a los emuladores. App con `--dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2`. Se manejó con `adb` (capturas y `uiautomator`).

| Paso | Qué se vio | Resultado |
|---|---|---|
| 1. Bienvenida | Los cuatro caminos: "Crear cuenta", "Continuar con Google", "Ya tengo cuenta" y "Explorar sin cuenta" | ✅ |
| 1. Invitado | Entra a Inicio con 0 Gotas XP; la API no recibe ninguna llamada (ni `POST /events` ni `POST /progress/refresh`) | ✅ |
| 2. Invitado en Jugar y en "Generar reporte" | "Necesitas una cuenta" con el motivo de cada sección y los tres botones | ✅ |
| 3. Crear cuenta desde el aviso | `nube@ejemplo.com`: el `uid` del invitado se conserva y el proveedor pasa a `password`; `POST /me` 201 con el alias "Pava de Monte 2062"; `users/{uid}` = `{alias, role: user, provider, createdAt}`, sin correo; Inicio saluda con el alias | ✅ |
| 4. Reportar sin verificar | "Verifica tu correo"; "Ya lo verifiqué" antes de abrir el enlace dice "Todavía no aparece verificado"; después de abrir el enlace del emulador de Auth, abre el formulario | ✅ |
| 5. Reportar | Textos nuevos ("Estoy en un lugar seguro.", privacidad del modo servidor); `POST /reports/new` 201 con `anonymous: false`; la confirmación dice "Qué pasa con tu reporte" | ✅ |
| Jugar con cuenta | Detective del río completo: `POST /events` 200 y +30 Gotas XP del backend | ✅ |
| 7. Alias | `nube@correo.ec`: `PATCH /me` 422 y "Ese alias no está permitido…"; "Nube Azul": 200 y Perfil e Inicio lo muestran | ✅ |
| 7. Contraseña | "Cambiar contraseña" envía el correo de restablecimiento (`PASSWORD_RESET` en el emulador) | ✅ |
| 6. Salir y entrar con correo | Vuelve "Nube Azul" con sus 30 Gotas XP | ✅ |
| 6. Google | El AVD no tiene cuenta de Google: se abre el alta de cuenta de Google y no se siguió. Al cancelar, vuelve a la Bienvenida sin mostrar error | ⏳ Falta con una cuenta real en un teléfono |
| 8. Eliminar la cuenta | Dos confirmaciones; `DELETE /me` 204 y vuelve a la Bienvenida. **Bug:** la app seguía escuchando `users/{uid}`, lo vio desaparecer y pidió `POST /me`, que creó otro perfil ("Garza 5145"). Corregido en `AccountRepositoryImpl.watchAccount`: solo se pide `POST /me` si el perfil falta desde el primer dato (prueba en `account_repository_impl_test.dart`) | ✅ después de corregir |
| 8. Eliminar, otra vez | Cuenta nueva `borrar@ejemplo.com` creada desde la Bienvenida y eliminada: sin `POST /me` después; no quedan `users`, `progress`, `progress_events`, `reports` ni el usuario de Auth | ✅ |

**Observado:** después de vincular al invitado, `POST /progress/refresh` no se pide hasta volver a entrar (el `uid` no cambia y el progreso no se vuelve a escuchar; TODOS). Las hojas inferiores de Perfil (alias, cerrar sesión, eliminar) se abren dentro de la sección y dejan la barra inferior sin oscurecer, como ya pasaba con "Cerrar sesión". **Sin probar:** Google real, iOS y contra `dev`.

### 8.9 Retos en capturas a 360 de ancho (2026-11-25)

Rama `feature/games-retos-concientizacion`. Una prueba temporal dibujó las pantallas nuevas con el contenido real de `assets/content/games.json`, las fuentes de la app y Lucide, a 360 de ancho y con el texto al 130 %. La prueba no se commitea.

| Pantalla | Qué se comprobó | Resultado |
|---|---|---|
| Retos | La pestaña Retos, el reto destacado ("¿Esto se reporta?"), los retos del río y los juegos del periódico por zona, sin "Próximamente" | ✅ |
| ¿Esto se reporta? | Tres botones de categoría que no se cortan; al equivocarse, dice cuál era sin rojo, explica y cita la fuente ("Comil (C4)"). El resultado ofrece "Hacer un reporte" junto al recordatorio de seguridad | ✅ Se corrigió: "Hacer un reporte" era un segundo botón primario |
| Mitos y datos | La pista para deslizar ("← Mito · Dato →") y los botones | ✅ |
| ¿Cuánto crees? | El deslizador con − y +, y al comprobar, el dato con su fuente | ✅ Se corrigió "¡Justo!: dijiste…" |
| Limpiador | Elegir modo, el HUD del contrarreloj (tiempo, basura y récord) y "Se acabó el tiempo" con reintento y modo sin tiempo | ✅ Se corrigió: el último aviso seguía visible al acabarse el tiempo |

**Sin probar:** en el emulador de Android, contra `dev` (falta recargarlo con `SCHEMA_VERSION` 3) y en un teléfono de gama básica, donde se miden el contrarreloj y el deslizamiento.

### 8.10 Lecciones por sector en capturas a 360 de ancho (2026-12-03)

Rama `feature/learning-lecciones-sectores`. Como en §8.9, una prueba temporal dibujó las pantallas con el contenido real de `assets/content/`, las fuentes de la app y Lucide, a 360 de ancho y con el texto al 130 %. Los sectores salen del catálogo de prueba, con los nombres cortos reales. La prueba no se commitea.

| Pantalla | Qué se comprobó | Resultado |
|---|---|---|
| Explora | Zona Sur, Zona Centro, Zona Norte y Toda la ciudad, en ese orden y con su conteo. Cada tarjeta dice su dificultad y su sector ("Capulí I", "Sauces Norte II"); la de inundaciones, sin sector, dice "Lección" | ✅ |
| Lección de Sauces Norte | El primer paso, "Saber más" y "Paso 1 de 4" | ✅ |
| Trivia de la Puerta de la Ciudad | La pregunta y sus tres opciones, sin cortes | ✅ |
| Misiones | Las 7 misiones, con las 4 nuevas y su "Empezar →" hacia la lección | ✅ Se corrigió "0 / 1 lecciones" y "0 / 1 trivias": con meta 1, el avance va en singular |

**Sin probar:** en un teléfono y contra `dev`, que falta recargar con las lecciones nuevas.

### 8.11 Cuentas con Google real en un teléfono, contra `dev` (2026-12-03)

Pixel 8 por USB, `main` (con #21). `dev` recién recargado con el seed de `main` (`SCHEMA_VERSION` 3) y con las reglas de `main` desplegadas el mismo día. La API corrió en local con `uvicorn` contra el `dev` real (service account, sin emuladores), alcanzada con `adb reverse tcp:8000 tcp:8000`. App con `--dart-define=API_BASE_URL=http://127.0.0.1:8000`, sin `FIREBASE_EMULATOR_HOST`. Los datos se comprobaron con el Admin SDK.

| Paso | Qué se vio | Resultado |
|---|---|---|
| Google en el AVD | Con la SHA-1 de debug de Alberto registrada y `GOOGLE_SERVER_CLIENT_ID` en `.env`, "Continuar con Google" abre el selector de cuentas de Google ("to continue to Guardianes del Río") | ✅ |
| Google en el teléfono | Entrar con una cuenta de Google real crea el usuario en Auth de `dev`, con el correo verificado y sin claims | ✅ |
| Perfil sin la API | Con una instalación anterior que no alcanzaba la API, Perfil decía "Tu cuenta" pero el saludo seguía siendo "Inti": sin `POST /me` no existe `users/{uid}`, y la app no avisa nada | ⚠️ Ver la observación |
| Perfil con la API | `POST /me` 201; `users/{uid}` = `{alias, role, provider, createdAt}`, sin correo ni nombre; Inicio saluda "¡Hola, Martín Pescador 1684!"; `POST /progress/refresh` 200 | ✅ |
| Alias | `PATCH /me` 200 | ✅ |
| Retos con cuenta | "¿Cuánto crees?": `POST /events` 200, `progress_events/{uid}_GDR-estimar_game_completed_20261203`, `progress/{uid}` con `totalPoints` 30, `gamesCompleted` 1 y `streakDays` 1 | ✅ |
| Reportar | `POST /reports/new` 201; `reports/{uid}_{id}` con `category: sewage`, `sectorId: A1` y `status: received` | ✅ |

**Observado:** si la API no responde, una cuenta nueva se queda con el alias de relleno ("Inti") sin ningún aviso. `AccountRepositoryImpl` reintenta `POST /me` cuando otra pantalla vuelve a escuchar la cuenta, y con la API alcanzable se corrigió sola. El selector de Google muestra el ícono de Flutter, porque la app todavía usa el ícono por defecto. **Sin probar:** los correos reales de verificación y de restablecimiento, las plantillas en español de la consola, la SHA-1 de Cody y Josué, la API en Render e iOS.

### 8.12 Alertas de crecida en el modo servidor, en el emulador de Android (2026-12-03)

AVD `Pixel_7` (zona horaria GMT), rama `feature/notifications-alertas-crecida`. Emulator Suite (`auth`, `firestore`) con `--project guardianes-del-rio-dev`, sembrado con `seed_firestore.py --emulator`, que carga `config/flood_watch`. La API corrió con `uvicorn` contra los emuladores y `CRON_KEY` local. La app se lanzó con `--dart-define=API_BASE_URL=http://10.0.2.2:8000 --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` y se manejó con `adb`. El pronóstico es el GEOGLOWS real del día. Para que hubiera alertas, se bajaron a propósito los umbrales en el `config/flood_watch` del emulador: malacatos-centro con `watch` en 1 m³/s, y zamora-norte con `watch` en 1 y `warning` en 2. El seed no cambió.

| Paso | Qué se vio | Resultado |
|---|---|---|
| `X-Cron-Key` | Sin cabecera o con una clave errada: 401 `invalid_cron_key` | ✅ |
| `POST /notify/flood-check` | 5 tramos revisados, 2 creados y ninguno fallido. Se crearon `20261203_malacatos-centro_watch` (pico de 6,5 m³/s el 2026-12-04T03:00Z, el 3 en hora de Ecuador) y `20261204_zamora-norte_warning` (15,7 m³/s); los otros 3 tramos quedaron `quiet`. Ambas alertas tienen `pushedAt`, porque con emuladores el envío va a `LogMessenger` | ✅ |
| Repetir con `flood_check.py --emulator` | Los 2 tramos quedan `skipped`: no se creó ni se reenvió nada, y el script salió con 0 | ✅ |
| Invitado con una sesión vieja | La app recuperó un invitado de una corrida anterior que el emulador de Auth ya no tenía. Firestore respondió `UNAUTHENTICATED` (`INVALID_REFRESH_TOKEN`) y la pantalla mostró "Sin alertas en los últimos 7 días" en lugar de un error | ⚠️ Ver la observación |
| Crear cuenta con correo, sin Google | Datos de la app borrados. Bienvenida → "Crear cuenta" con un correo aleatorio de `example.com`: entra como "Nutria 6471" con 5 Gotas XP por `daily_login` | ✅ |
| Perfil → "Alertas de crecida" | Arriba, el aviso de seguridad. Después, "Alertas recientes 2": Río Zamora (norte) con "Alerta" y "Vigente", y sus 4 sectores (Amable María, Comil, Sauces Norte I y II); Río Malacatos (centro) con "Vigilancia" y "Vigente", y La Tebaida, Supermaxi y El León. Al final, el aviso de que no es oficial y la atribución CC BY 4.0 | ✅ |
| "Activar avisos" | El permiso de Android 13+ aparece solo al tocar el botón. Con "Allow", queda en "Avisos activados" y "a cualquier hora: es un aviso de seguridad" | ✅ |
| "Desactivar avisos" | La hoja "¿Desactivar los avisos?" se abre, y "Mantener activados" la cierra sin cambiar nada | ✅ |
| *(ADR-0032)* INAMHI con el feed real | Con el seed nuevo (`official`), `POST /notify/flood-check` revisó 6 fuentes: los 5 tramos `quiet` y `inamhi` `created`. La advertencia "LLUVIAS Y TORMENTAS ELÉCTRICAS" del 1 de diciembre (mensaje Severe, vigente hasta el 4 a las 19:00) cubre los 11 sectores y creó `20261201_inamhi_warning`, con `official: true`, `notify: true` y `pushedAt`. Al repetir con el script, queda `skipped` | ✅ |
| *(ADR-0032)* Tarjeta oficial | Arriba de la lista, "Alerta", "Oficial · INAMHI" y "Vigente"; "Lluvias y tormentas eléctricas", el plazo de la advertencia y los sectores. Las de GEOGLOWS llevan "Pronóstico", y el recuadro final pasa a "De dónde salen las alertas" | ✅ Se corrigió: el chip "Pronóstico" no se distinguía de la tarjeta, y una advertencia de toda la ciudad listaba los 11 sectores (ahora dice cuántos) |

**Observado:**
- La hora del pico sale en la zona horaria del teléfono. En el AVD (GMT) dice "5 de diciembre a las 00:00"; en un teléfono de Ecuador diría el 4 a las 19:00.
- Con una sesión rechazada por Firestore, la lista muestra la caché vacía como si no hubiera alertas. En la app pasa lo mismo con las otras lecturas.

**Sin probar:**
- la notificación real de FCM, que necesita `dev` y un teléfono;
- iOS (APNs);
- el cron de GitHub Actions;
- un Android de gama básica.

### 8.13 Refinamiento de UI en capturas a 360 de ancho (2026-12-04, rama `feature/ui-refinamiento`)

**Cómo se probó:** un arnés local de `flutter test`, que no se commitea, capturó 33 pantallas del modo local antes y después de los cambios. Se capturaron a 360 de ancho con el texto al 100 % y al 130 %, Retos también a 412, con las fuentes reales y las sombras activadas (`debugDisableShadows = false`; si no, `flutter test` las pinta como bloques).

| Paso | Qué se vio | Resultado |
|---|---|---|
| Sombras de lo tocable | "Río destacado" y Escanear: las esquinas grises cuadradas pasan a ser una sombra suave y redonda | ✅ |
| Retos a 360 y 130 % | Una columna de tarjetas horizontales; a 412, dos columnas con "Jugar →" alineado abajo | ✅ |
| Perfil | Insignias, Misiones y Alertas en una tarjeta con filas; "Cerrar sesión" sigue como botón | ✅ |
| Filtros de Mapa y sector | La última píldora se desvanece en vez de cortarse | ✅ |
| Eco-Datos | "6 de 6" con la unidad entera debajo | ✅ |
| Enlace de regreso | En Eco-Datos, sector, sopa de letras y trivia, la flecha va en un círculo de 32 y el nombre a 14; se lee de un vistazo y no se confunde con el sobretítulo | ✅ |
| `verify.mjs --scope=app` | arch-lint, `dart format`, `flutter analyze` y 471 tests de Flutter en verde | ✅ |

**Sin probar:** el recorrido en un Android físico (respuesta al tacto, el desvanecido al deslizar) y un Android de gama básica.

### 8.14 Fotos de los ríos en capturas a 360 de ancho (2026-12-04, rama `feature/rivers-fotos-libres`)

**Cómo se probó:** como en §8.13, con un test local que no se commitea. Montó la app con el contenido empaquetado real, las fuentes reales y las fotos decodificadas, a 360 de ancho y con el texto al 130 %. Los íconos salen como cuadrados porque ese test no carga su fuente.

| Paso | Qué se vio | Resultado |
|---|---|---|
| Ficha del Malacatos | Galería 3:2 bajo el título: el cauce desde el puente de la calle Colón, con la siguiente foto asomando; debajo, "Foto: Martín Vasco · CC BY-SA 4.0" y el chip "1 de 3" | ✅ |
| Ficha del Jipiro | La laguna con la isla de réplicas, y el crédito "Angel Vázquez · CC BY-SA 3.0", que a 130 % pasa a dos líneas sin desbordar | ✅ |
| Ficha del Zamora | Sin galería: arranca con la tarjeta héroe, igual que antes | ✅ |
| Visor | "Foto 1 de 3", "Cerrar", la foto completa y debajo el texto alternativo, el autor, la licencia con su enlace, la fuente y "Cambios: Reducida para la app" | ✅ |
| Inicio | "Río destacado" con la portada en 16:9 y su crédito arriba del chip | ✅ |
| `verify.mjs --scope=all` | arch-lint, ruff, `export_app_content --check`, `seed_firestore --dry-run`, `dart format`, `flutter analyze` y los tests de Flutter en verde. pytest: 505 pasan y falla 1 intermitente que no viene de este cambio (`test_alias.py::test_a_proposed_alias_always_passes`, ver TODOS); al repetirlo, en verde | ✅ |

**Sin probar:** deslizar y hacer zoom en un Android físico, y el peso en memoria en un Android de gama básica (el `cacheWidth` decodifica al ancho en pantalla).

### 8.15 Niveles del río en capturas a 360 de ancho (2026-12-05, rama `feature/gamification-niveles`)

**Cómo se probó:** como en §8.13, con un test local que no se commitea. Montó la app con el `gamification.json` real, las fuentes de la app y Lucide, a 360 de ancho y con el texto al 130 %, y el progreso del modo local.

| Paso | Qué se vio | Resultado |
|---|---|---|
| Niveles, en el nivel 3 con 20 Gotas XP repetidas hoy | La tarjeta "TU NIVEL · Nivel 3 · Quebrada" con su descripción, "335 / 500" y "Te faltan 165 Gotas XP para el Nivel 4 · Arroyo."; "Lo nuevo siempre suma" con "Hoy llevas 20 de 100."; los 10 niveles con Logrado, Tu nivel (resaltado) y Por lograr; "Cómo ganar Gotas XP" con 7 filas, de "+30 Gotas XP" a "+50 a +100 Gotas XP" | ✅ La recompensa se pasó debajo del nombre: a 130 %, "+50 a +100 Gotas XP" desbordaba la fila por 21 px |
| Inicio en el nivel 1 | "Te faltan 95 Gotas XP para el Nivel 2 · Vertiente." y "Ver niveles →" en la tarjeta héroe | ✅ "Nivel" y su número se partían en dos líneas: ahora van unidos con un espacio de no separación |
| Subir al nivel 2 | La hoja con el medallón lima, "¡Subiste de nivel!", el chip "Nivel 2 · Vertiente", la descripción, el siguiente nivel, "Seguir" y "Ver los niveles" | ✅ |
| Perfil | La tarjeta con lo que falta, las 8 insignias con «Ya eres río» (2 / 5) y «Leyenda del río» (2 / 10) en progreso, y "Ver niveles" primero en la lista | ✅ |

**Sin probar:** en un teléfono, y contra `dev` con el seed nuevo.

### 8.16 Retos ambientales en capturas a 360 de ancho (2026-12-05, rama `feature/games-retos-ambientales`)

**Cómo se probó:** como en §8.13, con un test local que no se commitea. Montó la app con el contenido real de `assets/content/games.json`, las fuentes de la app y Lucide, a 360 de ancho y con el texto al 130 %. Se tomaron 10 capturas.

| Paso | Qué se vio | Resultado |
|---|---|---|
| Retos | "Retos del río" con 6 retos: los tres nuevos tienen su ícono (puente, pila y arbusto), su tipo ("Minijuego", "Separar" y "Restaurar"), su dificultad y sus Gotas XP, sin cortes a 130 % | ✅ La nota al pie se cambió después de la captura, para mencionar las fuentes oficiales |
| Destapa el puente: inicio | El panel navy con "Contrarreloj · 60 s" y "Sin tiempo"; debajo, la fuente del periódico (B2) | ✅ |
| Destapa el puente: jugando | El HUD con "55 s", "0" basuras y el tapón en "0/5"; los objetos de 60 en tres carriles; la franja "Puente"; el aviso del contrarreloj y la fuente | ✅ |
| Destapa el puente: desborde | "El río se desbordó", con "Intentar otra vez" y "Jugar sin tiempo" | ✅ |
| Antes de que llegue al río: inicio | "Elige cómo jugar", con "Con tiempo · 12 s por objeto" y "Sin tiempo" | ✅ |
| Antes de que llegue al río: jugando | El medidor del agua del río, la tarjeta "BAJA POR EL DESAGÜE" con la pila y las tres categorías, sin cortes | ✅ |
| Antes de que llegue al río: error con fuente oficial | Elegir «Orgánico» para las pilas: "Elegiste «Orgánico: lo que se pudre», pero va en «Aparte, a un punto de recolección»" con una bombilla, sin rojo, y el medidor en "1 objeto la ensució". Debajo, la explicación, "Fuente oficial: Ministerio del Ambiente · Acuerdo 022 de 2013 (pilas usadas)" con su escudo, "Ver la fuente →" y "Siguiente objeto →" | ✅ |
| Ribera viva: inicio | Los 4 tramos en la franja navy, "Tramo 1 · Capulí I" y las tres opciones con su ícono | ✅ |
| Ribera viva: opción descartada | "«Rellenar con escombros» daña la orilla", su explicación y la opción con "· Descartada", deshabilitada y con ícono | ✅ |
| Ribera viva: tramo restaurado | "1 de 4 tramos restaurados", el tramo 1 en lima con el árbol y el ave, "¡Tramo restaurado! Volvió el mirlo." con la fuente (La Paz, C2) y "Siguiente tramo →" | ✅ |

**Corregido durante el desarrollo:**
- lo que volvía a entrar al río se animaba desde el puente hacia arriba; ahora cada objeto nuevo tiene su propia clave;
- "Descartaste 1 opciones" pasó al singular;
- los cuatro tramos de la ribera se leían como un solo nodo; ahora cada uno es un nodo, con su estado.

**Sin probar:** en un teléfono, sobre todo el ritmo del puente en un Android de gama básica; TalkBack en los tramos de la ribera; "Ver la fuente" abriendo el PDF de FAOLEX en un teléfono; y contra `dev`, que falta recargar con `SCHEMA_VERSION` 4.

*(ADR-0044, 2026-12-21)* Destapa el puente cambió: las tres filas de arriba son de la versión anterior. La nueva se vio en capturas a 360 de ancho con el texto al 130 %: los tres arcos tapados, una botella arrastrada al contenedor, un arco libre con el agua más baja y el final. Falta en un teléfono.

### 8.17 Revisión de UI en capturas a 360 de ancho (2026-12-09, rama `feature/app-revision-integral`)

**Cómo se probó:** como en §8.13, con un test local que no se commitea. Montó la app con el contenido real de `assets/content/` (ríos, sectores, lecciones y retos) y las reglas de `gamification.json`, con las fuentes de la app y Lucide, a 360 de ancho y con el texto al 130 %. Se tomaron 19 capturas: Bienvenida, Cuenta, Inicio, Lecciones, Eco-Datos, Mapa, la ficha del Malacatos, la de Capulí II, Reportar, Nuevo reporte, Retos, Misiones, una lección, su trivia, Perfil, Insignias, Niveles, Cuenta y privacidad y Avisos de crecida. Ninguna se desbordó.

| Qué se vio | Corrección | Resultado |
|---|---|---|
| Fichas del río y del sector: tres métricas en columnas iguales partían palabras ("registrada-s", "especie-s") | `GdrRow` las apila cuando una no cabe sin partir una palabra (E-08). Perfil, Insignias y Retos siguen en fila | ✅ `gdr_row_test.dart` |
| Ficha de Capulí II: "Del periódico" decía 7 y mostraba 6 secciones, y el titular repetía el de la primera | Se cuentan solo las secciones con texto, y el titular no se repite | ✅ `sector_story_test.dart` |
| Inicio: el chip "Misión del día · +50 Gotas XP" se partía en dos líneas al lado del plazo | El plazo baja a su propia línea y el chip queda entero | ✅ |

**Sin probar:** en un teléfono.

### 8.18 Caudal estimado en Eco-Datos, en el emulador de Android (2026-12-12, rama `feature/water-quality-caudal-estimado`)

**Cómo se probó:** AVD `Medium_Phone_API_37.0` a 360 × 640 dp, con la hora de Ecuador y la app manejada por `adb`. Los textos se leyeron del árbol de accesibilidad de Android, que es lo que recorre un lector de pantalla. La sesión usó el emulador de Auth. En el modo local, el caudal fue el real de GEOGLOWS. En el modo servidor se usó el Emulator Suite, sembrado con `seed_firestore.py --emulator`; la crecida y el tramo atrasado se simularon escribiendo en el emulador de Firestore. No se escribió nada en `dev`.

| Paso | Qué se vio | Resultado |
|---|---|---|
| Modo local, datos reales | Malacatos (sur): 0.9 m³/s ahora y un máximo de 1.1 "mañana a las 16:00"; "consultado hoy a las 13:02" | ✅ |
| Cambiar de río | Los dos tramos del Zamora, sin pedir el caudal otra vez (la misma hora de consulta) | ✅ |
| "Ver día por día" | 4 días; cada uno se lee junto con sus valores | ✅ |
| "Abrir HydroMet, de la UNL" | Abre el navegador, y "atrás" vuelve a la app | ✅ |
| Sin red, y reintentar | "Parece que no hay conexión" solo en el bloque del caudal; al volver la red, "Intentar otra vez" carga los datos | ✅ |
| Texto del sistema al 130 % | Nada se tapa ni se desborda | ✅ |
| Modo servidor | `flood_check.py --emulator` guardó los 5 caudales, y un invitado los leyó con las reglas del repositorio | ✅ |
| Crecida simulada, con la pantalla abierta | La tarjeta cambió sola a "Alerta", con un máximo de 35.2 m³/s, y el bloque de alertas dio el mismo pico y la misma hora | ✅ |
| Un tramo con 20 horas sin consultarse | "Este pronóstico está atrasado", con su fecha | ✅ |
| Sin red, con la app recién abierta | Se ve el último caudal guardado, con su fecha | ✅ |
| Inicio, Retos, Perfil y Reportar | Con el cambio de `GdrScreen`, cada texto y cada botón es un elemento aparte; el log no mostró errores de la app | ✅ |

**Corregido durante la prueba:** la alerta decía "Sector La Tebaida, Sector Supermaxi…" y la tarjeta del caudal, "La Tebaida, Supermaxi…". Ahora las dos usan el nombre corto.

**Sin probar:** TalkBack, un teléfono físico, un Android de gama básica, iOS y el cron contra `dev`.

### 8.19 Un río por tarjeta y alertas sin backend (2026-12-15, rama `feature/water-quality-caudal-estimado`)

**Cómo se probó:**
- **En el emulador:** AVD `Medium_Phone_API_37.0` a 360 × 640 dp, con la hora de Ecuador y la app manejada por `adb`, en el modo local, con el caudal real de GEOGLOWS. La sesión usó el emulador de Auth, porque las claves de `dev` de esta máquina están vencidas. Los textos se leyeron del árbol de accesibilidad.
- **En capturas a 360 de ancho:** una prueba temporal, que no se commitea, con las fuentes reales y crecidas simuladas en los 5 tramos.

No se escribió nada en `dev`.

| Paso | Qué se vio | Resultado |
|---|---|---|
| Carrusel con datos reales | Malacatos 0.9 m³/s, Zamora 1.7 y Jipiro 0.4, todos "Sin crecida prevista"; la foto oscurecida y el crédito debajo | ✅ |
| Lector de pantalla | Cada tarjeta se lee en una frase ("Río Malacatos. Caudal estimado ahora: 0.9 metros cúbicos por segundo. Sin crecida prevista"), también las de los lados, y la posición como "Río 1 de 3" | ✅ |
| Deslizar y tocar la tarjeta del lado | Las dos eligen el río, y el detalle cambia con él (Zamora sin foto dice "Sin foto de este río todavía.") | ✅ |
| Texto del sistema al 130 % | La tarjeta crece y no se corta | ✅ |
| Crecida simulada (capturas) | Inicio: "Alerta de crecida: peligro alto · Río Malacatos (centro) y 1 más". Eco-Datos: 2 alertas vigentes, cada una con su peligro y su pico; la tarjeta del Malacatos dice "Peligro alto"; el Jipiro, "Peligro moderado", con la escala en 2 de 3 | ✅ |
| Texto al 200 % (capturas) | La tarjeta mide más y nada se corta | ✅ |

**Corregido durante la prueba:**
- la tarjeta se desbordaba con el texto al 130 % en las pruebas, que usan una fuente más ancha. Ahora el carrusel mide su tarjeta más alta;
- con una crecida en el centro, el detalle empezaba por el tramo del sur, que estaba tranquilo. Ahora empieza por el que resume la tarjeta.

**Sin probar:** TalkBack con el gesto de deslizar, un teléfono físico, un Android de gama básica, iOS y el push con el texto nuevo, que necesita el cron contra `dev`.

### 8.20 Los ríos hoy y las listas compactas (2026-12-15, rama `feature/ui-rios-hoy-y-listas`)

**Cómo se probó:**
- **En el emulador:** AVD `Medium_Phone_API_37.0` a 360 × 640 dp, en el modo local, con el caudal real de GEOGLOWS. Primero como invitado y después con una cuenta de prueba creada en el emulador de Auth (las claves de `dev` de esta máquina están vencidas). Los textos se leyeron del árbol de accesibilidad.
- **En capturas a 360 de ancho,** con el texto al 100 % y al 130 %: una prueba temporal, que no se commitea, con las fuentes reales y 23 pantallas, antes y después del cambio.

No se escribió nada en `dev`.

| Paso | Qué se vio | Resultado |
|---|---|---|
| Inicio, los ríos hoy | Después de la tarjeta del jugador: Malacatos 1.0 m³/s, Zamora 1.9 y Jipiro 0.3, todos "Sin crecida prevista". Mientras calcula, "Calculando el caudal de los ríos…" | ✅ |
| Lector de pantalla | Cada fila en una frase: "Río Zamora. Caudal estimado ahora: 1.9 metros cúbicos por segundo. Sin crecida prevista" | ✅ |
| Tocar Río Zamora | Abre Eco-Datos con el Zamora en el centro del carrusel ("Río 2 de 3") | ✅ |
| Orden de Eco-Datos sin alertas | Los ríos hoy, el detalle del Zamora (centro y norte), las alertas con "¿De dónde salen las alertas?" plegado, los sensores y el periódico | ✅ |
| Lecciones | "Tu avance: 0 de 14" con su barra y "Empieza por la que quieras: cada una suma Gotas XP."; cada lección con su dificultad en color y su sector | ✅ |
| Retos (con cuenta) | Cada reto en una fila: "Estimación · Media · +30 Gotas XP"; el reto destacado sigue en su tarjeta | ✅ |
| Misiones (con cuenta) | "Para hoy y esta semana · 2 por cumplir" y "Especiales · 0 de 12 cumplidas", con cada especial en una fila | ✅ |
| Cabecera | Al 100 %, "20 Gotas XP" junto al nombre entero. Al 130 %, "20 XP" y el nombre entero | ✅ (corregido) |
| Alturas a 360 (capturas) | Lecciones de unos 2470 px a 1750, Retos de 2550 a 1610, Misiones de 3560 a 1970 y Eco-Datos de 4630 a 4030 | ✅ |
| Texto al 130 % (capturas) | Ninguna pantalla se desborda | ✅ |

**Corregido durante la prueba:** al 130 %, la cabecera decía "20 Gotas XP" y cortaba el nombre ("Guardianes del …"). El nombre hereda el espaciado entre letras del tema y la medición no lo contaba. Ahora mide con el mismo estilo que el texto, y `brand_header_test.dart` recorre anchos cerca del límite.

**Sin probar:** TalkBack, una crecida real (con datos reales no hubo; la crecida está en `rivers_today_test.dart`), un teléfono físico, un Android de gama básica e iOS.

### 8.21 Menos carga visual, en capturas a 360 de ancho (2026-12-21, rama `feature/ui-menos-carga`)

**Cómo se probó:** con una prueba temporal, que no se commitea. Abrió cada pantalla a 360 × 760 dp, en el modo local, con las fuentes y el contenido reales y el texto al 100 %, antes y después del cambio. Midió su alto y sus palabras a la vista, y guardó capturas de cada tramo de la pantalla. Una "pantalla" son los unos 610 dp visibles entre la cabecera y la barra. El texto al 130 % lo cubren las pruebas de widgets, que corren así. No se escribió nada en `dev`.

| Pantalla | Antes | Después | Resultado |
|---|---|---|---|
| Eco-Datos, pestaña Caudal, la que se abre primero (E-13) | 5,8 pantallas, 562 palabras | 1,9 pantallas, 189 palabras; un tramo a la vez. Con el primer recorte, sin pestañas, eran 3,8 y 335 | ✅ |
| Eco-Datos, pestañas Alertas y Periódico (E-13) | (iban en la misma lista) | Alertas, 1,5 pantallas y 133 palabras; Periódico, 2,5 y 209 | ✅ |
| Eco-Datos con una advertencia del INAMHI | 6,6 pantallas, 677 palabras | 2,6 pantallas, 244 palabras (sin pestañas eran 4,1 y 358); la alerta va arriba, con qué hacer y el 911 una sola vez debajo | ✅ |
| Inicio | 2,6 pantallas, 140 palabras | 1,7 pantallas, 110 palabras, con "Sigue aprendiendo" como sección (E-14); con la fila de E-12 eran 1,5 y 99 | ✅ |
| Lecciones (E-14) | 2,8 pantallas, 229 palabras | 2,6 pantallas, 234 palabras; una tabla en lugar de cuatro tarjetas, sin los 14 íconos de libro | ✅ |
| Inicio con una alerta | 2,7 pantallas, 186 palabras | 1,7 pantallas, 111 palabras | ✅ |
| Perfil | 2,3 pantallas, 93 palabras | 1,6 pantallas, 72 palabras; las 3 insignias en progreso más cerca de lograrse | ✅ |
| Ficha del sector (La Tebaida) | 2,2 pantallas, 183 palabras | 1,7 pantallas, 119 palabras; 3 de 8 secciones y "Ver las 8 secciones" | ✅ |
| Ficha del río (Malacatos) | 3,8 pantallas, 221 palabras | 3,2 pantallas, 212 palabras; los sectores empiezan en la segunda pantalla; antes iban después del trazado, los temas del periódico y el consejo | ✅ |

**En el emulador de Android** (720 × 1280 a 320 dpi, es decir 360 × 640 dp; Firebase en el Emulator Suite, sin escribir en `dev`), con capturas:

| Qué se probó | Resultado |
|---|---|
| Inicio, Eco-Datos, Perfil y las fichas del río y del sector, con el recorte de E-12 | ✅ Se ven bien, también con el texto al 130 %. Observaciones abajo |
| Eco-Datos con pestañas: abrir el Zamora desde Inicio, las pestañas Caudal, Alertas y Periódico, y las pastillas "Centro" y "Norte" | ✅ |
| Pestaña Alertas sin alertas: "Sin alertas en los últimos 7 días", el enlace a los avisos y el recuadro de seguridad una vez, al final | ✅ |
| Pestaña Periódico: tocar "Inundaciones" abre "En estos barrios, cuando llueve fuerte, el agua se sale del cauce." y gira el chevron | ✅ |
| Inicio con E-14: "Sigue aprendiendo" con su título, debajo de "Mis reportes", "0 de 14" y "Ver las lecciones", que abre Lecciones | ✅ Ya no se lee como parte de "Mis reportes", lo que se había visto con E-12 |
| Lecciones con E-14: la cabecera "N.º · Lección · Dificultad", las bandas de las cuatro zonas, las filas del 1 al 14 y la nota de la fuente al final; también con el texto al 130 % | ✅ "Dificultad" termina donde terminan sus valores; nada se corta |

**Observaciones del emulador, sin corregir en esta rama:**
- el gráfico de los 3 días se ve casi vacío cuando el caudal está muy por debajo de la vigilancia, porque la escala llega siempre a ese nivel (E-09, de Cody);
- el saludo dice "Guardián" en el modo local, que no tiene API para el alias;
- el enlace de regreso de la ficha del río dice "Mapa de los ríos" aunque se haya llegado desde Inicio.

**Sin probar:** TalkBack, un teléfono físico, un Android de gama básica e iOS.

### 8.22 Modo servidor de punta a punta, en el emulador de Android (2026-12-21, rama `feature/core-firebase-dev-funcional`)

APK `debug` en modo servidor, contra los emuladores de Auth y Firestore y la API local. **No es una prueba contra `dev`.**

| Paso | Resultado |
|---|---|
| Registrarse con la API apagada | ✅ La cuenta se crea y el contenido carga. Al encender la API y reabrir, el perfil tiene el apodo elegido y la visita del día suma 5 Gotas XP |
| Reportar | ✅ Bloqueado hasta verificar el correo; después se guarda en `reports/` |
| Foto del reporte | ⚠️ Se pierde sin avisar mientras Cloudinary está apagado (TODOS) |
| Moderar como admin | ✅ El historial de la app cambia en vivo y se crea la copia pública, sin uid |
| Terminar una lección | ✅ 9 eventos guardados, 193 Gotas XP, nivel 2, una insignia y 2 misiones |
| "Eliminar mi cuenta" | ✅ No queda nada en Auth, `users`, `progress`, `progress_events`, `reports` ni `publicReports` |

**Contra `dev` (el mismo día), por HTTP con la API local y una cuenta desechable, que se borró al terminar:**
- registro, perfil y cambio de apodo;
- una trivia da 20 Gotas XP y 2 insignias; repetida, 0, y con puntos inventados, 422;
- reporte bloqueado sin verificar el correo (403), creado después y aprobado por un admin de prueba, con su copia pública sin uid;
- reglas desplegadas: se leen el progreso y el reporte propios, las alertas y los caudales; leer lo ajeno, escribir el progreso propio o leer sin sesión da 403;
- `DELETE /me` no deja nada.

**Falta:** el recorrido completo en la app contra `dev`, el push, la foto, los correos reales, un teléfono físico e iOS.
