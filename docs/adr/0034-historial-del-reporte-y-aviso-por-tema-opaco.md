# ADR-0034: Historial del reporte y aviso por un tema opaco por cuenta

- **Estado:** Propuesta (2026-12-04). Implementada en `main` con #32; falta la aprobación de los tres.
  - Cambia el contrato de la API (`Profile.pushTopic`) y el modelo de datos (`Report.history`): necesita la aprobación de los tres.
  - Cierra la lección "cerrar el ciclo del reporte" del cierre del MVP. Implementa el "aviso de cambio de estado de reporte" del Sprint 8 (RF-10), que ADR-0030 y ADR-0031 dejaron pendiente.
- **Contexto:**
  - Desde ADR-0030 la moderación cambia el estado, pero quien reporta solo ve el último. No sabe cuándo cambió ni le llega ningún aviso.
  - ADR-0031 eligió FCM por tema y descartó guardar tokens de dispositivo (`POST /notify/register`) para no guardar datos del teléfono de adolescentes. Un tema público por cuenta, como `user-{uid}`, dejaría que cualquiera que conozca un `uid` se suscriba a los avisos de otra persona.
- **Decisión:**
  1. **Historial.** `reports/{id}.history` es una lista de `{status, at}`. `POST /reports/new` la arranca con `received`, y cada cambio de estado en `PATCH /admin/reports/{id}` agrega un paso. No guarda quién moderó, porque el historial lo lee el autor. `moderatedBy` sigue solo en `/admin`.
  2. **Reportes anteriores.** Un reporte creado antes de este ADR no trae `history`. La app arma su historial con "Recibido", fechado en `createdAt`, más los pasos que traiga.
  3. **Tema opaco por cuenta.** El tema es `acct-` seguido de los primeros 32 caracteres hexadecimales del HMAC-SHA256 del `uid`, con la clave `PUSH_TOPIC_SECRET` (env var, secreta). Es estable y no se guarda en ningún lado. Sin la clave no se puede adivinar el tema de otra cuenta. Si el servidor no tiene la clave, no hay tema y no se envía nada.
  4. **La app recibe el tema en `POST /me` y en `PATCH /me` (`pushTopic`).**
     - Se suscribe al entrar con una cuenta y se desuscribe al cerrar sesión, al borrar la cuenta o al pasar a invitado.
     - El teléfono recuerda el par `{uid, tema}` para no pedirlo en cada inicio y para poder desuscribirse, porque FCM no deja preguntar a qué temas está suscrito.
     - En web y en el modo local no hay push.
  5. **El aviso** se envía solo si el estado cambió y el reporte es de una cuenta, nunca de un invitado.
     - Dice "Tu reporte cambió de estado" y "Ahora está: Aprobado.", sin la descripción ni el sector, porque se ve en la pantalla bloqueada.
     - `data` lleva `type: report_status`, el `reportId` del teléfono y el estado.
     - Si FCM falla, se registra en el log y la moderación queda guardada igual.
- **Alternativas consideradas:**
  - **Guardar tokens en `users/{uid}/devices`.** Es más preciso, pero revierte ADR-0031 y la desviación 59, y obliga a borrar los tokens con la cuenta.
  - **Tema `user-{uid}`.** Es más simple, pero cualquiera con un `uid` se suscribe.
  - **Una bandeja `notifications/{uid}/items`** (DATA_MODEL). Queda para más adelante: el historial en el reporte ya cierra el ciclo.
- **Consecuencias:**
  - Hay una env var secreta nueva en el backend y en Render: `PUSH_TOPIC_SECRET`. Cambiarla deja a los teléfonos en el tema viejo hasta su próximo `POST /me`. Para eso, hay que borrar la preferencia `report_push_*` o reinstalar la app.
  - Con la app abierta no se muestra el aviso, porque falta el manejador `onMessage` (TODOS). "Mis reportes" igual se actualiza en vivo.
  - En iOS hace falta APNs, como en las alertas (TODOS).
  - En Android 13 o superior, el aviso se ve solo si la persona dio permiso de notificaciones. Hoy el permiso se pide en Alertas.
