# ADR-0031: Alertas de crecida con el pronóstico de caudal de GEOGLOWS

- **Estado:** Propuesta (2026-12-03, rama `feature/notifications-alertas-crecida`, en pruebas; no está en `main`).
  - Implementa la parte de RF-10 "Alertas de lluvias intensas o crecidas en sectores de riesgo", de Alberto (notificaciones, F4.1).
  - Agrega `POST /notify/flood-check`, la colección `alerts/` con su regla, `config/flood_watch` y el tema de FCM `flood-alerts`. Cambia contratos: necesita la aprobación de los tres.
- **Contexto:**
  - ARCHITECTURE §1.4 dejaba las alertas de crecidas "diseñadas pero no implementadas en v1". Las crecidas del Malacatos y del Zamora son el problema que más se repite en el periódico (marzo a mayo).
  - Fuentes de datos revisadas el 2026-12-03:
    - **HydroMet / RedHidro (UNL y Municipio):** tiene sensores reales de nivel y lluvia, pero sin una API pública para terceros. **Se descarta.**
    - **Portales CKAN (municipal y Datos Abiertos Ecuador):** solo datos estáticos o históricos, no lecturas en tiempo real. **Se descarta.**
    - **GEOGLOWS ECMWF Streamflow Service:** API REST abierta y sin clave. `GET https://geoglows.ecmwf.int/api/v2/forecast/{river_id}?format=json` da la mediana y la incertidumbre del caudal cada 3 horas, con 15 días por delante, en m³/s. El modelo corre a diario y los datos tienen licencia CC BY 4.0. Es **caudal modelado con el pronóstico del clima, no son sensores**.
  - La API todavía no está en Render y no hay CI (CLAUDE.md, "Estado actual").
  - El plan prohíbe notificaciones entre las 20:00 y las 07:00 (§2.3).
- **Decisión:**
  1. **Fuente única: GEOGLOWS.** `services/hydrology.py` (`GeoglowsClient`) trata la respuesta como entrada no confiable (SECURITY §8):
     - valida fechas con zona horaria, caudales finitos entre 0 y 100 000, y unidades `cms`;
     - descarta el relleno `""`;
     - ante cualquier problema lanza `ProviderError`, que nunca se convierte en una alerta.
  2. **Tramos y umbrales como datos.** Viven en `config/flood_watch`, que se siembra desde `firebase/seeds/app/flood_watch.json`.
     - Son 5 tramos de la red de GEOGLOWS que pasan por Loja: Malacatos sur y centro, Zamora centro y norte, y Jipiro. Están cotejados con el trazado de `river_geometry.json` y cubren los 11 sectores con `flood`.
     - `watch` es el caudal de una crecida de cada 2 años y `warning` el de una de cada 5 años: los periodos de retorno de la simulación retrospectiva de GEOGLOWS (Gumbel, `return-periods.zarr`).
     - Son provisionales hasta revisarlos con la temporada de marzo a mayo.
  3. **Vigilancia cada 3 horas** (`services/flood_watch.py`). Por cada tramo:
     - toma el pico de la mediana dentro de un horizonte de 72 horas;
     - si alcanza un umbral, crea una sola vez `alerts/{yyyymmdd}_{tramo}_{nivel}`. La fecha es la **del pico pronosticado**, en hora de Ecuador, así que el mismo pico visto durante 3 días seguidos es una sola alerta y un solo aviso. Es create-only, como los eventos de progreso: repetir la pasada no duplica ni reenvía;
     - el aviso se marca con `pushedAt`. Si FCM falla, la alerta queda con `pushedAt: null` y la pasada siguiente reintenta el envío (`resent`) hasta marcarla;
     - una `watch` no se envía si hay `warning` para el mismo día de pico o el anterior: sonaría a que el riesgo bajó. Una `watch` sí puede subir a `warning`;
     - el fallo de un tramo no detiene a los demás.
  4. **La alerta no lleva ningún dato personal:** tramo, río, sectores, nivel, pico, umbral, `source: "geoglows"`, `modelled: true`, `createdAt`, `expiresAt` (12 horas después del pico) y `pushedAt`. La regla de `alerts/` deja leerla a cualquiera con sesión, invitado incluido, porque es información de seguridad. Nadie la escribe desde la app.
  5. **Push por tema de FCM (`flood-alerts`), no por token.**
     - La app se suscribe al tema y el backend envía a ese tema con prioridad alta. Nadie guarda el token del teléfono, y no hace falta `POST /notify/register`.
     - Si el push falla, la alerta queda en Firestore y la app la muestra igual.
  6. **Excepción al horario silencioso:** las alertas de crecida salen a cualquier hora, porque son un aviso de seguridad. Los recordatorios siguen respetando el horario de 20:00 a 07:00.
  7. **El texto pone primero la seguridad y dice que no es oficial:** "Aléjate de la orilla y no cruces el río ni las quebradas. Es un pronóstico, no una alerta oficial: ante una emergencia llama al 911". La pantalla remite a la Secretaría de Gestión de Riesgos y al ECU 911, y muestra la atribución CC BY 4.0.
  8. **Dos entradas al mismo servicio:**
     - `POST /notify/flood-check`, protegida con `X-Cron-Key` (`hmac.compare_digest`): 503 `cron_not_configured` sin `CRON_KEY` y 401 `invalid_cron_key`.
     - `backend/scripts/flood_check.py`, que corre con el Admin SDK y no necesita Render. Con `--dry-run` y sin `--project`, lee el seed y no toca Firestore. Sale con error si un tramo no tuvo pronóstico o un aviso no se envió, para que el job quede en rojo.
     - El cron es `.github/workflows/flood-check.yml`, cada 3 horas, con el secret `FIREBASE_SERVICE_ACCOUNT_DEV`.
  9. **En la app:** la feature `notifications` muestra "Alertas de crecida" en `/perfil/alertas`, con acceso desde Perfil para todos. La pantalla tiene, en orden:
     - qué hacer si el río crece;
     - "Activar avisos": el permiso de Android 13+ se pide solo al tocarlo, después de explicar para qué sirve;
     - las alertas de los últimos 7 días, con el nivel en texto ("Vigilancia" o "Alerta") y si sigue vigente.
     - "Avisos activados" combina lo que recuerda el teléfono con el permiso actual. Si sigue activado, se vuelve a suscribir al abrir la pantalla, porque una reinstalación restaura la preferencia pero no la suscripción.
     - Desactivar pide confirmación.
     - En iOS sin APNs, el botón dice que no se puede, no que falta conexión.
     - Sin Firebase o en web (solo desarrollo) no hay push y la lista queda vacía.
- **Alternativas consideradas:**
  - **Sensores de HydroMet (UNL):** son la mejor fuente, pero sin API pública. Se descartó por decisión del equipo.
  - **Precipitación de un servicio del clima (Open-Meteo u otro):** lluvia no es caudal, y GEOGLOWS ya traduce el pronóstico de lluvia a caudal por tramo.
  - **Tokens por dispositivo con `POST /notify/register`:** guardaría un identificador del teléfono por cuenta, y no hace falta para un aviso que va a todos.
  - **Alertas solo por push, sin colección:** no se verían en web, sin permiso ni en un teléfono que no estaba en línea.
  - **Respetar el horario silencioso también para crecidas:** una alerta de noche llegaría a las 07:00, tarde para un aviso de seguridad.
- **Consecuencias:**
  - Se puede probar sin Render: el script con `--dry-run` muestra el pico de cada tramo contra GEOGLOWS real.
  - GEOGLOWS es un modelo global: en quebradas pequeñas puede errar. Por eso el texto nunca la presenta como medición ni como alerta oficial.
  - El push en iOS necesita APNs (cuenta de Apple), que queda pendiente. En Android funciona con el `google-services.json` de cada ambiente.
  - El cron solo corre cuando se crea el secret en GitHub y la rama llega a `main`.
  - Con la app abierta, Android no muestra la notificación: la alerta solo se ve en `/perfil/alertas` hasta que exista un aviso en primer plano (TODOS).
  - `alerts/` crece sin límite: falta decidir la retención (TODOS).
  - Siguen pendientes de RF-10 los recordatorios y el aviso de cambio de estado de un reporte.
  - D5 (calidad del agua, Cody) no cambia. `GeoglowsClient` podría reutilizarse si se decide mostrar caudal en Eco-Datos.
