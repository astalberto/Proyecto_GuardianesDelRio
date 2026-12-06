# ADR-0022: Motor de puntos en el backend

- **Estado:** Propuesta (2026-11-19).
  - Implementa `POST /events` (API_CONTRACTS §3.4, contrato compartido) con decisiones nuevas, así que necesita la aprobación de los tres.
  - Las decisiones salieron de la revisión de ingeniería del plan: D5, D6, D7, D11, D12 y D13.
- **Contexto:**
  - Hasta ahora `SimulatedProgressRepository` calculaba en el teléfono los puntos, el nivel, la racha, las insignias y las misiones diarias y semanales, a partir de un libro con **todos** los eventos y de las reglas provisionales de D6 (`gamification.json`).
  - En el servidor, recorrer todo el historial en cada evento agotaría el plan Spark: 50.000 lecturas al día para todo el proyecto.
- **Decisión:**
  1. **El motor es un pliegue, no una repetición.**
     - `progress/{uid}` guarda el estado: puntos totales, eventos por tipo, `refId` distintos por tipo, racha (último día y largo) y contador por ventana de cada misión. También guarda el resumen con la forma de `PlayerProgress`.
     - `apply(estado, evento, ahora)` y `snapshot(estado, ahora)` reproducen la semántica del motor de Dart.
     - Cada evento cuesta unas 2 lecturas, sin importar cuánta historia tenga el usuario.
  2. **Una transacción por evento.** Lee primero `progress/{uid}`, que ordena los eventos de un mismo usuario, y luego `progress_events/{id}`: si existe, responde `duplicate`. Después aplica el evento, crea el documento del evento y los de las misiones derivadas (create-only, con ID determinista) y escribe `progress/{uid}`. Las reglas se leen antes, de `config/gamification`, con caché.
  3. **Validación.**
     - El `uid` del token es el del ID.
     - El ID es exactamente `{uid}_{refId}_{type}[_{yyyymmdd}]`.
     - El tipo lo puede emitir el cliente.
     - La fecha del ID está entre 7 días antes y 1 día después del día de Ecuador (UTC−5) del servidor. Así entran los eventos que esperaron sin conexión.
     - En `game_completed`, la actividad existe en `games`.
     - Los días se cuentan en hora de Ecuador y los puntos cuentan en el día en que se procesan, como en el motor de Dart.
  4. **Hueco conocido:** mientras las lecciones no estén en Firestore (ADR-0019), el backend no valida el `refId` de `lesson_completed`, `quiz_completed` ni `question_answered`, ni recalcula el puntaje de la trivia. El riesgo es acotado: los puntos por tipo son fijos y cada ID diario puntúa una sola vez. *(Se cerró en parte el 2026-12-05: ver la actualización.)*
  5. **`POST /progress/refresh`** recalcula el resumen con la hora actual, para que las misiones diarias y semanales cambien de ventana aunque no lleguen eventos. La app lo llama al iniciar.
  6. **Errores.** El cuerpo es siempre `{error: {code, message, requestId}}`. Sin `config/gamification`, la respuesta es 503 `rules_unavailable`.
  7. **App.**
     - `ApiProgressEventRepository` (`core/data/`) envía por `ApiClient` y escucha `progress/{uid}`.
     - Sin conexión, el evento queda en una `EventQueue` por usuario y el resultado es `EventStatus.pending`.
     - Errores de red y 5xx se reintentan; ante un 401 se renueva el token una vez; un 403 o un 422 se descartan y se registran.
     - Mientras no exista `progress/{uid}`, muestra el resumen vacío del motor local, que es igual al del servidor.
  8. **Paridad.**
     - `firebase/seeds/app/progress_cases.json` describe secuencias de eventos con sus IDs y resultados esperados.
     - Lo corren una prueba en Dart (`SimulatedProgressRepository`) y otra en Python (el motor). Si un motor cambia solo, el build falla.
     - El motor de Dart queda únicamente como sustituto del modo local (ADR-0020).
- **Consecuencias:**
  - Cada regla de D6 se edita en dos motores, pero los casos compartidos detectan el que se olvide.
  - Al recargar las reglas en `config/gamification`, conviene renovar la caché del backend (TTL corto).
  - Falta limitar la frecuencia de llamadas (SECURITY §5): queda como TODO.
- **Actualización (2026-12-05, validación de las lecciones):**
  - El hueco del punto 4 se cierra en parte, en la rama `feature/gamification-validar-refid-lecciones`: `POST /events` valida el `refId` de `lesson_completed`, `quiz_completed` y `question_answered` contra `lessons/` y sus `questions` (ADR-0019), y las respuestas de la trivia. Las reglas y los códigos están en API_CONTRACTS §3.4.
  - En `progress_events` se guarda solo lo validado: un `score` del cliente se descarta.
  - La trivia sigue sin puntuarse en el servidor, porque las reglas dan puntos fijos por tipo. Calcular el puntaje queda para cuando D6 (`pointsRule`) lo use.
  - Costo: además de las 2 lecturas por evento del punto 1, el catálogo de lecciones se lee fuera de la transacción y se guarda 1 hora. Cada recarga cuesta una lectura por lección y otra por pregunta: hoy 56 (14 lecciones y 42 preguntas). Con el proceso siempre arriba son como mucho unas 24 recargas al día, cerca de 1.350 lecturas; cada arranque del proceso puede sumar una.
  - Lo que cambie el admin en una pregunta (por ejemplo, el número de opciones) tarda hasta 1 hora en llegar.
  - La validación corre antes de buscar el duplicado: si cambió una pregunta, reenviar un evento ya procesado puede dar 422 en vez de `duplicate`. La cola de la app trata los dos igual: lo descarta.
