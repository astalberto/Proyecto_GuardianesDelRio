# ADR-0030: Moderación de reportes y retiro de `GET /reports/all`

- **Estado:** Propuesta (2026-12-03). Implementada en `main` con #24; falta la aprobación de los tres.
  - Implementa la ruta `PATCH /admin/reports/{id}` que ADR-0029 dejó pendiente y resuelve la consecuencia de ADR-0029 sobre `GET /reports/all` (TRAZABILIDAD, desviación 55).
  - Cambia el contrato de la API y el esquema de eventos (`report_approved` pasa a existir de verdad): necesita la aprobación de los tres.
- **Contexto:**
  - Desde ADR-0025, los reportes llegan al backend, pero nadie los revisa: todos se quedan en "Recibido". La app ya escucha el estado en Firestore, así que "Mis reportes" vería el cambio sin código nuevo.
  - API_CONTRACTS §3.2 reserva `report_approved` como evento del backend, con ID `{uid}_{reportId}_report_approved` y sin fecha (uno en la vida). Pero `POST /events` solo acepta los tipos que manda la app (`CLIENT_TYPES`) y no había otra forma de registrar un evento.
  - `GET /reports/all` deja a cualquier sesión, también a un invitado, leer todos los reportes con su descripción libre, aunque no estén moderados. Choca con la regla 7 (nada público sin moderación). Ninguna pantalla de la app la usa, y el admin ya tiene `GET /admin/reports`.
  - El valor en Gotas XP de `report_approved` es de D6: hoy no hay regla en `config/gamification`, así que el evento suma 0.
- **Decisión:**
  1. **`PATCH /admin/reports/{reportId}`**, solo para `admin`. El cuerpo es `{"status": ...}`, con `in_review`, `approved`, `resolved` o `rejected`; un campo de más o `received` dan 422, porque un reporte moderado no vuelve a "Recibido". Guarda `status`, `moderatedBy` (el `uid` del admin) y `moderatedAt`, y responde 200 con el reporte completo. Si no existe, 404 `report_not_found`. Si ya tenía ese estado, no reescribe nada y responde 200, así un reintento del panel no cambia quién moderó.
  2. **`refId` del evento = el `id` que generó el teléfono**, es decir, el ID del documento sin el prefijo `{uid}_`. El ID del evento queda `{uid}_{clientId}_report_approved`, como pide §3.2. Usar el ID del documento entero repetiría el `uid` (`{uid}_{uid}_{clientId}_…`).
  3. **Vía de servidor explícita:** `ProgressService.record_server_event`, con su propia lista de tipos (`SERVER_TYPES = {"report_approved"}` en `services/event_ids.py`). Usa el mismo motor y la misma idempotencia que `submit` (el evento se crea una sola vez, en transacción). `POST /events` sigue rechazando `report_approved` con 422: no se agrega ningún flag que afloje `check_event_id`.
  4. **Orden y reparación:** primero se guarda el estado del reporte y después se registra el evento. Si las reglas no están (`config/gamification`), la API responde 503 `rules_unavailable` con el estado ya guardado. El evento se intenta también cuando el reporte ya estaba aprobado, así que reintentar repara el evento que faltó. El ID determinista impide sumar dos veces: aprobar dos veces, o aprobar, rechazar y volver a aprobar, deja un solo evento.
  5. **Sin evento para un invitado:** el reporte de una cuenta anónima se aprueba, pero no registra `report_approved`. Un invitado no suma progreso (ADR-0026).
  6. **Aprobar no avanza la racha del autor:** la racha cuenta los días en que la persona hizo algo, y aprobar lo hace un admin. `points_engine.NO_STREAK_TYPES` excluye `report_approved` de `_advance_streak`. El motor de la app no cambia, porque nunca procesa eventos del servidor.
  7. **Se retira `GET /reports/all`**, junto con `list_public`, `PublicReport`, `PublicReportList`, `public_id` y sus pruebas. El admin usa `GET /admin/reports`. La capa pública del mapa tendrá su propio diseño (TODOS, "Capa de reportes aprobados y `GET /reports`"), con solo `approved` y sin nada que identifique a quien reportó.
  8. **En la app:** "Cambiar estado" en cada reporte de `/perfil/admin/reportes` abre una hoja con los estados posibles. Antes de aplicar se pide confirmación, explicando qué pasa con ese estado, y al terminar aparece un mensaje con el resultado. Si algo falla, la lista se vuelve a cargar, porque el estado pudo quedar guardado aunque el evento fallara.
- **Alternativas consideradas:**
  - **Dejar `GET /reports/all` solo para `admin`:** duplica `GET /admin/reports`.
  - **Que `GET /reports/all` liste solo `approved` y `resolved`:** abre un listado público sin consumidor y antes de diseñar la capa del mapa.
  - **Un flag en `submit` para aceptar tipos de servidor:** debilita la validación de lo que manda la app, y un error en el flag abriría `report_approved` a cualquier cliente.
  - **Registrar el evento antes de guardar el estado:** si guardar el estado falla después, queda un reporte "Recibido" que ya sumó.
  - **Una transacción que cubra el reporte y el progreso:** son documentos de dos servicios distintos. El reintento idempotente da el mismo resultado sin acoplarlos.
- **Consecuencias:**
  - "Mis reportes" muestra el estado nuevo sin cambios en la feature `reports`.
  - `report_approved` suma 0 Gotas XP hasta que D6 le ponga un valor en `config/gamification`. Ya cuenta para misiones o insignias que lo usen.
  - El evento guarda `source: "server"` para distinguirlo de los que manda la app.
  - Avisar al autor por FCM es del Sprint 7. La foto y la capa del mapa siguen pendientes, ahora sin bloqueo.
  - Si en el futuro hace falta un rol `moderator` (ADR-0029 lo quitó), alcanza con aceptarlo en el guardián de esta ruta.
