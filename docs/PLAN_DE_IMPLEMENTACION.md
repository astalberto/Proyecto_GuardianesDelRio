# Plan de implementación — Guardianes del Río

> Hoja de ruta para construir la v1, sprint a sprint. Complementa a [Reparto.md](Reparto.md) (qué y quién), [ARCHITECTURE.md](architecture/ARCHITECTURE.md) (cómo se construye) y [ESTANDAR_DE_DISENO.md](ESTANDAR_DE_DISENO.md) (cómo se ve). Se revisa al cierre de cada sprint.

---

## 1. Punto de partida

**Ya está hecho**
- Arquitectura documentada en `docs/architecture/`, 8 ADRs, `CLAUDE.md` y `CONTRIBUTING.md`.
- Estándar de diseño y wireframe aprobado en Figma.
- En `guardianes_del_rio/`: `AppConfig`, la conexión al proyecto Firebase `dev` y `assets/` declarado en el pubspec.
  *(Corregido el 2026-11-17: `Failure`, `AppUser`, `ProgressEvent` y los README de las features no estaban en el repositorio. `Failure` y `ProgressEvent` se crearon en el Sprint 1 y `AppUser` llega con F0.3; ver [TRAZABILIDAD.md](TRAZABILIDAD.md) §7.)*

**Supuestos del calendario**
- Sprints de 2 semanas; 9 sprints son unas 18 semanas. Si el semestre es más corto, se aplica la línea de corte de la §7. El orden de dependencias del Reparto no cambia.
- Cada sprint cierra con una demo de 15 minutos y la actualización de este plan.

---

## 2. Para quién construimos

*(Reescrito el 2026-11-23 por [ADR-0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md): se descarta el enfoque infantil y D3.)*

Guardianes del Río es una **plataforma informativa y de reportes ciudadanos** sobre los ríos de Loja, para **jóvenes y público general**. No hay apartado infantil ni control parental.

| Público | Qué necesita | Cómo lo atiende la app |
|---|---|---|
| **Jóvenes de 13 a 17 años** | Reto, autonomía, sentirse útiles | Reportes, misiones de acción real, Gotas XP por leer y participar, retos de concientización con datos del periódico (D11, ADR-0028) |
| **Jóvenes adultos y adultos** (vecinos, estudiantes, docentes) | Datos con contexto y seguimiento | Fichas de ríos y sectores con los datos del periódico, Eco-Datos, seguimiento de sus reportes |

Los adolescentes siguen siendo menores para la LOPDP: la app minimiza los datos (alias, sin correo ni nombre real en nada que vean otros), no publica nada sin moderación y seudonimiza lo público (CLAUDE.md, regla 7).

### 2.1 Checklist de accesibilidad

Forma parte de la Definición de Hecho (CONTRIBUTING.md §9) y complementa los criterios de conformidad del estándar (§15). Toda pantalla, antes de mergear:

- [ ] **Una idea, una acción.** Un solo botón primario visible.
- [ ] **Máximo 3 toques** desde la barra inferior hasta cualquier contenido (RNF-04).
- [ ] **Toque cómodo.** Mínimo 44×44 (estándar).
- [ ] **Texto escalable.** Se ve bien con el tamaño de texto del sistema al 130 %, sin cortes ni desbordes.
- [ ] **Lector de pantalla.** Íconos y botones con etiqueta (`Semantics`), orden de lectura lógico, probado con TalkBack.
- [ ] **Ningún estado se comunica solo con color** (estándar §12).
- [ ] **Errores que ayudan.** Dicen qué pasó y qué hacer; nunca borran lo que la persona escribió.
- [ ] **Seguridad física visible** cuando la acción involucra el entorno: reportar "desde un lugar seguro", sin acercarse al agua (estándar §10).
- [ ] **Privacidad explícita** en formularios: se dice qué NO se recopila (estándar §2.5).
- [ ] **Movimiento con moderación.** Animaciones de menos de 1 segundo que respetan la opción "reducir movimiento" del sistema.
- [ ] **Probada en un Android de gama básica** si tiene mapa, animación o juego, y revisada a 360 de ancho (§2.5).

### 2.2 Guía de contenido: lenguaje claro con "Saber más"

Todo el contenido (fichas, sectores, lecciones, especies) se escribe en dos capas:

| Capa | Regla |
|---|---|
| **Lo que se ve primero** | De 2 a 4 frases cortas, con una imagen o un dato. Sin siglas ni jerga sin explicar: no "PTAR" a secas, sino "la planta de tratamiento (PTAR)". |
| **"Saber más"** (desplegable) | Datos del periódico del taller: pendientes, fechas, nombres científicos, uso de suelo, cobertura de servicios. |

Encaja en el modelo de datos sin cambiar el esquema: `shortDescription`/`description` es la primera capa y `history`/detalle es "Saber más".

**Temas sensibles del periódico** (inseguridad, delincuencia, contaminación fecal, inundaciones con daños):
- Se cuentan como causa → solución → qué puedo hacer yo.
- Los testimonios de inseguridad van en "Saber más" y sin datos que identifiquen a nadie.
- Ningún contenido sugiere ir al río solo, de noche o durante una crecida.
- Un docente del taller revisa el contenido antes de publicarlo (casilla obligatoria en el PR de contenido).

### 2.3 Cuentas y acceso

Sin cuenta se explora lo informativo; para participar hace falta una cuenta (ADR-0026):

| | Sin cuenta (invitado) | Con cuenta (correo verificado o Google) |
|---|---|---|
| Inicio, mapa, fichas, lecciones como lectura, Eco-Datos | ✅ | ✅ |
| Reportar | — | ✅ (correo verificado) |
| Jugar, trivias, misiones, Gotas XP, insignias | — | ✅ |

Para todos: no se envían notificaciones entre las 20:00 y las 07:00. La excepción son las alertas de crecida, que son un aviso de seguridad (ADR-0031), y las advertencias fuertes del INAMHI (ADR-0032).

### 2.4 Lo que la app nunca tendrá

- Publicidad, compras dentro de la app, chat ni mensajes entre usuarios.
- SDKs de rastreo o publicidad, ni recolección del ID de publicidad. La analítica de uso que piden los requerimientos administrativos se calcula en el backend a partir de `progress_events`, sin herramientas de terceros.
- Telemetría de Mapbox activa: se desactiva al iniciar el mapa (verificar la opción exacta del SDK en el Sprint 4). *(2026-11-18: en Android se apaga al abrir la app desde `MainActivity.kt`, con `TelemetryUtils.setEventsCollectionState(false)`. Mapbox conserva el evento de usuario activo con el que factura. Falta iOS.)*
- Datos de los usuarios para publicidad o perfiles comerciales.
- Datos reales en lo público: correo, nombre real, fecha de nacimiento, foto del rostro o ubicación continua.

### 2.5 Una app 100 % móvil

Guardianes del Río es una app para teléfono. No hay versión web ni de escritorio, y la administración de la v1 se hace con scripts y endpoints de la API, no con un panel web.

- **Plataformas de producto:** Android (prioritario) e iOS (RNF-01). En el Sprint 1 se quitan del scaffold `windows/`, `linux/` y `macos/`; si algún día hicieran falta, se regeneran con `flutter create --platforms=…`.
- **Web solo para desarrollo.** `web/` se conserva para probar rápido en Chrome sin levantar el emulador de Android: `flutter run -d chrome`, con las DevTools en modo dispositivo a 390 y a 360 de ancho. No se publica ni es un producto. Reglas para que siga siendo útil:
  - Lo que no funciona en web queda detrás de su DataSource o widget con un sustituto. El SDK de Mapbox para Flutter solo soporta Android e iOS, así que en web el mapa muestra un marcador de posición con la lista de sectores. El push (FCM) y la cámara se desactivan en web.
  - Los chequeos de plataforma (`kIsWeb`) viven solo en `data/` o en la composición de providers, nunca en Domain ni en los ViewModels.
  - Web sirve para iterar en UI, flujos y lógica. **No valida** rendimiento, permisos, gesto "atrás", áreas seguras ni la sensación táctil: eso se prueba en un **teléfono Android físico por USB** (el de gama básica de referencia), no en el emulador.
- **Orientación vertical bloqueada**, con 390 de ancho de referencia (estándar §1).
- **Teléfono de referencia: Android de gama básica** (2–3 GB de RAM), que es el que tienen muchas familias y escuelas. El `minSdk` lo fija el SDK más exigente (Mapbox o Firebase) y se confirma en el Sprint 1.
- **Pantallas pequeñas:** el estándar usa 390 de ancho, pero muchos Android económicos miden 360. Ningún layout fija anchos absolutos: todo se prueba también a 360.
- **Datos móviles caros:** muchas familias usan planes prepago. Imágenes comprimidas (miniaturas de Cloudinary), descarga de lecciones y mapas solo con Wi-Fi por defecto y app bundle por arquitectura para que la descarga sea liviana.
- **Batería:** GPS solo bajo demanda y nada en segundo plano salvo las notificaciones push.
- **Comportamiento nativo:** el botón o gesto "atrás" de Android lleva al mismo destino que el enlace `← Padre`; se respetan las áreas seguras (notch y barra de gestos); el teclado nunca tapa el campo activo.
- **Permisos en contexto:** cámara, ubicación y notificaciones (Android 13+) se piden solo al usar la función, tras una pantalla que explica en lenguaje claro para qué sirven. Si el usuario dice que no, la app sigue funcionando.
- **Interrupciones:** una llamada o un cambio de app en mitad de una trivia o un juego no hace perder el progreso.
- **Teléfono compartido:** en familias y aulas varias personas usan el mismo dispositivo, así que cerrar sesión y cambiar de usuario tiene que ser fácil y visible en Perfil.
- **Tablets:** se admiten, pero sin diseño propio; la columna de contenido se centra con un ancho máximo.

---

## 3. Decisiones pendientes

| # | Decisión | Por qué importa | Se necesita antes de | Responsable |
|---|---|---|---|---|
| **D1** | **Tótems QR.** El estándar y el wireframe los incluyen (botón central "Escanear", álbum de sellos, +150 XP), pero no están en DATA_MODEL ni en API_CONTRACTS | Requiere una entidad `Totem`, un evento `totem_scanned` y validar el QR en el backend, es decir, un cambio de contrato (PR de los tres + ADR-0009). Además, alguien tiene que fabricar e instalar los tótems físicos | Sprint 1 (contrato) y Sprint 7 (implementación) | Cody + Alberto |
| ~~D2~~ | ✅ **Decidida: barra inferior del estándar (§8.2): Inicio · Mapa · [Escanear] · Jugar · Perfil.** Misiones vive dentro de Inicio (reto diario y "Ver todas las misiones"). Reemplaza la barra de RF-09. *(La pestaña Jugar se llama Retos en el código desde ADR-0028; este texto cambia cuando se apruebe la enmienda E-03.)* | Escanear es el botón central lima; mientras no existan tótems (D1) abre la pantalla del escáner con un mensaje de "próximamente" | — | Josué implementa (Sprint 2) |
| ~~D3~~ | ❌ **Descartada (2026-11-23, [ADR-0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md)).** Sin enfoque infantil no hay cuenta escolar ni consentimiento del representante: cada persona crea su cuenta con correo o Google. ADR-0010 queda sin usar | — | — | — |
| **D4** | **Tamaño del texto de lectura.** El estándar fija el cuerpo en 12–13; para lecciones y fichas largas se propone un token `type.reading` de 16 | Legibilidad de la lectura larga en pantallas de 360 de ancho y con el texto agrandado. Es una enmienda al estándar | Sprint 1 | Alberto |
| **D5** | **Proveedor real de la API de calidad del agua** y sus índices (el wireframe muestra "Índice de crecida segura", "Confort microbiano", "Impacto urbano") | Sin proveedor, Eco-Datos muestra lo que documenta el periódico, con fuente "editorial" (ADR-0016), y el caudal que calcula el modelo de GEOGLOWS, como "Estimado" ([ADR-0039](adr/0039-caudal-estimado-en-eco-datos.md), propuesta). La red HydroMet de la UNL mide los ríos con sensores, pero no se encontró una API pública: hay que pedir acceso (TODOS) | Sprint 5 | Cody |
| **D6** | ✅ **Decidida (2026-11-23, [ADR-0027](adr/0027-gotas-xp-por-actividad-informativa.md)): se mantiene la economía de Gotas XP** y suma fuentes nuevas: entrar cada día con racha y la primera consulta de contenido de alta prioridad (historias de ríos, informes ambientales, lecturas de sensores). Los valores, topes y niveles siguen provisionales en `config/gamification`; los canjes en el mundo real quedan fuera de la v1 salvo acuerdo firmado. **Avance (2026-12-03):** `daily_login` (5) y `content_viewed` (10) en `main` (#25); el contenido que da Gotas XP lo marca el seed (`priority: high`). **Avance (2026-12-05, rama `feature/gamification-niveles`, [ADR-0036](adr/0036-niveles-del-rio-y-tope-diario-de-lo-repetible.md)):** 10 niveles del agua (Gota a Leyenda del río, de 0 a 5.000) y tope diario de 100 Gotas XP a lo repetible; faltan los canjes | Rebalancear no cambia código | Sprint de cierre (17–31 dic) | Alberto |
| **D7** | **Río Punzara** (aparece en el wireframe, no en el periódico) | Contenido | Sprint 3 | Cody |
| **D8** | **Librería de animación de la mascota** (`lottie`, `rive` o animaciones propias de Flutter) | Peso y rendimiento en gama básica | Sprint 7 | Alberto + Josué |
| ~~D9~~ | ✅ **Decidida: la recompensa se llama Gotas XP** en app, backend y contenido (el wireframe aún mezcla "pts" y "XP"; se corrige en Figma). **Jugar y Misiones dan Gotas XP**: son fuentes distintas de la misma economía. Jugar premia cada partida (minijuegos y trivias, con tope diario) y Misiones premia cumplir un objetivo, que puede incluir jugar. Los valores concretos son parte de D6 | — | — | — |
| ~~D10~~ | ✅ **Decidida (2026-11-23): el MVP completo se cierra el 31 de diciembre de 2026.** Se puede seguir trabajando después. Calendario en §4 | — | — | Equipo |
| **D11** | **Rediseño de los minijuegos** para jóvenes y adultos: concientización ambiental, con posibles recortes y propuestas nuevas, creativas e interactivas (dirección del grupo, ADR-0026). **Propuesta de Josué (2026-11-25, [ADR-0028](adr/0028-retos-de-concientizacion-para-jovenes-y-adultos.md)):** la pestaña Jugar pasa a llamarse Retos. Quedan 6 actividades: el crucigrama, las dos sopas de letras, las dos trivias reescritas y el Limpiador con contrarreloj. Salen 5, y se suman "¿Esto se reporta?", "Mitos y datos" y "¿Cuánto crees?", con datos del periódico y su fuente. En `main` desde #19; falta la aprobación del grupo | Define la pestaña Jugar y el peso de los juegos en la app | Sprint de cuentas (3–16 dic) | Josué → ADR propio |
| **D12** | **Ranking.** Solo se implementa si hace falta para los objetivos de la app; mientras tanto se oculta el ranking de muestra. Si vuelve: alias regulado y sin `uid` | Privacidad de los adolescentes y foco de la app | Cuando se proponga | Equipo |

---

## 4. Vista general

**Calendario vigente (D10, decidido el 2026-11-23):** el MVP completo se cierra el **31 de diciembre de 2026**. Lo que sigue reemplaza a los sprints 2 a 9 de la tabla original, que queda abajo como referencia.

| Sprint | Fechas | Qué cierra |
|---|---|---|
| Estabilización | 19 nov – 2 dic | `main` coherente (#16), el giro de producto en los documentos (ADR-0026 y ADR-0027), CI mínimo, recargar `dev` y desplegar las reglas |
| Cuentas | 3 – 16 dic | Registro con correo y Google, CRUD de la cuenta, acceso con cuenta (ADR-0026), API en Render, recorrido en un teléfono físico. Josué: propuesta y ADR de D11 |
| Cierre del MVP | 17 – 31 dic | Gotas XP por actividad informativa (ADR-0027), moderación de reportes, foto en reportes, capa de reportes aprobados en el mapa, prueba en un Android de gama básica |

**Avance (2026-12-12):** del Sprint de cuentas está en `main` todo salvo la API en Render (#18 y #27, con Google real en un Pixel 8), y Josué entregó D11 (ADR-0028, #19). El cierre del MVP se adelantó y está en `main` (#24, #25 y #32); quedan el recorrido en un teléfono y el Android de gama básica. La reorganización de la información (ADR-0037) y los retos ambientales (ADR-0038) están en `main` sin aprobar (#34 y #37). La revisión de toda la app también está en `main` (#38). El caudal estimado de los ríos en Eco-Datos (ADR-0039) espera la revisión de su PR. El detalle está en [TRAZABILIDAD.md](TRAZABILIDAD.md), «Estado»: esta tabla no lleva notas de avance.

**Tabla original (referencia):**

| Sprint | Fase | Objetivo | Hito al cerrar |
|---|---|---|---|
| 1 | F0 | Repositorio, CI, sistema de diseño y contratos | Todos compilan; pantalla de muestra del sistema de diseño |
| 2 | F0 | Sesión y navegación | App navegable con datos simulados; login e invitado |
| 3 | F1 | Ríos y lecciones desde Firestore | Inicio con ríos reales; lección de prueba completa |
| 4 | F1–F2 | Mapa, fichas, eventos y puntos | **Hito "MVP de contenido"**: mapa → ficha → lección → Gotas XP. Primera prueba con usuarios |
| 5 | F2 | Trivia y calidad del agua | Trivia que suma puntos; pantalla de sensores |
| 6 | F3 | Juegos, insignias, ranking y reportes | Minijuego, álbum de insignias, ranking, reporte moderado |
| 7 | F3 | Misiones, mascota y tótems | Misión de punta a punta; mascota animada. Segunda prueba con usuarios |
| 8 | F4 | Notificaciones, offline, docentes y accesibilidad | Lección sin señal; flujo principal usable con TalkBack |
| 9 | F5 | Estabilización y publicación | **Release candidate** en App Distribution. Tercera prueba |

---

## 5. Detalle por sprint

### Sprint de estabilización — 19 de noviembre al 2 de diciembre de 2026

El MVP local adelantó trabajo de varios sprints, pero dejó pendiente la base del proyecto. Este sprint va antes de seguir con funciones nuevas. El seguimiento de tareas está en [TODOS.md](TODOS.md).

**Objetivo:** que `main` sea una base segura y verificada, lista para empezar sesión y backend real.

| Quién | Tareas |
|---|---|
| Todos | Sincronizar con el `main` reescrito · sesión para aprobar ADR-0011, 0012, 0013, 0015, 0016, API_CONTRACTS §2.1 y la enmienda E-01 |
| Alberto | Rotar las claves de Firebase `dev` · decidir cómo proteger `main` · recorrido completo en el teléfono · tests de `home`, `auth` y `profile` · `refId` por actividad · seudonimizar a los menores en los seeds · D3 y D10 (con Cody) |
| Cody | CI y `CODEOWNERS` · confirmar Mapbox en el teléfono y apagar su telemetría · tests de `map`, `rivers` y del catálogo · si hay tiempo: FastAPI con `/healthz` y tests del validador del seed |
| Josué | Rediseñar `Game` con actividades · llevar los juegos a `assets/content/` · si hay tiempo: decidir el modelo de lecciones y repetir el recorrido en un Android de gama básica |

**Criterio de salida:** los tres trabajan desde el nuevo `main` · las claves que quedaron en la historia ya no funcionan · todo PR corre CI y tiene al menos una revisión · Mapbox funciona en un Android físico con la telemetría apagada · el recorrido principal pasa en el teléfono · `map`, `rivers`, `home`, `auth` y `profile` tienen sus tests mínimos · `refId` y `Game` quedan aprobados por los tres · el seed no contiene nombres de menores.

**Fuera de este sprint:** Firebase Auth (F0.3), `POST /events`, lectura desde Firestore, minijuegos, tótems y fotos de reportes. El siguiente sprint arranca con F0.3.

**Avance (2026-11-18):** Mapbox y su telemetría en Android, el recorrido en un Pixel 8, los tests de `map`, `rivers`, `home`, `auth` y `profile`, el `refId` por actividad, `Game` con actividades y los seudónimos de los seeds ya están en `main`. Los cambios de contrato (ADR-0017 y ADR-0018) entraron sin la aprobación de los tres, que sigue pendiente. Faltan rotar las claves, proteger `main`, CI y `CODEOWNERS`, recargar `dev`, D3 y D10.

**Avance (2026-11-19):** rama `feature/sprint-estabilizacion-cimientos`, sin integrar a `main`.
- **Cimientos:**
  - `backend/` tiene FastAPI con `GET /healthz`, `pytest` con `ruff` y un `Dockerfile`. La imagen no se construyó porque el daemon de Docker estaba apagado, y no hay despliegue.
  - Los validadores del seed tienen tests, y sus errores de forma salen como mensajes con el archivo.
  - Las reglas tienen tests para las cuatro colecciones editoriales y `progress/{uid}`.
  - Los textos del sistema se leen en español (`es_EC`).
  - El modelo de lecciones tiene su propuesta en ADR-0019.
- **Adelantado de los Sprints 2, 3, 4 y 6:**
  - sesión con Firebase Auth
  - sectores y juegos desde Firestore
  - `POST /events` con la cola sin conexión
  - la firma de fotos, apagada (ADR-0020 a ADR-0023)

  Todo se probó contra el Emulator Suite ([TRAZABILIDAD.md](TRAZABILIDAD.md) §8.4).
- **Pendiente:** rotar las claves, proteger `main`, CI y `CODEOWNERS`, recargar `dev`, D3 y D10.

**Avance (2026-11-20):** Josué decidió el modelo de lecciones: aceptó ADR-0019 y quedó implementada en la rama `feature/learning-lecciones-seed`, encima de la de juegos. Falta la aprobación de Cody y Alberto. Repetir el recorrido en un Android de gama básica sigue pendiente.

### Sprint 1 — Cimientos: repositorio, diseño y contratos (F0.1 · F0.2 · F0.4)

**Objetivo:** cualquier integrante clona, compila y ve el sistema de diseño; cada módulo tiene sus contratos con datos falsos.

| Quién | Historia | Tareas |
|---|---|---|
| Cody | F0.1 | Dejar Android, iOS y web solo para desarrollo (quitar `windows/`, `linux/` y `macos/`) · configuración de Firebase también para web · orientación vertical bloqueada y `minSdk` definido · Proyectos Firebase `dev` y `prod` (Spark) · FlutterFire y flavors · `.github/workflows/ci.yml` (format, analyze, test) · `CODEOWNERS` y protección de `main` · `firebase/` con `firestore.rules` que niega todo y `firebase.json` de emuladores · `backend/` con FastAPI, `/healthz`, Dockerfile y despliegue `dev` en Render |
| Alberto | F0.2 | Tokens del estándar en `core/theme/` (color, Plus Jakarta Sans empaquetada en `assets/fonts/`, espaciado, radios) · componentes en `core/widgets/`: botones, tarjetas estándar/héroe/compacta, chips, barra de progreso, filtros segmentados, cabecera de marca y barra inferior con botón Escanear · `DesignSystemScreen` de muestra · propuesta D4 |
| Josué | F0.4 y preparación de F0.5 | ✅ Agregar `flutter_riverpod` y `go_router` (PR compartido) · ✅ `core/navigation/` con las rutas del estándar (§13) · ✅ entidades, contratos y `Fake…Repository` de `learning`, `games` y `missions` con contenido del periódico |
| Todos | F0.4 | Cada dueño escribe los contratos (`domain/repositories/`) y los fakes de su módulo; Cody revisa la coherencia con API_CONTRACTS.md · si se aprueba D1: PR de contrato `Totem` + `totem_scanned` y ADR-0009 |

**Criterio de salida:** la app compila en los tres equipos y el CI pasa (F0.1) · `DesignSystemScreen` cumple el estándar (§15) y el checklist §2.1, incluido el texto al 130 % · contratos de los tres módulos mergeados.
**Dependencias nuevas:** `flutter_riverpod`, `go_router`, `firebase_core`; para desarrollo, `mocktail`.
**Avance (2026-11-17):** la parte de Josué está hecha, con pruebas, y espera la aprobación de los tres (rama `feature/navigation-contratos-sprint1`). F0.2 todavía no tiene código en el repositorio. De F0.1 existen la conexión a Firebase `dev`, los alias `dev`/`prod` y las reglas con sus tests. Detalle en [TRAZABILIDAD.md](TRAZABILIDAD.md) §3.
**Avance (2026-11-18):** F0.2 hecha: tokens, componentes y `DesignSystemScreen` en `/sistema-de-diseno` (ramas `feature/mvp-ui` y `feature/mvp-cierre`). De F0.1 se quitaron las carpetas de escritorio y se bloqueó la orientación vertical; faltan CI, `CODEOWNERS`, flavors y FastAPI, así que el criterio de salida sigue abierto.
**Avance (2026-11-19):** FastAPI con `/healthz`, `pytest`, `ruff` y `Dockerfile` en la rama de cimientos, sin construir la imagen. Faltan CI, `CODEOWNERS` y flavors.

### Sprint 2 — Cimientos: sesión y navegación (F0.3 · F0.5)

**Objetivo:** recorrer toda la app con datos simulados, entrando como invitado o con cuenta.

| Quién | Historia | Tareas |
|---|---|---|
| Cody | F0.3 (técnica) | `FirebaseAuthDataSource` + `AuthRepositoryImpl`: email, Google, anónimo y vinculación de la cuenta anónima · persistencia de sesión · backend: verificación del ID token como dependencia de FastAPI y `POST /admin/users/{uid}/role` · `core/data/api/ApiClient` que adjunta el token |
| Alberto | F0.3 (experiencia) | Onboarding según el estándar (§9): "Empezar aventura" y "Ya tengo cuenta escolar" · avatar y alias (generador para `child`) · rango de edad y flujo de consentimiento según D3 · el modo invitado como camino más corto |
| Josué | F0.5 | ✅ Estructura con la barra inferior decidida (D2): Inicio · Mapa · [Escanear] · Jugar · Perfil, una variante por destino, y el botón central lima abriendo el escáner provisional *(con `GdrBottomBar` de F0.2)* · ✅ Misiones accesible desde Inicio · ✅ todas las rutas del estándar con datos *(locales o de muestra; escáner, recorrido y minijuegos como "Próximamente")* · ✅ estados vacío, error y carga con la mascota en `core/widgets/` *(mascota provisional hasta D8)* |

**Criterio de salida:** una persona entra como invitada en 3 toques o menos · la sesión sobrevive al cierre de la app (F0.3) · se recorren todas las pantallas sin errores (F0.5) · prueba de pasillo del onboarding con 2 o 3 jóvenes o adultos del entorno del equipo.
**Dependencias nuevas:** `firebase_auth`, `cloud_firestore`, `google_sign_in`, `http`.
**Avance (2026-11-17):** F0.5 de Josué está parcial (ver la fila de arriba), con pruebas a 360 de ancho y texto al 130 %. `cloud_firestore` ya está en el pubspec desde la conexión a Firebase `dev`. Detalle en [TRAZABILIDAD.md](TRAZABILIDAD.md) §3.
**Avance (2026-11-18):** F0.5 hecha: barra con el botón Escanear lima y todas las rutas con pantallas reales o "Próximamente" explícito. F0.3 parcial: Bienvenida y entrada como invitado local (`LocalSessionRepository`), sin Firebase Auth, alias ni consentimiento (D3).
**Avance (2026-11-19), adelantado en la rama de cimientos (ADR-0020):**
- **Hecho de F0.3 con Firebase Auth:**
  - entrar como invitado anónimo
  - entrar con una cuenta escolar por correo, creada por un admin
  - cerrar sesión
  - una ruta de carga mientras se restaura la sesión
- **`ApiClient`:** en `core/data/api/`.
- **Falta:** alias, registro y consentimiento (D3), y Google.

### Sprint 3 — Contenido I: ríos y motor de lecciones (F1.1 · F1.4 · F2.3)

| Quién | Historia | Tareas |
|---|---|---|
| Cody | F1.1 | Seeds en `firebase/seeds/`: Malacatos, Zamora, Jipiro y los 12 sectores en dos niveles de lectura (§2.2), más las especies del atlas · script de carga en Python (Admin SDK) · `FirebaseRiverDataSource` · Inicio con tarjetas de ríos y semáforo con texto · cerrar D7 |
| Josué | F1.4 | `Lesson` y `LessonStep` · render de pasos (texto, imagen, bloque de preguntas) con barra de progreso · lecciones de 3 a 5 minutos como máximo · botón "Escuchar" preparado (la voz llega en F4.4) · una lección de prueba en Firestore |
| Alberto | F2.3 y preparación de F2.2 | Perfil de guardián con puntos simulados (patrón "Colección / Perfil") · cambio de avatar y alias, validados por reglas · backend: `schemas/events.py`, tabla de reglas de Gotas XP con valores provisionales (D6) y `POST /events` idempotente contra el emulador |

**Criterio de salida:** ríos y sectores reales desde Firestore (F1.1) · la lección de prueba se recorre completa (F1.4) · el test de idempotencia del backend pasa.
**Avance (2026-11-18), adelantado en el MVP local (ADR-0015):** ríos y sectores desde `assets/content/`, todavía no desde Firestore (F1.1) · F1.4 hecha: la lección se recorre completa, con preguntas que se comprueban y un cierre que suma Gotas XP; el botón "Escuchar" no está · Perfil hecho (F2.3) · sin backend: los puntos los calcula `SimulatedProgressRepository`.
**Avance (2026-11-19), adelantado en la rama de cimientos (ADR-0021):**
- **Lectura (F1.1):** la app lee sectores y juegos de Firestore cuando traen el `schemaVersion` del contenido empaquetado; si no, usa ese contenido de respaldo.
- **Seed:** sube los documentos con la forma de la app.
- **Lecciones:** siguen en el fake (ADR-0019).

**Avance (2026-11-20), rama `feature/learning-lecciones-seed` (ADR-0019):** F1.4 tiene sus lecciones en Firestore.
- **Seed:** las 3 lecciones y sus 8 preguntas salen de `firebase/seeds/lessons/`, sin contenido en Dart.
- **"Saber más":** cada paso cita la sección del periódico que lo respalda, y su texto es ese.
- **Lectura:** la app las lee del contenido empaquetado o de Firestore, como los sectores y los juegos.
- **Falta:** la revisión docente del nivel 1 y las preguntas, y recargar `dev`.

### Sprint 4 — Contenido II: mapa, fichas y puntos (F1.2 · F1.3 · F1.5 · F2.1 · F2.2)

| Quién | Historia | Tareas |
|---|---|---|
| Cody | F1.2, F1.3 | Mapbox con los ríos (navy el Zamora, celeste el Malacatos), marcadores de sectores y filtros de capas · al tocar un marcador, tarjeta del sector y luego su ficha · ficha con pestañas Historia / Fauna / Amenazas / Voces y "Saber más" · telemetría de Mapbox desactivada · geolocalización solo bajo demanda y con consentimiento · en web, marcador de posición con la lista de sectores (con import condicional si el SDK no compila para web), para que `flutter run -d chrome` siga funcionando |
| Josué | F1.5, F2.1 | Carga de lecciones y preguntas desde JSON (script + `POST /admin/content/*`; sin panel web en la v1) · `ProgressEventRepository` y `EventQueue` offline en `core/`, revisados por los tres · completar una lección emite `lesson_completed` |
| Alberto | F2.2 | Motor de puntos completo: transacción, niveles y racha · escucha de `user_points` en la cabecera, Inicio y Perfil · pantalla de celebración de puntos (patrón "Resultado / Confirmación") |

**Criterio de salida (Hito "MVP de contenido"):** mapa → ficha → lección → Gotas XP en la cabecera · reenviar el mismo evento no duplica puntos (F2.2) · el equipo crea una lección nueva sin tocar código (F1.5) · **prueba con usuarios n.º 1** (§6).
**Dependencias nuevas:** `mapbox_maps_flutter` y persistencia local para la cola (`shared_preferences` o `drift`; decide Josué).
**Avance (2026-11-18):** mapa → ficha → lección → Gotas XP en la cabecera funciona en el MVP local, con eventos idempotentes en el backend simulado. Faltan la `EventQueue`, `POST /events` y F1.5. Se usa `shared_preferences`.
**Avance (2026-11-19), adelantado en la rama de cimientos (ADR-0022):**
- **F2.2:** `POST /events` y `POST /progress/refresh` en FastAPI.
  - Una transacción idempotente registra cada evento.
  - El motor es un pliegue: unas 2 lecturas por evento.
- **F2.1:** la app envía los eventos por la API, con una `EventQueue` por usuario.
- **Paridad:** los casos de `progress_cases.json` prueban que el motor del backend y el simulado coinciden.

**Avance (2026-11-20), F1.5 parcial (ADR-0019):** las lecciones y sus preguntas se cargan desde JSON con el script (`export_app_content.py` y `seed_firestore.py`), que valida referencias y frases antes de subir. Falta `POST /admin/content/*`, y que el backend valide el `refId` de las lecciones.
- **Falta:**
  - desplegar la API
  - validar el `refId` de las lecciones
  - F1.5

**Avance (2026-12-04, rama `feature/rivers-fotos-libres`), F1.3, apoyo a Cody (ADR-0033):** la ficha del río abre con una galería de fotos con licencia libre, cada una con su crédito y un visor que da el autor, la licencia y la fuente, y la tarjeta "Río destacado" de Inicio muestra la primera. Son 3 fotos del Malacatos y 3 del Jipiro de Wikimedia Commons (CC BY y CC BY-SA, 1,7 MB en total), empaquetadas como assets y validadas por `export_app_content.py`.
- **Falta:**
  - fotos del Zamora en Loja: las libres que hay son de otras ciudades (TODOS)
  - la revisión de Cody y la aprobación de los tres de ADR-0033 y la enmienda E-06
  - el recorrido en un Android de gama básica

**Avance (2026-12-05, rama `feature/gamification-validar-refid-lecciones`), F2.2 (ADR-0022):** `POST /events` valida contra `lessons/` la lección de `lesson_completed` y `quiz_completed`, la pregunta de `question_answered` y las respuestas de la trivia, y guarda solo lo validado (API_CONTRACTS §3.4). La trivia sigue sin puntuarse en el servidor: espera a D6.
- **Falta:**
  - la aprobación de los tres de los códigos nuevos (`unknown_lesson`, `unknown_question`, `invalid_payload`)
  - recargar el seed de `dev` antes de correr este backend contra él (TODOS)

### Sprint 5 — Jugar y calidad del agua (F2.4 · RF-05 · inicio de F3.2)

| Quién | Historia | Tareas |
|---|---|---|
| Josué | F2.4 | Trivia por río o sector (patrón "Pregunta / Juego"): pregunta N de total, vidas, retroalimentación inmediata con explicación y opciones de al menos 48 de alto · resultado "Tu conocimiento suma" · envía las respuestas crudas en `quiz_completed`; el backend calcula los puntos |
| Cody | RF-05 | Backend: `GET /water-quality/{riverId}` con `FakeWaterQualityProvider` (o el real, según D5) y caché en Firestore · pantalla "Sensores y calidad del agua" (patrón "Detalle de datos"): índice con unidad, interpretación en lenguaje llano, fuente visible y aviso de seguridad |
| Alberto | F3.2 (inicio) | Catálogo de insignias en Firestore · evaluación de reglas en el motor · álbum de insignias: lograda, en progreso y bloqueada |

**Criterio de salida:** el resultado del quiz queda registrado y suma puntos (F2.4) · cada métrica muestra unidad, interpretación y fuente.
**Avance (2026-11-18):** F2.4 hecha: trivia con retroalimentación, resultado "¡Tu conocimiento suma!" y `quiz_completed` con las respuestas crudas; **sin vidas** (desviación 22 de [TRAZABILIDAD.md](TRAZABILIDAD.md)). RF-05 parcial: Eco-Datos editorial con la fuente y la regla del estado visibles, sin backend ni proveedor (D5, ADR-0016). Álbum de insignias hecho.

**Avance (2026-12-15, #39, en `main`), RF-05 y RF-10 (ADR-0039 y ADR-0040):** Eco-Datos muestra el caudal estimado de cada río, siempre como "Estimado" y con su fuente. Sale del pronóstico de GEOGLOWS que ya usaban las alertas. En el modo servidor lo guarda la misma pasada de la vigilancia, y en el modo local lo pide la app. En lugar del "Pronto" de los sensores, la pantalla dice quién mide los ríos.
  - **Un río por tarjeta:** cada uno con su foto, su caudal de ahora y qué tan peligroso está. Debajo, sus tramos, con una escala de peligro, y el gráfico en "Ver los próximos 3 días".
  - **Las alertas:** en el modo local, la app las calcula con la regla del backend y las muestra en Inicio, el mapa y Eco-Datos, con el río y su peligro. El push dice el río, el peligro, el pico y su hora.
  - **Dónde se probó:** en el emulador de Android, en los dos modos (TRAZABILIDAD §8.18 y §8.19).
- **Falta:**
  - la revisión de Cody, de Alberto y de los tres
  - crear el secret del cron y desplegar la regla en `dev`, para verlo en el modo servidor
  - un proveedor de calidad del agua y las lecturas de los sensores (D5)
  - el recorrido en un teléfono

### Sprint 6 — Juegos, insignias, ranking y reportes (F3.1 · F3.2 · F3.3 · RF-07)

| Quién | Historia | Tareas |
|---|---|---|
| Josué | F3.1 | Dos minijuegos: **Limpiador de ríos** (del wireframe) y **Sopa de letras** (del periódico) · configuración desde `games/{id}.configJson` · sin temporizador para `child` · ambos emiten `game_completed` |
| Alberto | F3.2, F3.3 | Insignias completas y niveles con nombre ("Explorador de Cobre") · ranking seudonimizado por aula y global, en un documento agregado y con nota de privacidad (estándar §8.11) · moderación con `PATCH /admin/reports/{id}` · diseñar el sistema de recompensas (D6): Gotas XP por acción de Jugar y de Misiones, topes diarios y niveles definitivos, reemplazando los valores provisionales |
| Cody | RF-07 | "Nuevo reporte" (patrón "Formulario"): caja de seguridad primero, categoría con íconos, foto con firma de Cloudinary, ubicación con consentimiento y casilla de confirmación · adaptación para `child` (§2.3) · seguimiento Recibido → En revisión → Atendido · capa de reportes aprobados en el mapa |

**Criterio de salida:** juego → progreso → puntos (F3.1) · la insignia aparece al cumplir su condición (F3.2) · el ranking no contiene uid ni datos personales, verificado con test de reglas (F3.3) · un reporte aprobado aparece en el mapa.
**Dependencias nuevas:** `image_picker` en la app; `cloudinary` en el backend.
**Avance (2026-11-18), parcial (ADR-0016):** insignias completas en pantalla · ranking con alias y guardianes de muestra · reporte con la seguridad primero, categoría, sector y seguimiento, guardado en el teléfono en "Recibido" (sin foto, sin ubicación GPS, sin moderación ni capa en el mapa) · minijuegos sin empezar · D6 sigue con valores provisionales en `gamification.json`.
**Avance (2026-11-20), F3.1 hecha (ADR-0024):** el Limpiador de Ríos y las dos sopas de letras, como pedía el sprint, y además el crucigrama, el detective, el laberinto, encuentra los errores, une con líneas y el reto visual. Los cuatro últimos se adaptaron sin la ilustración del periódico. Ninguno tiene temporizador y todos emiten `game_completed` por actividad. La configuración no sale de `configJson` sino del contenido exportado (ADR-0018) y de `play` en el overlay. Faltan la revisión docente de las adaptaciones y los topes diarios de D6.
**Avance (2026-11-19):** `POST /reports/upload-signature` firma subidas a Cloudinary; está apagado por defecto y no atiende a invitados (ADR-0023). La app todavía no sube fotos: faltan D3, la moderación y `POST /reports`.
**Avance (2026-11-22, rama `feature/reports`):** en el modo servidor el reporte va al backend con `POST /reports/new` (también de invitados), se guarda como "Por enviar" sin conexión y se reenvía sin duplicarse; "Mis reportes" lee `reports/` de Firestore, con una regla que deja leer solo los propios (ADR-0025). Faltan la moderación (Alberto), la foto, la capa de aprobados en el mapa y desplegar la regla en `dev`.
**Avance (2026-12-03, #24, en `main`):** moderación de reportes (ADR-0030): `PATCH /admin/reports/{id}` cambia el estado con quién y cuándo, y aprobar el reporte de una cuenta registra `report_approved` por una vía de servidor, idempotente y sin avanzar la racha; "Cambiar estado" en el panel de admin. Se retiró `GET /reports/all`. Faltan el valor de D6, la foto y la capa del mapa.
**Avance (2026-12-05, rama `feature/gamification-niveles`, ADR-0036):** los niveles con nombre de F3.2 y los topes diarios de D6. Son 10 niveles del agua, cada uno con lo que significa, y una pantalla `/perfil/niveles`. Subir de nivel se celebra desde cualquier pestaña, y hay dos insignias de hito (niveles 5 y 10). Repetir suma hasta 100 Gotas XP por día, en el backend y en el modo local. Faltan el recorrido en un teléfono, recargar `dev` y la revisión de Alberto y Cody.
**Avance (2026-12-21), F3.1 (ADR-0044):** "Destapa el puente" se juega arrastrando y ya no se parece al Limpiador.

**Avance (2026-12-05, rama `feature/games-retos-ambientales`, ADR-0038), F3.1:** tres retos ambientales nuevos en la página `GDR`. "Destapa el puente" consiste en sacar la basura antes de que tape el puente, con un contrarreloj de 60 s y un modo sin tiempo. "Antes de que llegue al río" consiste en separar los residuos peligrosos antes de que bajen por el desagüe. En "Ribera viva" se restaura la orilla con plantas nativas para que vuelva la fauna. Los datos pueden citar, además del periódico, fuentes oficiales de un registro que valida el exportador: el MAE en FAOLEX y el INEC. Faltan la revisión docente, recargar `dev` (`SCHEMA_VERSION` 4) y la revisión de Cody (exportador) y de los tres (`core/theme/app_icons.dart` y la ADR).
**Avance (2026-11-28, rama `features/soycody/superusuario`):** perfil de administración (ADR-0029): un `admin` ve y elimina reportes y cuentas, ve y edita las preguntas de los quizzes y habilita o deshabilita cada juego, desde `/perfil/admin` en la app. Quedan dos roles, `user` y `admin`. Faltan la moderación (`PATCH /admin/reports/{id}`), que Retos respete `enabled` (Josué) y el recorrido en un teléfono.

### Sprint 7 — Misiones, mascota y tótems (F3.4 · F3.5 · D1)

| Quién | Historia | Tareas |
|---|---|---|
| Cody + Josué | F3.4 | Reto diario en Inicio · misiones semanales y especiales · misiones ambientales ("conoce el río X y completa su quiz") con mapa del recorrido · jornadas de limpieza con "Unirme", siempre con el aviso de seguridad ("desde un lugar seguro", sin acercarse al agua; estándar §10 y E-02) · el backend evalúa el cumplimiento |
| Alberto + Josué | F3.5 | Mascota que reacciona a aciertos, errores y logros · animaciones de menos de 1 segundo que respetan "reducir movimiento" · medición de rendimiento en gama básica |
| Cody + Alberto | Tótems (si se aprueba D1) | Escáner QR desde el botón central · validación del código en el backend con `totem_scanned` idempotente (un sello por tótem) · pantalla "Tótem encontrado" con dato secreto · álbum de sellos con progreso segmentado |

**Criterio de salida:** una misión se inicia y se completa de punta a punta (F3.4) · las animaciones no bajan el rendimiento en gama básica (F3.5) · escanear el mismo tótem dos veces no duplica puntos · **prueba con usuarios n.º 2**, en un aula.
**Dependencias nuevas:** `mobile_scanner` y la librería de animación elegida en D8.
**Avance (2026-11-18):** reto diario y misiones con avance real calculado por el backend simulado (ADR-0016), con "Ir a jugar" desde Inicio. Faltan el mapa del recorrido, las jornadas, la mascota animada y los tótems (D1).
**Avance (2026-11-19):** propuesta de tótems QR en ADR-0009, sin código; D1 sigue sin decidir.

### Sprint 8 — Experiencia completa (F4.1 · F4.2 · F4.3 · F4.4)

| Quién | Historia | Tareas |
|---|---|---|
| Alberto | F4.1, F4.4 | FCM y bandeja de notificaciones · *(adelantado, ADR-0031 y ADR-0032: alertas de crecida con el pronóstico de GEOGLOWS y las advertencias oficiales del INAMHI, FCM por tema y cron cada 3 horas, implementadas en la rama `feature/notifications-alertas-crecida`, en pruebas)* · recordatorios por cron de GitHub Actions con horario silencioso de 20:00 a 07:00 · aviso de cambio de estado de reporte · lectura en voz alta en lecciones, fichas y trivia · ajuste del tamaño de texto en Perfil · auditoría con TalkBack |
| Cody | F4.2 | Persistencia offline de Firestore · descarga de lecciones · caché del mapa · sincronización de la `EventQueue` · prueba en modo avión |
| Cody + Alberto | F4.3 | Vista docente y familia dentro de la app: crear aula con código, ver el progreso del aula o de los hijos vinculados (solo lo propio, garantizado por reglas) |
| Josué | Contenido | Lecciones y banco de preguntas de los 12 sectores en tres dificultades · revisión docente · tercer juego (crucigrama o detective) solo si sobra tiempo |

**Criterio de salida:** una lección descargada se completa sin señal y se sincroniza después (F4.2) · el flujo principal (onboarding → lección → trivia → perfil) se puede usar solo con TalkBack y con el texto al 130 %.
**Dependencias nuevas:** `firebase_messaging`, `flutter_tts`.
**Avance (2026-12-03, rama `feature/learning-lecciones-sectores`), contenido de Josué:** 4 lecciones nuevas, de sectores que no tenían una: El Capulí (A2), la Puerta de la Ciudad (B2), el Mayorista (B3) y Sauces Norte (C6). Explora pasa de 3 a 7 lecciones, agrupadas por zona de sur a norte.
- Cada lección tiene 3 pasos que citan el periódico, una trivia de 3 preguntas (opción múltiple y verdadero o falso) y una misión especial.
- El exportador rechaza una pregunta repetida en dos lecciones y una misión que pide una lección que no existe.
- Faltan los otros 7 sectores, las tres dificultades por sector, la revisión docente y recargar `dev` (TODOS).

**Avance (2026-12-04, rama `feature/mvp-cierre`):** los 7 sectores que faltaban (A1, A4, B1, C2, C3, C4 y C5) tienen su lección, su trivia y su misión. Explora tiene 14 lecciones y 42 preguntas. Faltan las tres dificultades por sector, la revisión docente y recargar `dev`.

### Sprint 9 — Estabilización y publicación (F5.1 · F5.2 · F5.3)

| Quién | Historia | Tareas |
|---|---|---|
| Alberto | F5.1 | **Prueba con usuarios n.º 3** y cierre de hallazgos |
| Cody | F5.2, F5.3 | Bug bash, pruebas de integración y rendimiento · checklist de seguridad (TESTING_DEPLOYMENT §1.6) · ícono con `flutter_launcher_icons`, capturas y descripción · política de privacidad (incluye a adolescentes de 13 a 17) · formulario de Seguridad de los datos y declaración de público objetivo (13 años o más) en Google Play |
| Josué | — | Pulido de juegos y textos con docentes · revisión del microcopy contra el estándar (§10) |

**Criterio de salida:** cero errores críticos abiertos (F5.2) · APK en Firebase App Distribution para docentes · app lista para revisión en Google Play (F5.3).
**Avance (2026-11-27, rama `feature/microcopy-retos-lecciones-misiones`):** primera pasada del microcopy de Josué contra el §10, con la enmienda E-02, en learning, games y missions:
- Misiones dice "desde un lugar seguro, sin acercarte al agua" en vez de "con una persona adulta", y ya no llama "retos" a las misiones, porque Retos es la pestaña (ADR-0028).
- El pie de Retos nombraba al "Taller Urbano I", que solo firma una figura; el periódico es del Taller de proyectos urbano arquitectónicos II.
- Los aciertos dicen "¡Correcto!" en todas las mecánicas, como la trivia, y las instrucciones van sin exclamación.
- La retroalimentación de las lecciones ya no empieza con "¡Muy bien!", "¡Exacto!", "¡Bien!" o "¡Casi!", porque el titular ya dice "¡Correcto!" o "Era la B: …". Dos textos de error que eran pistas ("Piensa en…") ahora explican.

Faltan la revisión docente y la misma pasada en los módulos de Cody y en `core/` (TODOS).

**Avance (2026-12-09, #38, en `main`), F5.2 adelantado:** una revisión de toda la app con `main` hasta #37. Corrige cuatro errores: un 422 de `POST /events` ya no invita a reintentar en la lección, la trivia y los retos; la lección ya no dice "Ya habías terminado" cuando quedó pendiente o sin cuenta; un alias propuesto ya no puede formar una palabra bloqueada; y la ficha del sector cuenta bien sus secciones. Además, tres repositorios dejan de usar `SharedPreferences` fuera de `datasources/` y `LoginViewModel` deja de leer un repositorio. Con capturas a 360 de ancho y el texto al 130 % se corrigieron las métricas que partían palabras (E-08) y el chip de la misión del día. Faltan las revisiones de Alberto, Cody y los tres.

**Avance (2026-12-15, #40 y #41, en `main`), F5.2 (ADR-0041 y E-11):** una mejora de la UI pensando en el público (§2).
- **Para el público general,** Inicio dice cómo están los tres ríos, con su caudal y su peligro, y Eco-Datos empieza por los ríos, salvo que haya una alerta vigente.
- **Para los jóvenes,** las lecciones, los retos y las misiones especiales van en listas de filas, con la dificultad, el avance y las Gotas XP de cada uno, y Lecciones muestra "Tu avance". Las listas miden entre un tercio y casi la mitad menos.
- **Textos:** la cabecera dice "Gotas XP" donde cabe, y salen los últimos "con una persona adulta" (E-02).

Probado en el emulador con datos reales (TRAZABILIDAD §8.20). Faltan las revisiones de Cody, Alberto y los tres, y decidir si cada lección y cada reto deben decir que ya se terminaron (TODOS).

**Avance (2026-12-21, rama `feature/core-firebase-dev-funcional`), F5.2 (ADR-0043):** el modo servidor queda listo para `dev`: `render.yaml`, contenido y reglas al día, y nada se pierde con la API dormida. Ya guarda en `dev` con la API en una computadora; falta desplegarla en Render.

**Avance (2026-12-21, #43), F5.2 (ADR-0042 y E-12 a E-14):** menos carga visual y de información, para el mismo público (§2).
- **La seguridad, una vez:** en Eco-Datos, ahora "Cómo están los ríos", el consejo y el botón del 911 van en un solo recuadro, en lugar de cuatro consejos y dos botones. Lo que indica el INAMHI se pliega en "Ver detalle".
- **Eco-Datos, una cosa a la vez:** debajo del carrusel, las pestañas Caudal, Alertas y Periódico del río elegido. El caudal muestra un tramo a la vez, que se elige con pastillas, y cada dato del periódico se abre al tocarlo.
- **El detalle, plegado:** la fuente y los sectores de cada tramo, los sensores, los titulares del sector y el trazado del río.
- **Sin repetir:** Inicio deja el río destacado y los accesos rápidos, y el saludo ya no repite las Gotas XP de la cabecera. Perfil muestra las 3 insignias más cerca de lograrse.
- **Lecciones en una tabla:** numeradas de sur a norte, con una banda por zona y la dificultad en su columna. "Sigue aprendiendo" es una sección de Inicio con su título y el avance.
- **Resultado:** a 360 de ancho, Eco-Datos baja de 5,8 pantallas a 1,9 en la pestaña que se abre primero, Inicio de 2,6 a 1,7, Lecciones de 2,8 a 2,6, Perfil de 2,3 a 1,6, la ficha del sector de 2,2 a 1,7 y la del río de 3,8 a 3,2.

Probado en capturas a 360 de ancho y en el emulador de Android (TRAZABILIDAD §8.21). Faltan las revisiones de Cody, Alberto y los tres, y probarlo en un teléfono.

---

## 6. Pruebas con usuarios (F5.1, continuo)

Al menos una sesión antes del 31 de diciembre, más pruebas de pasillo cuando hagan falta.

- **Permisos.** Si participan menores de 18, con autorización escrita de su representante. Sin grabar rostros ni guardar nombres, con cuentas de prueba en `dev`.
- **Formato.** 20 minutos por persona o grupo pequeño con 3 a 5 tareas concretas ("encuentra el río Zamora en el mapa", "reporta basura en tu sector"). Se observa sin ayudar.
- **Qué se mide.** Tareas completadas sin ayuda, toques hasta el objetivo, momentos de confusión y palabras que no se entienden.
- **Quiénes.** Jóvenes de 13 a 17 y adultos.
- **Registro.** `docs/user-testing/sesion-N.md`, del que salen issues priorizados.

---

## 7. Línea de corte del MVP (31 de diciembre de 2026)

**No se recorta:** ríos, mapa y fichas · lecciones · cuentas con correo y Google, y explorar sin cuenta (ADR-0026) · eventos y Gotas XP seguros, con las fuentes de ADR-0027 · Eco-Datos (aunque sea editorial) · reportes con moderación · insignias básicas · offline básico · checklist de accesibilidad §2.1.

**Se recorta en este orden** si el calendario aprieta:

1. Canjes en el mundo real (D6).
2. Rediseño de los minijuegos (D11): si no llega, se mantienen los juegos de ADR-0024. *(2026-11-25: la propuesta de ADR-0028 ya está implementada; sale de esta lista cuando se integre.)*
3. Foto en los reportes.
4. Notificaciones push (F4.1; RF-10 ya las marcaba como fase 2).
5. Tótems QR (D1).
6. Mascota animada (F3.5), que queda estática.
7. Ranking (D12), salvo que se decida necesario.

**Fuera de la v1:** vista docente y familia (F4.3) y el rango de edad, por ADR-0026.

---

## 8. Riesgos del plan

| Riesgo | Mitigación |
|---|---|
| Escribir el contenido con "Saber más" para 12 sectores es mucho trabajo y no es código | Carril de contenido en todos los sprints: cada dueño carga el contenido de su módulo; se pide apoyo a estudiantes del taller y revisión docente |
| Los permisos para probar con menores llegan tarde | Probar primero con mayores de 18; pedir los permisos de menores con tiempo |
| Los tótems físicos dependen de terceros | Probar con QR impresos en la universidad; la app no depende de que los tótems existan |
| Mapbox y las animaciones pesan en teléfonos de gama básica | Conseguir un dispositivo de referencia en el Sprint 1 y medir desde el Sprint 4 |
| Arranque lento del backend gratuito (Render) | Cola de eventos con interfaz optimista (ADR-0004) |
| Cambios del wireframe a mitad de camino | El estándar es la fuente de verdad visual; los cambios grandes entran como enmienda al estándar, no en PRs sueltos |
| Alberto concentra muchas historias (F0.2, F2.2, F2.3, F3.2, F3.3, F4.1, F4.4, F5.1) | Revisar la carga al cerrar cada sprint; Josué apoya en F3.5 y Cody en F4.3 |

---

## 9. Mantenimiento de este plan

- Se actualiza al cerrar cada sprint: marcar lo hecho, mover lo pendiente y registrar las decisiones D1–D12 a medida que se cierran.
- Las decisiones de arquitectura se registran como ADR en `docs/adr/`; las visuales, como enmienda a `ESTANDAR_DE_DISENO.md`. ADR-0009 es la propuesta de D1; ADR-0010 queda sin usar porque D3 se descartó (ADR-0026).
- Al cerrar cada trabajo, no solo cada sprint, se actualiza [TRAZABILIDAD.md](TRAZABILIDAD.md): el estado de cada historia, sus archivos de código y pruebas, y las desviaciones respecto a estos documentos.
