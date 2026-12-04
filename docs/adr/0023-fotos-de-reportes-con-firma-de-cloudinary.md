# ADR-0023: Fotos de reportes con firma de Cloudinary

- **Estado:** Propuesta (2026-11-19).
  - Completa ADR-0008 con las condiciones del endpoint de firma. Necesita la aprobación de los tres.
  - Las decisiones salieron de la revisión de ingeniería del plan: D1, D8 y D9.
- **Contexto:**
  - ADR-0008 eligió Cloudinary porque Firebase Storage exige el plan Blaze.
  - Desde el 3 de febrero de 2026, un proyecto Spark no tiene acceso a ningún bucket, ni siquiera al predeterminado. Blaze conserva un uso sin costo (unos 5 GB), pero exige una cuenta de facturación.
  - Las fotos necesitan además el consentimiento de D3, moderación y `POST /reports`, y nada de eso existe todavía.
- **Decisión:**
  1. **Endpoint.** `POST /reports/upload-signature` firma con `cloudinary.utils.api_sign_request` una subida a la carpeta `reports/{uid}`, con la hora y los formatos permitidos.
  2. **Credenciales.** El backend lee `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY` y `CLOUDINARY_API_SECRET` del entorno. Solo el *secret* es secreto: la *key* viaja a la app en cada subida firmada.
  3. **Apagado por defecto.** `PHOTO_UPLOADS_ENABLED` vale `false`, y mientras esté apagado el endpoint responde 503, aunque las claves estén configuradas (D9).
  4. **Sin invitados.** Un token de invitado (anónimo) recibe 403; solo las cuentas pueden pedir una firma (D8).
  5. **App.** Su zona de foto sigue en "Muy pronto" hasta que existan D3, la moderación y `POST /reports`.
- **Alternativa considerada:** Firebase Storage en Blaze, con un aviso de presupuesto. Sería más simple: el SDK sube directo y lo protegen las reglas de Storage. Pero exige una cuenta de facturación y cambia ADR-0004 y ADR-0008. Queda para que lo decida el equipo.
- **Consecuencias:**
  - El límite de tamaño necesita un *upload preset* de Cloudinary: la firma sola no lo impone.
  - Falta limitar la frecuencia de llamadas (SECURITY §5).
- **Actualización (2026-12-04, cierre del MVP):**
  - La app ya tiene la foto: la toma o la elige, la achica (1600 px, calidad 75) y la sube justo antes de `POST /reports/new`. Si la firma responde 503, el reporte va sin foto.
  - La firma acepta `{reportId}` y firma `public_id` = `reports/{uid}/{reportId}` (reintentar reemplaza la misma foto) y `upload_preset` si existe `CLOUDINARY_UPLOAD_PRESET`.
  - Borrado: `PhotoStore` (Admin API de Cloudinary) borra la foto con el reporte y `reports/{uid}/` con la cuenta, antes que los datos.
  - La foto solo la ve la moderación (decisión del 2026-12-04).
  - Para encenderla en `dev` faltan pasos a mano: `CLOUDINARY_API_SECRET`, el preset firmado con límite de tamaño y `PHOTO_UPLOADS_ENABLED=true`.
  - `backend/.env.example` trae el nombre de la nube y la key; el secret va solo en el `.env` local o en Render.
