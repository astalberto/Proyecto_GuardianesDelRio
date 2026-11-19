# ADR-0009: Tótems QR (decisión D1)

- **Estado:** Propuesta (2026-11-19).
  - Es la decisión pendiente D1 del plan (§3), a cargo de Cody y Alberto.
  - Agrega una entidad y un tipo de evento al contrato compartido, así que necesita la aprobación de los tres.
  - **Sin código:** el escáner sigue en "Próximamente" hasta que se apruebe.
- **Contexto:**
  - El estándar y el wireframe incluyen un botón central "Escanear", un álbum de sellos y una recompensa por escanear tótems junto a los ríos.
  - DATA_MODEL y API_CONTRACTS no los tienen.
  - Además, alguien tiene que fabricar e instalar los tótems físicos.
- **Decisión propuesta:**
  1. **Colección `totems/{totemId}`:** `sectorId`, `title`, `active` y `rewardPoints` como dato de configuración (D6). Solo el backend o el seed la escriben; la lee quien tenga sesión.
  2. **Contenido del QR:** `gdr://totem/{totemId}?v=1`. Un QR es público (cualquiera lo puede fotografiar), así que no es secreto: el límite lo pone la idempotencia.
  3. **Evento `totem_scanned`:** con `refId` = `totemId` y un ID único de por vida, `{uid}_{totemId}_totem_scanned`. Cada tótem puntúa una sola vez por persona.
  4. **Validación:** `POST /events` comprueba que el tótem exista y esté activo, y suma los puntos según las reglas (ADR-0022).
  5. **Cámara:** detrás de un DataSource con sustituto para la web (CLAUDE.md), y el permiso se pide en contexto (plan §2.5).
- **Consecuencias:**
  - Antes de construirlo hay que acordar dónde irán los tótems, cuántos son y quién los instala.
  - Al aprobarlo: API_CONTRACTS §3.2 gana `totem_scanned`, DATA_MODEL gana `Totem` y `firestore.rules` gana `totems`, con sus pruebas.
