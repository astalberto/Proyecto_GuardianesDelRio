# ADR-0036: Niveles del río y tope diario de lo repetible

- **Estado:** Propuesta (2026-12-05), rama `feature/gamification-niveles`. Los valores son provisionales de D6, como los de ADR-0027. El cambio de `progress/{uid}` (API_CONTRACTS §2.1) se aprueba en el PR, con la revisión de Alberto (gamificación, D6) y de Cody (el exportador).
- **Contexto:**
  - **Pocos niveles:** el sistema de niveles eran 6 escalones, de "Explorador de Arcilla" a "Explorador de Oro" (desde 3.000). Con 14 lecciones, 13 retos y 19 contenidos marcados, una primera pasada por todo da 2.564 Gotas XP, sin contar el ingreso diario ni las misiones del día y de la semana. Así se llegaba al último nivel en pocos días, y después el nivel ya no decía nada.
  - **Sin explicación:** el nivel no explicaba qué significaba ni cuánto faltaba para el siguiente, y subir de nivel pasaba sin que nadie lo notara.
  - **Repetir sumaba sin límite:** las trivias, los retos y las preguntas suman otra vez cada día (D5). Repetir los mismos 13 retos y 14 trivias podía dar unas 800 Gotas XP al día, más que el contenido nuevo.
- **Decisión:**
  1. **Diez niveles con nombres del agua.** Los umbrales están pensados para esta economía.

     | Nivel | Nombre | Desde |
     |---|---|---|
     | 1 | Gota | 0 |
     | 2 | Vertiente | 100 |
     | 3 | Quebrada | 250 |
     | 4 | Arroyo | 500 |
     | 5 | Río | 850 |
     | 6 | Vigía del río | 1.300 |
     | 7 | Protector del río | 1.900 |
     | 8 | Guardián del río | 2.700 |
     | 9 | Guardián de la cuenca | 3.700 |
     | 10 | Leyenda del río | 5.000 |

     - **Qué cuesta cada tramo:** la primera pasada por el contenido lleva al nivel 7. Los niveles 8 a 10 piden constancia: el ingreso, la misión del día y repetir con tope dan como mucho 155 Gotas XP diarias, más 75 de la misión semanal. Llegar a Leyenda toma unas semanas.
     - **Cada nivel dice qué significa**, en una frase (`description`).
  2. **Reconocimiento, sin bloqueos:**
     - **Nada se bloquea:** todo el contenido está abierto desde el nivel 1.
     - **Pantalla de niveles:** muestra el nivel actual, lo que falta para el siguiente, la escalera completa y cómo se ganan Gotas XP. Está en `/perfil/niveles`, y se llega desde la tarjeta de Inicio y Perfil y desde "Ver niveles" en Perfil.
     - **Celebración:** subir de nivel abre la hoja "¡Subiste de nivel!", desde cualquier pestaña y venga de donde venga la subida.
     - **Insignias de hito:** dos insignias se ganan por nivel, no por puntos: «Ya eres río» (nivel 5) y «Leyenda del río» (nivel 10). La regla es `{ "level": N }`.
  3. **Tope diario a lo repetible:**
     - **Lo nuevo siempre suma lo completo.** Lo nuevo es la primera vez que se hace un contenido.
     - **Repetir tiene tope:** repetir un contenido que ya se hizo otro día suma hasta 100 Gotas XP por día, entre todos los tipos de `repeatCap.eventTypes` (`question_answered`, `quiz_completed` y `game_completed`).
     - **Lo que no cuenta para el tope:** las recompensas de misión, `daily_login`, `lesson_completed` y `content_viewed`. Las dos últimas suman una sola vez en la vida.
     - **Lo que dice la app:** el día se cuenta con la hora de Ecuador, como las misiones, y la app explica el tope ("Lo nuevo siempre suma").
  4. **El backend calcula y publica todo (regla 5):**
     - **Lo que publica:** `progress/{uid}` agrega `level.description`, `levels` (la escalera) y `repeats` (`earnedToday`, `dailyCap` y `eventTypes`).
     - **Lo que guarda:** lo usado del tope en `state.repeat`.
     - **El modo local** (`SimulatedProgressRepository`) calcula igual, y `progress_cases.json` lo prueba con un caso de tope que corren los dos motores.
- **Implementación (2026-12-05, rama `feature/gamification-niveles`):**
  - **Configuración:** en `firebase/seeds/app/gamification.json` (→ `config/gamification` y `assets/content/`):
    - `levels` con su `description`;
    - `repeatCap`;
    - las dos insignias de hito.
  - **Validación:** `export_app_content.py` valida:
    - la escalera: números del 1 al N, el primero desde 0, umbrales crecientes, y nombre y descripción;
    - que una insignia de nivel apunte a un nivel que existe;
    - el tope: entero positivo y solo tipos repetibles del cliente.
  - **Backend:** en `points_engine.py`:
    - `_event_points`: una repetición es un `refId` que ya está en `state.refs[type]`, y suma `min(puntos, tope − lo usado hoy)`;
    - `State.repeat_day` y `repeat_points`;
    - `snapshot` con `levels` y `repeats`;
    - la regla `level` de las insignias.
    - Reenviar un evento con tope no gasta el tope dos veces, porque la idempotencia sigue en el ID.
  - **App:**
    - **Dominio:**
      - `PlayerProgress` con `levels`, `repeats`, `nextLevel`, `pointsToNextLevel`, `levelProgress` y `stateOf`;
      - `RepeatAllowance` y `LevelTier`;
      - `LevelUpTracker` en `core/domain/events/`. La primera lectura solo anota el nivel, y otra cuenta empieza de cero.
    - **Pantallas:**
      - `LevelUpListener` envuelve el `AppShell` y abre la hoja (`core/widgets/level_up_sheet.dart`);
      - `LevelsScreen` está en `features/gamification`;
      - la tarjeta héroe dice "Te faltan X Gotas XP para el Nivel N · Nombre".
    - **Resúmenes viejos:** un `progress/{uid}` anterior se lee sin escalera ni tope, y la pantalla usa la escalera de la configuración.
- **Alternativas consideradas:**
  - **Niveles que desbloquean contenido:** la app es informativa y de seguridad (ADR-0026), y nadie debería esperar para leer sobre una crecida. Se descartó.
  - **Tope a todo lo que suma por día:** castigaría el contenido nuevo, que es lo que se quiere premiar.
  - **Sin tope, solo con umbrales más altos:** quien repite el mismo reto todo el día seguiría pasando a quien aprende algo nuevo.
  - **Celebrar solo en la pantalla de resultado:** no cubriría las subidas por el ingreso del día, una ficha o un reporte aprobado.
- **Consecuencias:**
  - **El contrato cambia:** `progress/{uid}` suma `levels`, `repeats` y `level.description` (API_CONTRACTS y DATA_MODEL). Los campos son nuevos y opcionales para el cliente, así que no rompen lo que ya hay.
  - **Los niveles se recalculan:** quien ya tiene Gotas XP cambia de nivel con la tabla nueva. No pierde nada, porque los puntos no cambian.
  - **Hay que recargar `dev`** con el seed nuevo (`config/gamification`) para que el backend use los 10 niveles y el tope.
  - **El estándar no cambia.** La pantalla y la hoja usan sus componentes: la tarjeta héroe, los chips de recompensa y de éxito, `InfoBox` y los medallones lima. "Nivel 4 · Explorador de Cobre" (§10) queda solo como ejemplo de formato.
  - **Pendiente:** recorrerlo en un teléfono.
