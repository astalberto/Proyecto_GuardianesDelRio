# ADR-0032: Advertencias oficiales del INAMHI (CAP) como segunda fuente de las alertas de crecida

- **Estado:** Propuesta (2026-12-03, rama `feature/notifications-alertas-crecida`, en pruebas; no está en `main`). Amplía ADR-0031, también de Alberto (notificaciones, RF-10). Cambia contratos (`alerts/`, `config/flood_watch` y la respuesta de `POST /notify/flood-check`), así que necesita la aprobación de los tres.
- **Contexto:**
  - Las alertas de ADR-0031 salen del caudal que modela GEOGLOWS, sin revisión humana. Por eso la app dice "Es un pronóstico, no una alerta oficial". El equipo preguntó si alguien valida esas alertas y si se pueden traer las del ECU 911.
  - Fuentes revisadas el 2026-12-03:
    - **ECU 911:** atiende emergencias, pero no emite advertencias ni publica una API o datos abiertos. Sus datos se piden por trámite, a veces con acuerdo de confidencialidad. **No se puede usar.**
    - **Secretaría de Gestión de Riesgos:** declara los niveles de alerta en su web y en el portal Alertas Ecuador, pero sin un feed legible por máquina. **No se puede usar por ahora.**
    - **INAMHI:** publica sus advertencias meteorológicas en **CAP 1.2** (OASIS) en `https://cap-sources.s3.amazonaws.com/ec-inamhi-es/rss.xml`, registrado en el registro de autoridades de alerta de la OMM, y son de dominio público. El feed está vivo: tenía 26 mensajes del 17 de noviembre al 1 de diciembre de 2026.
  - Cómo es el feed del INAMHI:
    - cada advertencia sale como varios mensajes, uno por severidad (Moderate, Severe o Extreme);
    - cada mensaje trae su polígono, `onset`, `expires`, el titular, las instrucciones y un enlace al PDF oficial;
    - en las 5 advertencias del último mes, la ciudad de Loja cayó dentro del polígono de 1 o 2 mensajes, con severidad Moderate o Severe.
- **Decisión:**
  1. **Segunda fuente, oficial: el feed CAP del INAMHI.** La lee la misma pasada de `FloodWatchService`, con el mismo cron, `POST /notify/flood-check` y `scripts/flood_check.py`. GEOGLOWS sigue: avisa por tramo de río, mientras que el INAMHI avisa de lluvias por zona.
  2. **Entrada no confiable** (`services/official_alerts.py`, `InamhiCapClient`; SECURITY §8):
     - no acepta DTD ni entidades (evita XXE y la expansión de entidades);
     - corta los documentos de más de 512 KB y no sigue redirecciones;
     - solo sigue los enlaces https que están en la misma carpeta del feed, de los últimos 7 días y como mucho 30;
     - valida el CAP 1.2: identificador, fechas con zona, `expires` posterior a `onset`, severidad conocida, polígonos con coordenadas válidas y un largo máximo de los textos;
     - un mensaje inválido se salta; si el feed entero falla, sale `ProviderError` y el resultado `inamhi` queda en `failed`, sin detener los tramos.
  3. **Solo lo que cubre Loja.**
     - Un mensaje cuenta si está vigente, tiene `status: Actual` y no es `Cancel`.
     - Además, su polígono debe contener el anclaje de alguno de los 11 sectores con riesgo de inundación. Los puntos viven en `config/flood_watch.official.points` y un test los compara con los `anchor` de `sector_overlay.json`.
     - Moderate es `watch` ("Vigilancia") y Severe o Extreme es `warning` ("Alerta"). Minor no se muestra.
  4. **Una alerta por advertencia.** Por cada día de inicio, en hora de Ecuador, se queda el mensaje de mayor severidad que cubre Loja.
     - Se crea una sola vez `alerts/{yyyymmdd}_inamhi_{nivel}`, create-only como en ADR-0031.
     - Una `watch` no se crea si ya hay `warning` para ese día o el anterior.
  5. **Push solo para lo fuerte.**
     - Se avisa por el tema `flood-alerts` desde `official.pushMinSeverity`, que por defecto es Severe. Una Moderate se ve en la app, pero no suena (`notify: false`).
     - El push que falla se reintenta como en ADR-0031.
     - Las advertencias fuertes también son la excepción al horario silencioso.
  6. **Qué guarda el documento (sin datos personales):**
     - `source: "inamhi"`, `official: true`, `modelled: false`, `issuer`, `capId` y `sentAt`;
     - `label` (el titular en minúsculas), `event`, `severity`, `level`, `areaDesc`, `instruction` y `url` (el PDF, solo si es https);
     - `sectorIds`, `startsAt`, `expiresAt` (el vencimiento del INAMHI), `createdAt`, `notify` y `pushedAt`.
  7. **En la app, el origen siempre se ve.**
     - Cada tarjeta lleva "Oficial · INAMHI" o "Pronóstico". La oficial dice desde cuándo y hasta cuándo rige, y qué sectores cubre.
     - El recuadro final pasa a "De dónde salen las alertas" y explica las dos fuentes. La nota al pie cita al INAMHI junto a GEOGLOWS.
- **Alternativas consideradas:**
  - **ECU 911 o Secretaría de Gestión de Riesgos:** son la referencia oficial ante una emergencia, pero no tienen una fuente legible por máquina. La app sigue remitiendo a las dos.
  - **Reemplazar GEOGLOWS por el INAMHI:** el INAMHI avisa de lluvia por región, no de crecida por tramo. Las dos fuentes juntas dicen más que cada una por separado.
  - **Una alerta por mensaje CAP:** una misma advertencia daría 2 o 3 alertas y 2 o 3 avisos a la vez.
  - **Push también para Moderate:** el INAMHI emite advertencias casi cada semana; sonaría tanto que la gente desactivaría los avisos.
  - **Verificar la firma XML del mensaje:** los mensajes vienen firmados por alert-hub.org, pero validar XMLDSig suma una dependencia y una cadena de confianza que no tenemos. El origen se protege con https, el host y la carpeta del feed (TODOS).
- **Consecuencias:**
  - La pantalla puede mostrar alertas oficiales, y ya no todo es "no oficial".
  - Cada pasada hace 1 petición al feed y hasta 30 a los mensajes, casi siempre menos de 10, porque solo se piden los de los últimos 7 días.
  - Un `Cancel` del INAMHI todavía no apaga la alerta que ya se creó: queda hasta su `expires` (TODOS). En el último mes el feed no tuvo ninguno.
  - La app todavía no abre el PDF oficial: haría falta `url_launcher` detrás de un DataSource (TODOS). El enlace queda guardado en `url`.
  - Si el INAMHI cambia la carpeta del feed, basta con cambiar `INAMHI_CAP_FEED_URL`.
