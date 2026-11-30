# ADR-0024: Minijuegos jugables, adaptaciones sin ilustración y el Limpiador de Ríos

- **Estado:** Propuesta (2026-11-20), pendiente de aprobación de los tres. *Las cinco adaptaciones sin ilustración (laberinto, une con líneas, reto visual, detective y encuentra los errores) las retira [ADR-0028](0028-retos-de-concientizacion-para-jovenes-y-adultos.md) (2026-11-25), que también suma el contrarreloj al Limpiador.*
  - Cambia la forma de los documentos de `games` (DATA_MODEL §4), el exportador y el seed (Cody).
  - Agrega un juego que no viene del periódico.
  - Mueve `RewardSummary` y los widgets de recompensa a `core/` (Alberto).
- **Contexto:**
  - Con ADR-0018 la Zona de juegos listaba 10 actividades del periódico, pero solo las 2 trivias se podían jugar: las otras 8 seguían como "Próximamente".
  - De esas 8, 4 tenían todos sus datos (2 sopas de letras, el crucigrama y el detective) y 4 dependían de una ilustración impresa (laberinto, encuentra los errores, une con líneas y reto visual).
  - El detective trae preguntas abiertas sin respuestas.
  - El estándar (§13) y RF-06 piden además el minijuego del wireframe, "Limpiador de Ríos" ("Atrapa la basura"), que no está en ninguna página del periódico.
- **Decisión:**
  1. **Seis mecánicas en la app**, con su lógica en `features/games/domain/entities/*_play.dart` (regla 2):
     - sopa de letras: la grilla del periódico, en las 8 direcciones;
     - crucigrama: la cuadrícula se calcula a partir de las pistas, con vuelta atrás, y cabe en 12 columnas;
     - rondas de elegir: modos encontrar, colorear y elegir; las usan el detective, encuentra los errores y el reto visual;
     - une con líneas;
     - laberinto del agua;
     - Limpiador de Ríos.
  2. **Las adaptaciones son contenido, no código.** `firebase/seeds/app/game_overlay.json` suma por actividad:
     - `play`, con los datos jugables;
     - `difficulty` (`easy` o `medium`);
     - `instructions`, cuando la del periódico habla de una ilustración que la app no tiene.
     Se escriben a partir de los sectores del periódico (A2, A3, A4, B2, C3, C5, C6 y la página C7) y esperan revisión docente, como los demás textos de nivel 1. `requiresImage` se conserva como dato de origen; sin `play`, la actividad sigue como "Próximamente".
  3. **Juegos propios de la app aparte del periódico.** Van en `firebase/seeds/app/app_games.json`:
     - en una página `GDR` sin `zoneId` y con `featured: true`, para no atribuirle al taller algo que no hizo;
     - el Limpiador (`GDR-limpiador`, tipo `river_cleaner`) va en la tarjeta héroe de la Zona de juegos.
     `Game.zone` pasa a ser opcional solo para los destacados.
  4. **Cada juego terminado emite `game_completed` por actividad** (ADR-0017), sin puntaje: el backend decide las Gotas XP (30 provisionales, D6) y repetirlo el mismo día no suma. El backend ya valida que la actividad exista en `games/{gameId}`, así que no cambia.
  5. **Sin tiempo ni vidas.**
     - Equivocarse marca la opción como "No era" con texto, sin rojo, y se sigue jugando (checklist §2.1).
     - En el Limpiador, la basura que no se toca da vueltas y los animales que se tocan se van sin castigo.
     - El río empieza a moverse con "Empezar a limpiar" y se queda quieto con "reducir movimiento".
  6. **`SCHEMA_VERSION` sube a 2.** Mientras `dev` no se recargue, la app usa lo empaquetado (ADR-0021).
  7. **`RewardSummary` y `RewardHeroCard`, `PointsComparison` y `AchievementsCard` pasan a `core/`**, porque los usan learning y games (regla 4). La suma de una trivia queda en learning como la extensión `QuizRewards`.
- **Consecuencias:**
  - Las 11 actividades de la Zona de juegos se pueden jugar hasta el final. Un test lo verifica con el contenido empaquetado real (`game_content_playable_test.dart`), y el exportador rechaza una adaptación que no se puede terminar (un laberinto sin salida, una ronda sin respuesta correcta).
  - Para que `POST /events` acepte el Limpiador hay que recargar `dev` con el seed nuevo: sin `games/GDR` en Firestore, el backend responde `unknown_activity`.
  - Con 11 actividades diarias, los topes de D6 son más urgentes ("Topes anti-farming", TODOS.md).
  - Las celdas de la sopa de letras miden unos 25 a 360 de ancho, menos que el mínimo de 44 del estándar. El tablero se usa como un solo control (arrastrar, o tocar la primera y la última letra) y tiene el botón "Dame una pista", pero para un lector de pantalla sigue siendo un juego visual.
