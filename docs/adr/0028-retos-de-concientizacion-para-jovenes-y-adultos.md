# ADR-0028: Retos de concientización para jóvenes y adultos (D11)

- **Estado:** Propuesta de Josué (2026-11-25), sobre la dirección que el grupo fijó en ADR-0026 (decisión 9): "se rediseñan hacia la concientización ambiental para jóvenes y adultos. Josué presenta la propuesta en su propio ADR". Se aprueba en el PR del código. Cambia el estándar de diseño (enmienda E-03, la pestaña) y la forma de las actividades en DATA_MODEL, pero no el esquema de eventos. La decisión 5 (de dónde salen los datos) la amplía [ADR-0038](0038-retos-ambientales-y-fuentes-oficiales.md), que suma fuentes oficiales al periódico.
- **Contexto:**
  - Las 11 actividades de la Zona de juegos (ADR-0024) se escribieron para niños de 8 a 12 años. Cinco de ellas son adaptaciones de ilustraciones del periódico, con un tono infantil que no encaja con el público nuevo: el laberinto, une con líneas, el reto visual, el detective y encuentra los errores.
  - Con ADR-0026 la app es informativa y de reportes ciudadanos. Los juegos tienen que llevar a entender el río y a actuar, y sobre todo a reportar.
  - La enmienda E-02 quitó las reglas propias de niños. Entre ellas estaban los temporizadores apagados y los objetivos táctiles de 48 en los juegos.
  - El periódico trae datos reales que sirven para retos con números y casos. Todos los que usa este ADR se revisaron contra el texto del seed:
    - los 76,6 l/m² en 24 horas del 10 de marzo de 2025 y los más de 50 cm de lodo (B2);
    - el 56 % de crecimiento urbano de 1997 (A1);
    - el 70 % de suelo residencial de La Tebaida (A3);
    - el 7 % de espacios recreativos de El León (B1).
- **Decisión:**
  1. **La pestaña "Jugar" pasa a llamarse "Retos".** Queda en el mismo lugar de la barra, con la misma pantalla y las mismas rutas (`/jugar`). La Zona de juegos pasa a llamarse "Retos" (enmienda E-03 del estándar).
  2. **Quedan 6 actividades del periódico y de la app:**
     - **El crucigrama ecológico (C7) y las dos sopas de letras (A5 y C7).** Son los pasatiempos del propio periódico.
     - **Las dos trivias (A5 y C7).** Sus preguntas se reescriben para jóvenes y adultos y cada una cita su fuente, como en ADR-0019.
     - **El Limpiador de Ríos,** con un contrarreloj de 60 segundos y un récord. Tocar un ser vivo resta 3 segundos. Se mantiene un modo "Sin tiempo" para quien no quiere jugar contra el reloj.
  3. **Salen 5 actividades:**
     - **Retiradas:** el laberinto, une con líneas y el reto visual.
     - **Rehechas en las mecánicas nuevas:** el detective y encuentra los errores.
     - **Cómo se retiran:** se marcan con `retired: true` en `app/game_overlay.json`. El seed conserva el texto del periódico, pero el exportador ya no las saca a la app ni a Firestore, así que el backend deja de aceptar su `game_completed` (`activity_exists`).
     - **Código:** se borran sus mecánicas (`MazePlay`, `MatchPlay` y `ChoiceRoundsPlay`, con sus vistas).
  4. **Tres retos nuevos en la página propia `GDR`:**
     - **¿Esto se reporta? (`report_check`):** 8 situaciones de los sectores, y se elige entre "Repórtalo", "Aléjate y luego repórtalo" y "No hace falta".
       - **Las respuestas siguen las categorías de reporte:** Basura, Aguas sucias, Escombros, Mal olor, Inundación y Deslave.
       - **Ante una crecida o un deslave, primero la seguridad** (estándar §10).
       - **Al terminar, la app ofrece "Hacer un reporte".**
     - **Mitos y datos (`myth_or_fact`):** 8 afirmaciones. Cada una es mito o dato según lo que dice el periódico.
     - **¿Cuánto crees? (`estimate`):** 5 datos del periódico que se estiman con un deslizador.
       - **Al comprobar, la app dice qué tan cerca quedó la estimación:** justo, muy cerca, cerca o lejos, según la distancia sobre el rango de la pregunta.
       - **Después muestra el dato y de dónde sale.**
     - **Mecánicas:** las dos primeras comparten una mecánica de clasificar tarjetas (`ClassifyPlay`). Las categorías vienen del contenido, y con dos categorías la tarjeta también se desliza. La tercera es `EstimatePlay`.
  5. **Cada tarjeta y cada pregunta citan al periódico.** Usan las mismas formas de `source` que las lecciones (ADR-0019): una sección de sector `{sectorId, sectionId, paragraphs?}` o la portada `{page: "home"}`.
     - **Validación:** el exportador comprueba que la fuente exista.
     - **Etiqueta:** el exportador agrega `sourceLabel` (por ejemplo, "Puerta de la Ciudad (B2)"), y la app lo muestra junto a la explicación.
     - **Lo que no se cita:** un dato que el periódico solo trae en una infografía, sin párrafo, no se usa como número. Es el caso del 40 % de agua tratada de C6.
  6. **El exportador rechaza una actividad que la app ya no sabe jugar.** Si una actividad del periódico es de un tipo sin mecánica en la app y no está retirada, el contenido no se genera. Así nunca vuelve a aparecer un "Próximamente".
  7. **El backend y los eventos no cambian:**
     - **Eventos:** los retos siguen emitiendo `game_completed` por actividad, y las trivias `quiz_completed` (ADR-0017). Las Gotas XP las decide el backend con `config/gamification`, y D6 (ADR-0027) sigue igual.
     - **Récord del Limpiador:** se guarda en el teléfono, por cuenta, y nunca va al backend ni da Gotas XP.
     - **Completar el Limpiador:** cuenta como completado con la meta de 10 basuras, en el tiempo o sin tiempo.
- **Alternativas consideradas:**
  - **Mantener las 11 con textos nuevos:** es lo más barato, pero el laberinto y une con líneas no enseñan nada a un adulto.
  - **Recorte fuerte (solo el crucigrama y una trivia):** deja la pestaña casi vacía y pierde el Limpiador, el gancho para los jóvenes.
  - **"Decide el barrio"** (elegir acciones con un presupuesto antes de las lluvias): queda para después. Sus reglas de efecto serían inventadas, y el taller las tendría que validar antes de mostrarlas como consecuencias.
  - **Sacar la pestaña y subir Reportes a la barra:** encaja con el giro, pero toca el módulo de Cody y el estándar. Queda abierta para el grupo; "Retos" no la bloquea.
- **Consecuencias:**
  - **Contenido:** la Zona de juegos pasa de 11 actividades a 9, y los textos de las trivias y de los retos nuevos esperan revisión docente.
  - **`dev`:** hay que recargarlo para que existan los retos nuevos y desaparezcan los retirados. `SCHEMA_VERSION` pasa a 3: hasta recargarlo, la app usa el contenido empaquetado, y una app vieja no lee retos que no entiende.
  - **Trivias:** sus tarjetas dicen "Trivia" (también la de verdadero o falso), porque ahora mezclan preguntas de opción múltiple y de verdadero o falso.
  - **Topes de D6:** siguen pendientes. Con 9 actividades, cada una suma una vez al día.
  - **Estándar:** la enmienda E-03 cambia la barra, de "Jugar" a "Retos".
