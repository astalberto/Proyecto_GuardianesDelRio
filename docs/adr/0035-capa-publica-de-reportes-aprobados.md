# ADR-0035: Capa pública de reportes aprobados con `publicReports`

- **Estado:** Propuesta (2026-12-04). Implementada en `main` con #32; falta la aprobación de los tres.
  - Cambia el modelo de datos, las reglas y SECURITY: necesita la aprobación de los tres.
  - Resuelve el pendiente de ADR-0030 (decisión 7) y las desviaciones 17 y 28.
- **Contexto:**
  - El mapa tiene que mostrar los reportes aprobados, para que reportar se vea útil. La regla de `reports` deja leer solo los propios, porque el documento lleva el `uid` (regla 7).
  - `GET /reports` estaba reservado para esta capa, pero la API todavía no está en Render. Además, la regla 8 pide que las lecturas vayan por el SDK de Firestore.
- **Decisión:**
  1. **Colección `publicReports/{publicId}`**, escrita solo por el backend. Lleva solo `category`, `sectorId`, `status` (`approved` o `resolved`) y `updatedAt` (`moderatedAt`). Nunca lleva `uid`, `anonymous`, la descripción, la foto ni el ID del reporte, que empieza por el `uid`.
  2. **`publicId` al azar** (uuid4). Se guarda en el reporte privado la primera vez que se aprueba o se atiende, así que el reporte conserva el mismo punto del mapa si pasa de aprobado a atendido.
  3. **`PATCH /admin/reports/{id}`** publica, o reescribe, la copia en `approved` y en `resolved`. En cualquier otro estado la retira.
  4. **El borrado arrastra la copia.** Borrar el reporte (`DELETE /admin/reports`) o la cuenta (`DELETE /me`, `DELETE /admin/users`) borra también su copia pública.
  5. **Regla:** `publicReports` la lee cualquiera con sesión, también un invitado, porque es contenido informativo. Nadie la escribe desde la app, ni un admin.
  6. **App:**
     - El mapa lee hasta 200 documentos, los más recientes primero, una vez al abrirlo.
     - El filtro "Reportes" resalta los sectores con reportes, reusando `emphasizedSpotIds`, sin capas nuevas de Mapbox.
     - El panel de cada sector lista categoría, "Aprobado" o "Atendido" y fecha, con una leyenda: «Nunca se muestra quién los envió».
     - Si la capa no se puede leer, el mapa se muestra sin ella.
  7. **La ubicación es el sector, no un punto GPS**, como el reporte mismo (plan §2.4).
- **Alternativas consideradas:**
  - **`GET /reports` en la API.** Duplica una lectura que el SDK hace sola, y depende de Render.
  - **Un documento agregado, como `rankings/{scope}`.** Tiene un límite de 1 MiB y obliga a reescribirlo entero en cada moderación.
  - **Abrir `reports` con un filtro de estado.** Expondría el `uid`.
- **Consecuencias:**
  - La foto del reporte no se publica: solo la ve el moderador (decisión del 2026-12-04).
  - Cada apertura del mapa cuesta hasta 200 lecturas. Si la capa crece, conviene paginar o resumir por sector.
  - Un reporte aprobado antes de este ADR no tiene copia pública hasta que se vuelva a moderar.
