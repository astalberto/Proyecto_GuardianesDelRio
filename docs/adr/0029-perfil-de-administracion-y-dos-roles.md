# ADR-0029: Perfil de administración y dos roles

- **Estado:** Propuesta (2026-11-28, rama `features/soycody/superusuario`).
  - Modifica la decisión 7 de ADR-0026: se quita el rol `moderator`.
  - Toca módulos de los tres: cuentas (Alberto), juegos y lecciones (Josué) y reportes. Necesita la revisión de los dueños y la aprobación de los tres para los contratos.
- **Contexto:**
  - ADR-0026 definió tres roles (`user`, `moderator`, `admin`), pero nadie usaba `moderator`: la moderación de reportes todavía no existe.
  - Hacía falta que alguien del equipo pudiera revisar y limpiar lo que entra (reportes, cuentas) y ajustar los juegos sin tocar Firestore a mano.
  - CLAUDE.md dice que la administración de la v1 es "por scripts y API", sin panel web. La app es solo móvil.
- **Decisión:**
  1. **Dos roles:** `user` (por defecto) y `admin`, como custom claims. `POST /admin/users/{uid}/role` acepta solo esos dos; un token con el rol viejo `moderator` no entra a `/admin`.
  2. **Qué puede hacer un admin** (rutas bajo `/admin`, todas con 403 `forbidden` si el claim no es `admin`):
     - **Reportes:** `GET /admin/reports` (todos, con todos sus campos, también el `uid`; filtros `sectorId`, `status` y `limit`) y `DELETE /admin/reports/{reportId}` (borrado definitivo).
     - **Usuarios:** `GET /admin/users` (alias, rol, proveedor y fecha; nunca el correo, regla 7) y `DELETE /admin/users/{uid}` (el mismo borrado en cascada que "Eliminar mi cuenta"; 400 `cannot_delete_self` si el admin intenta borrarse a sí mismo).
     - **Juegos:** `GET /admin/quizzes` y `PATCH /admin/quizzes/{lessonId}/questions/{questionId}` (texto, opciones, respuesta correcta y comentarios; 422 si la correcta no apunta a una opción), `GET /admin/games` y `PATCH /admin/games/activities/{activityId}` (`{enabled}`).
  3. **Habilitar por actividad:** el campo `enabled` va en cada elemento de `games/{gameId}.activities[]`. Sin el campo, la actividad está habilitada.
  4. **Borrar es definitivo**, para reportes y cuentas: coherente con "Eliminar mi cuenta borra todo" (regla 7).
  5. **En la app:** la feature `admin` (`/perfil/admin`), con el panel y una pantalla por área. El acceso aparece en Perfil solo si `users/{uid}.role` es `admin`, y cada pantalla vuelve a comprobarlo con `AdminGate`. Es solo lo que se ve: la API comprueba el claim del token en cada llamada.
  6. **Solo en el modo servidor:** en el modo local no hay API ni cuentas, así que no hay administración.
- **Alternativas consideradas:**
  - **Mantener `moderator`:** sin moderación todavía, era un rol sin permisos propios. Se puede volver a agregar cuando exista `PATCH /admin/reports/{id}`.
  - **Marcar como eliminado en vez de borrar:** permite recuperar, pero agrega un estado que cuidar en cada consulta, y contradice "borra todo".
  - **Panel web:** queda fuera; el producto es solo móvil.
- **Consecuencias:**
  - El primer admin se crea a mano: en el emulador, con `accounts:update` y `customAttributes`; en un proyecto real, con el Admin SDK. Después ese admin asigna los demás.
  - Deshabilitar un juego todavía no se nota: la app no lee `enabled` en Jugar y `POST /events` sigue aceptando actividades deshabilitadas. Es trabajo de la feature `games` (Josué).
  - `seed_firestore.py` reescribe `lessons/` y `games/` con `set()`: recargar el seed deshace las preguntas editadas y los juegos deshabilitados.
  - `GET /reports/all` sigue abierta a cualquier sesión y muestra reportes sin moderar (sin `uid`). Choca con "nada público sin moderación" (regla 7): conviene cerrarla al rol `admin` o retirarla ahora que existe `GET /admin/reports`.
  - Los listados leen como máximo 500 reportes y 1000 cuentas por llamada, para cuidar la cuota de Firestore.
