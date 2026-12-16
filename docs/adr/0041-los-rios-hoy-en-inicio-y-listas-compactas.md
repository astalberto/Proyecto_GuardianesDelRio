# ADR-0041: Los ríos hoy en Inicio y listas compactas

- **Estado:** Propuesta (2026-12-15). Implementada en `main` con #40 y #41 (2026-12-15), sin aprobación todavía. Salió de la rama de ADR-0039 porque usa el caudal que ADR-0040 movió a `core/`.
  - **Quién la revisa:**
    - Cody: `water_quality` (la tarjeta de Inicio y el orden de Eco-Datos) y los textos de cuidado de los ríos y los sectores;
    - Alberto: `GdrNavList`, la cabecera y la enmienda E-11, porque son del sistema de diseño;
    - Josué: Lecciones, Retos y Misiones, que son sus módulos;
    - los tres: `core/` y el orden de Eco-Datos, que cambia ADR-0037.
  - **Qué cambia de otras decisiones:**
    - el orden de Eco-Datos de ADR-0037 ("primero las alertas");
    - la retícula de Retos de la enmienda E-04;
    - en Inicio, el lugar del aviso de crecida de ADR-0040: ahora hay también un resumen de los ríos.
  - **Qué no decide:** que cada lección y cada reto digan si ya se terminaron (necesita cambiar el contrato del progreso) ni el saludo al invitado.
- **Contexto:**
  - **El pedido (2026-12-15):** mejorar la UI pensando en el público de la app: jóvenes de 13 a 17 años, que buscan un desafío, autonomía y sentirse útiles, y público general, que busca datos con contexto (plan §2, ADR-0026).
  - **La revisión, a 360 de ancho y con el texto al 100 % y al 130 %, encontró:**
    - **Inicio no decía cómo están los ríos.** Para verlo había que entrar a Eco-Datos y bajar hasta el carrusel. Solo avisaba si había una alerta.
    - **Eco-Datos empezaba por las alertas aunque no hubiera ninguna.** Con los ríos tranquilos, lo primero era "Alertas: no hay alertas vigentes", seguido de un párrafo largo sobre de dónde salen las alertas (INAMHI, GEOGLOWS y la licencia CC BY 4.0). El carrusel de los ríos empezaba recién a la altura de la segunda pantalla.
    - **Las listas eran muy largas.** Cada lección, cada reto y cada misión ocupaba una tarjeta grande con su botón: Lecciones medía unos 2470 px, Retos unos 2550 y Misiones unos 3560. Las 12 misiones especiales se veían igual que la del día y la semanal.
    - **No se veía el avance.** Lecciones no decía cuántas llevaba la persona ni cuántas le faltaban. Tampoco se distinguían las misiones cumplidas de las pendientes.
    - **La cabecera decía "5 XP"**, aunque la moneda se llama "Gotas XP" en el resto de la app.
    - **Quedaban textos de la etapa infantil:** "con una persona adulta" en la guía visual y "pide a una persona adulta" en tres consejos de cuidado de los sectores. La enmienda E-02 los quitó en 2026-11-23.
  - **Qué datos hay:** el progreso (`PlayerProgress`) trae conteos: lecciones distintas terminadas y retos jugados, contando las repeticiones. No dice cuáles se terminaron, así que no se puede marcar cada lección ni contar el avance por zona.
- **Decisión:**
  1. **"Los ríos hoy" en Inicio.** Después de la tarjeta del jugador va una lista con los tres ríos:
     - **cada fila** tiene el nombre, el caudal de ahora y su peligro ("0.9 m³/s · Sin crecida prevista"). El peligro es el del tramo que más preocupa (ADR-0040, decisión 2);
     - **si un río tiene una crecida pronosticada,** su ícono pasa a advertencia, con el fondo del estado, y el peligro va en su color y en palabras;
     - **al tocarla,** abre Eco-Datos con ese río elegido;
     - **la etiqueta** "Estimado" va junto al título, y una línea debajo explica que lo calcula un modelo y no es una medición (ADR-0016).

     **De dónde salen los datos:** la arma `RiversTodayCard`, de `water_quality`, con un use case propio (`WatchRiversTodayUseCase`) que junta los ríos y el caudal. El router la pasa a `HomeScreen`, como ya hacía con el resumen de reportes, y así `home` no importa otra feature (regla 4). No usa el ViewModel de Eco-Datos, porque ese registra una visita a Eco-Datos al construirse.

     **Sin conexión,** dice "No pudimos calcular el caudal ahora" y ofrece "Intentar otra vez". El resto de Inicio no se afecta.
  2. **Eco-Datos empieza por los ríos, salvo que haya algo que avisar.**
     - **Sin alertas,** el orden es: los ríos hoy (el carrusel y el detalle del río elegido), las alertas y su recordatorio de seguridad, y el registro del río (los sensores y el periódico).
     - **Con una alerta vigente, o si las alertas no cargan,** las alertas van primero, como en ADR-0037. Una alerta es lo más urgente que puede ver alguien.
     - **De dónde salen las alertas** se pliega en "¿De dónde salen las alertas?" (`MoreInfo`). Sigue ahí, a un toque.
  3. **Listas compactas.** Las lecciones, los retos y las misiones especiales van en una lista de filas (`GdrNavList`, E-04), en lugar de una tarjeta grande por cada uno. Cada fila suma una línea con lo que hay que saber antes de entrar:
     - **lección:** su dificultad, en color y en palabras, y su zona;
     - **reto:** su tipo (si el nombre no lo dice ya), su dificultad y las Gotas XP que da;
     - **misión especial:** qué pide, cuánto falta y las Gotas XP que da.

     **Lo que sigue igual:** el reto destacado de Retos, y la misión del día y la semanal de Misiones, conservan su tarjeta grande. La retícula de dos columnas de Retos se va: en un teléfono ancho también van en lista.
  4. **El avance a la vista.**
     - **Lecciones** abre con "Tu avance": "3 de 14", una barra y cuántas faltan ("Te faltan 11 lecciones."). Usa el conteo de lecciones distintas que ya trae el progreso. Si no hay progreso (un invitado en el modo servidor), no se muestra.
     - **Misiones:** el título de la del día y la semanal dice cuántas quedan ("1 por cumplir"), y el de las especiales cuántas se cumplieron ("2 de 12 cumplidas"). Las especiales pendientes van primero. Una cumplida lleva el check en lima, dice "¡Misión cumplida!" y ya no lleva a ningún lado.
  5. **"Gotas XP" en la cabecera.** El chip de puntos dice "5 Gotas XP" cuando cabe. Si no cabe junto al nombre de la app (con el texto grande o un número largo), dice "5 XP". El lector de pantalla siempre dice "5 Gotas XP, ir a tu perfil".
  6. **Sin "persona adulta" (E-02).**
     - La guía visual dice "Desde un lugar seguro, sin acercarte al agua."
     - Los consejos de cuidado dicen "míralo de lejos, desde un lugar seguro" o "aléjate de la orilla y busca un lugar alto".

     Los consejos vienen del seed (`sector_overlay.json`) y se volvieron a exportar a la app.
- **Alternativas consideradas:**
  - **Marcar "Hecha" en cada lección y cada reto, y contar el avance por zona ("2 de 4"):** es lo que más pediría un joven, pero el progreso solo trae conteos. Hace falta que el backend y el modo local devuelvan qué se terminó, y eso cambia el contrato del progreso, que deben aprobar los tres. Queda en TODOS.
  - **Usar el ViewModel de Eco-Datos en Inicio:** registraría una visita a Eco-Datos cada vez que alguien abre Inicio, y cargaría el periódico sin necesidad.
  - **Dejar las alertas siempre primero en Eco-Datos:** con los ríos tranquilos, que es casi siempre, la pantalla empezaba diciendo que no pasa nada. Lo que la persona viene a ver es cómo está su río.
  - **Mostrar solo el río más preocupante en Inicio:** es más corto, pero quien vive junto al Jipiro quiere ver el suyo. Tres filas caben en la primera pantalla.
  - **Cambiar el saludo al invitado ("¡Hola!" en vez de "¡Hola, Anónimo!") y mostrarle qué gana con una cuenta:** Josué prefirió dejarlo para otra ronda.
- **Consecuencias:**
  - **Más corto:** a 360 de ancho, Lecciones pasa de unos 2470 px a unos 1750, Retos de unos 2550 a unos 1610, Misiones de unos 3560 a unos 1970 y Eco-Datos de unos 4630 a unos 4030.
  - **Inicio pide el caudal** cada vez que se abre. En el modo local lo trae de GEOGLOWS con la caché de 30 minutos de ADR-0040; en el modo servidor, de `riverFlows/`. Sin conexión, la tarjeta muestra el error y lo demás sigue igual.
  - **El orden de Eco-Datos ya no es fijo:** cambia con las alertas. Las pruebas cubren los dos órdenes y el paso de uno a otro al reintentar sin conexión.
  - **`GdrNavList` crece:** cada fila puede llevar una línea de detalle, colores propios en el ícono, una frase para el lector de pantalla y quedar sin destino. Lo describe la enmienda E-11, que reemplaza la retícula de Retos de E-04.
  - **El avance de Lecciones es global, no por zona,** hasta que el contrato diga qué lecciones se terminaron.
