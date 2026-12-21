# Decisiones de arquitectura (ADR)

Una decisión por archivo. Esta tabla es el **único lugar** con la lista y el estado de las ADR. TRAZABILIDAD §5 dice dónde se aplica cada una en el código, y TODOS ("Los tres") dice qué falta aprobar.

**Cómo se usa:**
- Una decisión nueva ⇒ un ADR nuevo, con el número siguiente al más alto y el formato de los existentes (Estado, Contexto, Decisión, Alternativas, Consecuencias), en estado *Propuesta*.
- Al cambiar el estado de un ADR, se actualizan su línea **Estado** y la fila de esta tabla en el mismo commit.
- Un ADR no se reescribe para cambiar la decisión: se escribe otro que la reemplace, y la columna "Reemplazo" de esta tabla lo dice.

**Estados:** *Aceptada* (el grupo la aprobó) · *Aceptada por …* (falta el resto) · *Propuesta* (falta la aprobación de los tres).

| ADR | Título | Estado | Fecha | En `main` | Reemplazo o cambio posterior |
|---|---|---|---|---|---|
| [0001](0001-flutter-como-framework-movil.md) | Flutter como framework móvil | Aceptada | 2026-11-14 | ✅ | — |
| [0002](0002-riverpod-para-estado-y-di.md) | Riverpod para estado (MVVM) e inyección de dependencias | Aceptada | 2026-11-14 | ✅ | — |
| [0003](0003-firestore-como-base-de-datos.md) | Cloud Firestore como única base de datos | Aceptada | 2026-11-14 | ✅ | — |
| [0004](0004-fastapi-en-hosting-externo-por-plan-spark.md) | FastAPI en hosting externo gratuito (plan Spark) | Aceptada | 2026-11-14 | ✅ (sin desplegar) | — |
| [0005](0005-mapbox-para-mapas.md) | Mapbox como proveedor de mapas | Aceptada | 2026-11-14 | ✅ | — |
| [0006](0006-puntos-por-eventos-idempotentes-via-api.md) | Puntuación por eventos idempotentes procesados en la API | Aceptada | 2026-11-14 | ✅ | Implementada por 0022 |
| [0007](0007-infraestructura-dentro-de-data.md) | Infrastructure como parte de Data | Aceptada | 2026-11-14 | ✅ | — |
| [0008](0008-cloudinary-en-lugar-de-firebase-storage.md) | Cloudinary en lugar de Firebase Storage | Aceptada | 2026-11-14 | ✅ | — |
| [0009](0009-totems-qr.md) | Tótems QR (D1) | Propuesta | 2026-11-19 | Sin código | — |
| 0010 | *Sin usar.* Estaba reservada para D3, que se descartó (0026) | — | — | — | — |
| [0011](0011-reintentos-acotados-en-riverpod.md) | Reintentos automáticos acotados en Riverpod | Propuesta | 2026-11-17 | ✅ | — |
| [0012](0012-raices-de-composicion.md) | Raíces de composición | Propuesta | 2026-11-17 | ✅ | — |
| [0013](0013-configuracion-del-cliente-en-env.md) | Configuración y claves del cliente en `.env` con envied | Propuesta | 2026-11-17 | ✅ | — |
| 0014 | *Reservada* para la cirugía de los documentos de contenido (TODOS, "Cirugía de los documentos de contenido y ADR-0014"). Todavía no existe el archivo | — | — | — | — |
| [0015](0015-mvp-local-con-contenido-empaquetado.md) | MVP local con contenido empaquetado y backend simulado | Propuesta | 2026-11-17 | ✅ | — |
| [0016](0016-cierre-del-mvp-local.md) | Cierre del MVP local | Propuesta | 2026-11-18 | ✅ | — |
| [0017](0017-refid-por-actividad-en-game-completed.md) | `refId` por actividad en `game_completed` | Propuesta | 2026-11-18 | ✅ | — |
| [0018](0018-juegos-como-paginas-con-actividades.md) | Juegos como páginas con actividades | Propuesta | 2026-11-18 | ✅ | — |
| [0019](0019-lecciones-como-coleccion-sembrada-desde-el-periodico.md) | Lecciones como colección sembrada desde el periódico | Aceptada por Josué | 2026-11-20 | ✅ | — |
| [0020](0020-sesion-con-firebase-auth-y-modos-local-y-servidor.md) | Sesión con Firebase Auth y modos local y servidor | Propuesta | 2026-11-19 | ✅ | La cuenta escolar, reemplazada por 0026 |
| [0021](0021-contenido-en-firestore-con-la-forma-de-la-app.md) | Contenido en Firestore con la forma de la app | Propuesta | 2026-11-19 | ✅ | — |
| [0022](0022-motor-de-puntos-en-el-backend.md) | Motor de puntos en el backend | Propuesta | 2026-11-19 | ✅ | — |
| [0023](0023-fotos-de-reportes-con-firma-de-cloudinary.md) | Fotos de reportes con firma de Cloudinary | Propuesta | 2026-11-19 | ✅ (apagada en `dev`) | — |
| [0024](0024-minijuegos-jugables-y-adaptaciones.md) | Minijuegos jugables, adaptaciones y el Limpiador de Ríos | Propuesta | 2026-11-20 | ✅ | Las cinco adaptaciones, retiradas por 0028 |
| [0025](0025-reportes-en-el-servidor-con-envio-sin-conexion.md) | Reportes en el servidor, con envío sin conexión | Propuesta | 2026-11-22 | ✅ | Que un invitado reporte, reemplazado por 0026 |
| [0026](0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md) | Plataforma de reportes para jóvenes y público general, con cuentas propias y Google | Aceptada | 2026-11-23 | ✅ (#18) | Los roles, cambiados por 0029 |
| [0027](0027-gotas-xp-por-actividad-informativa.md) | Gotas XP por actividad informativa | Aceptada | 2026-11-23 | ✅ (#25) | — |
| [0028](0028-retos-de-concientizacion-para-jovenes-y-adultos.md) | Retos de concientización para jóvenes y adultos (D11) | Propuesta (de Josué) | 2026-11-25 | ✅ (#19) | Las fuentes de un reto, ampliadas a fuentes oficiales por 0038 |
| [0029](0029-perfil-de-administracion-y-dos-roles.md) | Perfil de administración y dos roles | Propuesta | 2026-11-28 | ✅ (#21) | — |
| [0030](0030-moderacion-de-reportes-y-retiro-de-reports-all.md) | Moderación de reportes y retiro de `GET /reports/all` | Propuesta | 2026-12-03 | ✅ (#24) | — |
| [0031](0031-alertas-de-crecida-con-el-pronostico-de-geoglows.md) | Alertas de crecida con el pronóstico de GEOGLOWS | Propuesta | 2026-12-03 | ✅ (#29) | Eco-Datos muestra el caudal de cada pasada desde 0039 |
| [0032](0032-advertencias-oficiales-del-inamhi-en-cap.md) | Advertencias oficiales del INAMHI (CAP) | Propuesta | 2026-12-03 | ✅ (#29) | — |
| [0033](0033-fotos-de-los-rios-con-licencia-libre-empaquetadas.md) | Fotos de los ríos con licencia libre, empaquetadas | Propuesta | 2026-12-04 | ✅ (#31) | — |
| [0034](0034-historial-del-reporte-y-aviso-por-tema-opaco.md) | Historial del reporte y aviso por un tema opaco | Propuesta | 2026-12-04 | ✅ (#32) | — |
| [0035](0035-capa-publica-de-reportes-aprobados.md) | Capa pública de reportes aprobados (`publicReports`) | Propuesta | 2026-12-04 | ✅ (#32) | — |
| [0036](0036-niveles-del-rio-y-tope-diario-de-lo-repetible.md) | Niveles del río y tope diario de lo repetible | Propuesta | 2026-12-05 | ✅ (#33) | — |
| [0037](0037-reorganizacion-de-la-informacion-de-la-app.md) | Reorganización de la información: Reportar en el centro, alertas en `core/`, avisos por zona y ranking borrado | Propuesta | 2026-12-04 | ✅ (#34) | El ranking de muestra (D12) y Escanear en la barra mientras no exista D1. Su bloque "Sensores" lo cambia 0039, y el orden de Eco-Datos, 0041 |
| [0038](0038-retos-ambientales-y-fuentes-oficiales.md) | Retos ambientales (puente, desagüe y ribera) y fuentes oficiales | Propuesta (de Josué) | 2026-12-05 | ✅ (#37) | Enmienda la decisión 5 de 0028. Cómo se juega Destapa el puente lo cambia 0044 |
| [0039](0039-caudal-estimado-en-eco-datos.md) | Caudal estimado de los ríos en Eco-Datos (`riverFlows`) | Propuesta | 2026-12-12 | ✅ (#39) | Cambia el bloque "Sensores" de 0037. Cómo se muestra el caudal lo cambia 0040 |
| [0040](0040-un-rio-por-tarjeta-y-alertas-de-crecida-sin-backend.md) | Un río por tarjeta y alertas de crecida sin backend | Propuesta | 2026-12-15 | ✅ (#39) | Cambia la presentación de 0039, el texto del push de 0031 y el aviso de Inicio de 0037. El «Qué hacer» de cada alerta lo cambia 0042 |
| [0041](0041-los-rios-hoy-en-inicio-y-listas-compactas.md) | Los ríos hoy en Inicio y listas compactas | Propuesta | 2026-12-15 | ✅ (#40 y #41) | Cambia el orden de Eco-Datos de 0037 y la retícula de Retos de la enmienda E-04. Inicio lo cambia 0042 |
| [0042](0042-menos-carga-visual-y-de-informacion.md) | Menos carga visual y de información: la seguridad una vez, el detalle plegado, Eco-Datos por pestañas y las lecciones en una tabla | Propuesta | 2026-12-21 | ✅ (#43) | Cambia el «Qué hacer» de cada alerta de 0040, Inicio de 0037 y 0041, el orden de Eco-Datos y la lista de lecciones de 0041 y el bloque de sensores de 0039 |
| [0043](0043-poner-en-marcha-firebase-dev-y-la-api.md) | Poner en marcha Firebase `dev` y la API: `render.yaml`, service account en una variable, despertar la API y no perder el apodo | Propuesta | 2026-12-21 | ⏳ (rama `feature/core-firebase-dev-funcional`) | Cambia de dónde sale `google-services.json` (0013) |
| [0044](0044-destapa-el-puente-arrastrando.md) | Destapa el puente se juega arrastrando | Propuesta | 2026-12-21 | ⏳ (rama `feature/games-destapa-puente-arrastrando`) | Cambia un reto de 0038 |

**Resumen al 2026-12-21:** 42 ADR: 10 aceptadas por el grupo (0001–0008, 0026 y 0027), 1 aceptada por su dueño (0019) y 31 propuestas. 0010 no se usa y 0014 está reservada.
