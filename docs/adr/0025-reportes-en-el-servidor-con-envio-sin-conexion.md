# ADR-0025: Reportes en el servidor, con envío sin conexión y seguimiento desde Firestore

- **Estado:** Propuesta (2026-11-22, rama `feature/reports`).
  - Lleva RF-07 del teléfono al backend en el modo servidor (ADR-0020). El modo local sigue igual (ADR-0016).
  - Cambia contratos de reportes, que son de Alberto (API_CONTRACTS §7): necesita su revisión y la aprobación de los tres.
- **Contexto:**
  - Hasta ahora los reportes se guardaban solo en el teléfono, en "Recibido", y nunca llegaban a nadie que los revisara.
  - Un reporte se hace junto al río, donde puede no haber señal. Si el envío falla, el reporte no se puede perder ni duplicar al reintentarlo.
  - Cuando exista la moderación, el niño tiene que ver el cambio de estado (En revisión, Atendido, No publicado) sin hacer nada.
  - El equipo quiere dejar `GET /reports` libre para listar reportes.
- **Decisión:**
  1. **Ruta.** `POST /reports/new` crea el reporte. `GET /reports` queda para el listado.
  2. **Cuerpo.** `ReportIn`: `{id, clientCreatedAt?, category, sectorId, description?, photoUrl?}`. Un campo de más (`uid`, `status`, `createdAt`) es un 422: el `uid` sale del token, y el estado `received` y la fecha los pone el servidor. Un invitado también puede reportar (`anonymous: true`).
  3. **Validación en el servidor.** El sector tiene que existir en `sectors/`. La foto solo se acepta con `PHOTO_UPLOADS_ENABLED` y desde la carpeta `reports/{uid}` de Cloudinary; con las fotos encendidas es obligatoria salvo en `smell`.
  4. **Idempotencia.** La app genera el `id` (20 caracteres al azar) antes de enviar. El documento es `reports/{uid}_{id}` y se crea con `create()`, que falla si ya existe: un reenvío recibe 200 con el reporte guardado en vez de 201, y no se duplica. El prefijo del `uid` impide que un usuario choque con el ID de otro.
  5. **Sin conexión.** La app guarda el reporte en el teléfono como pendiente ("Por enviar") antes de enviarlo. Si no hay red o la API está dormida, lo reintenta con espera creciente (de 15 s a 10 min) y cada vez que se abre "Mis reportes". Un rechazo definitivo (422, 403) lo quita y avisa.
  6. **Seguimiento.** Nueva regla en `firestore.rules`: cada usuario lee solo sus reportes (`resource.data.uid == request.auth.uid`) y nadie escribe desde la app. "Mis reportes" escucha `reports where uid == yo` y le suma los pendientes del teléfono. Cuando Firestore ya trae uno enviado, se borra su copia local.
  7. **Sin índice compuesto.** La consulta solo filtra por `uid` y la app ordena por fecha: un usuario tiene pocos reportes.
  8. **ID en la app.** El reporte se identifica siempre con el `id` del teléfono, sin el prefijo `{uid}_`, para que las rutas abiertas (confirmación y detalle) sigan funcionando al sincronizar.
- **Alternativas consideradas:**
  - **`GET /reports/mine` en la API:** no toca las reglas, pero no es en tiempo real, despierta Render en cada consulta y va contra la regla 8 de CLAUDE.md (lecturas desde el SDK de Firestore).
  - **Copia en el teléfono más avisos en `notifications/{uid}`:** sirve también para el push, pero es la más compleja y se pierde el historial al cambiar de teléfono.
  - **ID generado por el servidor:** más simple, pero un reenvío tras un corte a mitad de la respuesta duplicaría el reporte.
- **Consecuencias:**
  - La regla de `reports` hay que desplegarla en `dev` (`firebase deploy --only firestore:rules`, desde `main`). Mientras tanto, "Mis reportes" muestra solo lo del teléfono y lo registra en la consola.
  - Los reportes aprobados **no** se abren a todos con esta regla: el documento trae el `uid` (regla 7). La capa del mapa y `GET /reports` necesitan un modelo público sin `uid`.
  - Falta la moderación (`PATCH /admin/reports/{id}`), que es la que cambia el estado, y emitir `report_approved`.
  - Falta limitar la frecuencia de `POST /reports/new` (SECURITY §5).
