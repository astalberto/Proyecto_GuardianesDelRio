# ADR-0040: Un río por tarjeta y alertas de crecida sin backend

- **Estado:** Propuesta (2026-12-15). Implementada en `main` con #39, el mismo PR que ADR-0039, sin aprobación todavía.
  - **Quién la revisa:** Cody (`water_quality`), Alberto (el texto del push en `flood_watch`) y los tres, porque mueve a `core/` el contrato del caudal y cambia de dónde salen las alertas.
  - **Qué cambia de otras decisiones:** cómo se muestra el caudal (decisiones 1 y 6 de ADR-0039), el texto del push de ADR-0031 y el aviso de Inicio de ADR-0037.
  - **Qué no decide:** D5.
- **Contexto:**
  - **El pedido (2026-12-15):** que Eco-Datos se parezca al carrusel de variables de HydroMet, que cada río muestre su caudal y que avise cuando el caudal suba de forma peligrosa, diciendo qué río es y qué tan peligroso. Todo, claro y sencillo.
  - **Qué datos hay:** solo el caudal estimado (ADR-0039). El nivel y la temperatura que muestra HydroMet son de sus sensores, y la app no tiene acceso a ellos (D5).
  - **El caudal de ADR-0039:**
    - se elegía el río con unos filtros;
    - cada tramo mostraba un chip de estado y el gráfico siempre abierto;
    - "Vigilancia" y "Alerta" no decían cuánto peligro hay.
  - **Las alertas:** solo las crea el backend, en `alerts/`. En el modo local, la app las leía de Firestore si había Firebase, o no leía ninguna. En `dev` esa colección está vacía, porque el cron no escribe sin el secret. Así, el modo que hoy funciona no avisaba nunca.
  - **El push** decía "Alerta de crecida en el río Malacatos (centro)" y "Se pronostica una crecida fuerte", pero no el caudal ni cuándo.
- **Decisión:**
  1. **Un río por tarjeta.** Arriba del detalle, un carrusel con el Malacatos, el Zamora y el Jipiro. Reemplaza los filtros "Elige un río".
     - **Cada tarjeta** lleva la foto del río, la oscurece y encima pone el ícono de olas, el nombre, el caudal de ahora y qué tan peligroso está ("Peligro alto", "Peligro moderado" o "Sin crecida prevista").
     - **Para elegir un río**, se desliza el carrusel o se toca la tarjeta que asoma al lado.
     - **Debajo del carrusel** van el crédito de la foto y la posición ("1 de 3").
  2. **La tarjeta muestra el tramo que más preocupa:**
     - primero, el de mayor nivel;
     - a igual nivel, el que más se acerca a su umbral de vigilancia.

     Así un río nunca parece más tranquilo de lo que está. El detalle de abajo empieza por ese mismo tramo, para que el número de la tarjeta sea el primero que se lee.
  3. **El peligro, en palabras.** Los niveles conservan su nombre (ADR-0031), pero en todas partes se dice cuánto peligro hay:
     - vigilancia es "peligro moderado": el caudal de una crecida que ocurre cada 2 años en promedio;
     - alerta es "peligro alto": el de una de cada 5.

     Cada tramo lleva una escala de tres pasos con su texto ("Peligro alto · alerta"); el color nunca va solo (§12). El aviso de Inicio dice "Alerta de crecida: peligro alto", y cada alerta empieza por su peligro.
  4. **El detalle de cada tramo es más corto.** Lleva:
     - la escala;
     - el caudal de ahora y el máximo;
     - qué significa;
     - los sectores cercanos.

     El gráfico y el detalle por día pasan a "Ver los próximos 3 días".
  5. **Alertas sin backend.** En el modo local, `ForecastFloodAlertRepository` saca las alertas del mismo pronóstico que muestra Eco-Datos, con la regla del backend:
     - compara el máximo de las próximas 72 horas con los umbrales de cada tramo;
     - la alerta sigue vigente hasta 12 horas después del pico;
     - lleva el mismo ID que pondría el backend.

     **Dónde se ve:** en el aviso de Inicio y del mapa, y en el bloque de Eco-Datos, con el río y su peligro. Solo con la app abierta, sin notificación. Si no hay pronóstico, el bloque lo dice y deja reintentar, en lugar de decir "Sin alertas".

     **En el modo servidor** no cambia nada: las alertas se leen de `alerts/`. Ahora la app las lee de Firestore solo en el modo servidor; antes, siempre que había Firebase.
  6. **El pronóstico del caudal pasa a `core/` (regla 4).** Lo necesitan las alertas, que viven en `core/` (ADR-0037).
     - **Se mueven a `core/`:** el contrato `RiverFlowRepository`, las entidades `ReachForecast` y `ReachFlow`, y los DataSources y repositorios de GEOGLOWS y Firestore (`core/data/flows/`).
     - **Se quedan en `water_quality`:** su caso de uso, el resumen de cada río (`RiverFlowOverview`) y la pantalla.
  7. **Un solo pedido a GEOGLOWS cada 30 minutos.** Eco-Datos y las alertas leen el mismo pronóstico. El repositorio del modo local guarda la última respuesta durante 30 minutos; un error no se guarda. Así, el teléfono hace a lo sumo 5 peticiones cada media hora, y no 10 en cada visita.
  8. **El push dice qué río es, qué tan peligroso es y cuándo.** El título lleva el río y el nivel; el texto empieza por el peligro, con el pico, su hora en Ecuador y el umbral. Por ejemplo:
     - título: "Río Malacatos (centro): alerta de crecida";
     - texto: "Peligro alto. El pronóstico llega a 44.6 m³/s el 16/12 a las 05:00, más que el nivel de alerta (30.6 m³/s). Aléjate de la orilla y no cruces el río ni las quebradas. Es un pronóstico, no una alerta oficial: ante una emergencia llama al 911. Toca para ver qué hacer."

     El aviso por zona agrega "en tu zona (Centro)" al título.
- **Alternativas consideradas:**
  - **Tres tarjetas de variables, como en HydroMet (nivel, caudal y temperatura):** solo el caudal tiene datos; las otras dos dirían "Pronto". La descartó Josué.
  - **Una notificación del teléfono:**
    - **al abrir la app** (`flutter_local_notifications`): suma una dependencia y avisa de lo mismo que ya se ve en Inicio.
    - **con la app cerrada** (`workmanager` cada pocas horas): es lo más parecido a una alerta de verdad, pero suma dependencias, Android puede retrasarla y el push ya existe en el modo servidor.

    Josué eligió el aviso dentro de la app. Se reconsidera si el modo servidor no está desplegado antes de la temporada de lluvias (marzo).
  - **Dejar el caudal en `water_quality` y que `core/` lo importe:** rompe la regla 4.
  - **Un degradado sobre la foto:** §3.4 no permite degradados. Una capa sólida `navyDeep` al 72 % da 5.8:1 al texto blanco y 4.5:1 al lima, aun sobre un cielo blanco.
  - **Una altura fija para el carrusel:** con el texto al 200 % o con otra fuente, el contenido se cortaba. El carrusel mide su tarjeta más alta.
- **Consecuencias:**
  - **El modo local avisa** de una crecida pronosticada. Solo con la app abierta: no hay notificación ni historial (solo lo que muestra el pronóstico de ahora) ni advertencias del INAMHI, que necesitan el backend.
  - **En el modo local con Firebase,** las alertas ya no salen de `alerts/`. Las alertas de `dev` se ven en el modo servidor.
  - **La regla de las alertas queda en dos lugares:**
    - en el backend (`flood_watch`);
    - en la app (`ReachFlow.ahead` y `ForecastFloodAlertRepository`).

    La regla 8 pide no duplicar lógica entre la app y el backend. Se acepta porque el modo local no tiene backend, y ADR-0039 ya usaba en la app el mismo horizonte, la misma mediana y los mismos umbrales. Los umbrales salen de los datos (`flow_reaches.json`, generado del mismo seed), no del código. Lo fijan pruebas en los dos lados: `test_flood_watch.py` y `flood_alerts_test.dart`. Si ADR-0031 cambia el horizonte o la vigencia, se cambian los dos.
  - **Patrones visuales nuevos:** el carrusel y la escala de peligro van en la enmienda E-10 del estándar.
  - **El texto del push es de Alberto** (`flood_watch`). La app usa las mismas palabras: "peligro moderado" y "peligro alto".
