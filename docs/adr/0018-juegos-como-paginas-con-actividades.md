# ADR-0018: Juegos como páginas con actividades

- **Estado:** Propuesta (2026-11-18), pendiente de aprobación de los tres porque cambia un contrato de API_CONTRACTS.md §2.1 y el modelo de DATA_MODEL.md. Resuelve el conflicto 2 de DATA_MODEL §4 para el cliente. Se apoya en ADR-0015 y ADR-0017.
- **Contexto:** `Game` tenía exactamente una configuración, pero cada documento del periódico (`A5`, `B4`, `C7`) es una página con varias actividades: 14 en total, de 13 tipos. `FakeGameRepository` lo resolvía inventando un juego por actividad, con IDs que no existen en el seed y una copia de las palabras y grillas del periódico dentro del código Dart.
- **Decisión:**
  1. `Game` representa la página de una zona (`id`, `zone`, `title`, `closingPhrase?`) y contiene `activities[]`.
  2. `GameActivity` trae el `id` del seed, su `type` (los 13 del periódico) y textos. `config` guarda los datos de la mecánica cuando la app los usa: `TriviaConfig`, `WordSearchConfig` o `CrosswordConfig`.
  3. Los juegos llegan a la app como `assets/content/games.json`, generado desde `firebase/seeds/games.json` por `export_app_content.py`. `GameRepositoryImpl` lo lee y `FakeGameRepository` sale de `lib/`: solo queda un catálogo pequeño en `test/helpers/`.
  4. `firebase/seeds/app/game_overlay.json` agrega lo que el periódico no trae: título corto, descripción de nivel 1 y lección de cada trivia.
  5. La Zona de juegos ofrece trivias y minijuegos. Las piezas de lectura (historieta, relato, chiste y dato curioso) no se ofrecen como juegos, y lo marcado como sensible tampoco (plan §2.2).
  6. Del quiz y del verdadero o falso del periódico no se exportan las respuestas: la app no las usa.
- **Consecuencias:**
  - Un documento de Firestore cabe en el modelo, y cada actividad tiene un `id` estable para `game_completed` (ADR-0017).
  - La grilla y las pistas tienen un solo origen, el seed. El exportador rechaza tipos desconocidos, IDs sin el prefijo del juego y juegos sin texto en el overlay.
  - Al leer de Firestore (después de F0.3) habrá que subir también los datos del overlay o unirlos en el backend.
  - Cuatro minijuegos dependen de una ilustración (`requiresImage`): siguen como "Próximamente" hasta decidir cómo adaptarlos.
