# ADR-0042: Menos carga visual y de información

- **Estado:** Propuesta (2026-12-21), en la rama `feature/ui-menos-carga`, sin aprobación todavía.
  - **Quién la revisa:**
    - Cody: `water_quality` (Eco-Datos, el caudal y los sensores) y `rivers` (las fichas del río y del sector);
    - Alberto: `profile`, `PlayerHeroCard`, `BadgeTile` y las enmiendas E-12 a E-14, porque son del sistema de diseño;
    - los tres: `core/` (las alertas, el recuadro de seguridad, el orden de las insignias en `PlayerProgress` y la ranura nueva de Inicio en el router) y `home`, que no tiene dueño en la tabla de CONTRIBUTING.
    - `learning` (la tabla de lecciones y "Sigue aprendiendo") es de Josué, que hizo el cambio: lo revisa otro integrante.
  - **Qué cambia de otras decisiones:**
    - el "Qué hacer" de cada alerta vigente (ADR-0040): ahora lo dice una sola vez el bloque de alertas;
    - el aviso honesto de Eco-Datos (`SafetyDisclaimer`, del cierre del MVP): en Eco-Datos lo reemplaza el mismo recuadro. En "Avisos de crecida" sigue igual;
    - la tarjeta del tramo de E-09 y E-10: la fuente y los sectores cercanos pasan a "Ver los próximos 3 días". Ya no hay un título por río con la etiqueta "Estimado": el río lo dice el carrusel, y la nota de abajo dice que es un modelo;
    - el orden de Eco-Datos de E-11: el caudal, las alertas y el periódico pasan a pestañas, debajo del carrusel;
    - las filas de lecciones de E-11 (ADR-0041): en Lecciones pasan a una tabla. Los retos y las misiones siguen en filas;
    - Inicio de ADR-0037 y ADR-0041: sale el río destacado y los accesos rápidos;
    - el bloque "Sensores en los ríos" de ADR-0039: se pliega.
  - **Qué no decide:** el contenido de las lecciones ni el de los sectores, que siguen iguales. Tampoco el saludo al invitado (ADR-0041).
- **Contexto:**
  - **El pedido (2026-12-21):** reducir la carga visual y de información de la app, sin dejar de pensar en su público: jóvenes de 13 a 17 años y público general (plan §2, ADR-0026).
  - **La medición:** una prueba temporal (no se guardó) abrió cada pantalla a 360 × 760 dp, con el texto al 100 %, las fuentes y el contenido reales, y midió su alto y sus palabras a la vista. Una "pantalla" son los unos 610 dp visibles entre la cabecera y la barra.
  - **Lo que encontró:**
    - **Eco-Datos medía 5,8 pantallas (6,6 con una alerta).**
      - El consejo de seguridad aparecía cuatro veces: en cada alerta vigente, en "Si el río crece", en "Antes de acercarte al río" y en "Desde un lugar seguro".
      - "Llamar al 911" aparecía dos veces.
      - Cada tramo tenía un párrafo de tres a cinco líneas, más la fuente y los sectores.
      - Lo del periódico eran seis tarjetas casi iguales, cada una con su fuente, su barra y su explicación.
      - El título, "Sensores y calidad del agua", prometía mediciones que la app no tiene (D5).
    - **Inicio medía 2,6 pantallas.**
      - El saludo repetía las Gotas XP de la cabecera.
      - El río destacado repetía "Los ríos hoy" y el mapa.
      - Los accesos rápidos repetían Eco-Datos, que ya se abre desde "Los ríos hoy".
    - **Perfil:** las 8 insignias en tarjetas grandes, y dos maneras de abrir los niveles.
    - **La ficha del sector:** la pestaña Historia mostraba todas las secciones del periódico (8 en algunos sectores) y, debajo, todos los titulares.
    - **La ficha del río:** antes de la lista de sectores iban la galería, el resumen, las cifras, el trazado, los temas del periódico y el consejo de seguridad. Los sectores eran una tarjeta cada uno.
  - **El tercer pedido (2026-12-21), también después del emulador:** "Sigue aprendiendo" se leía como parte de "Mis reportes", y se pidió una interfaz más cómoda a la vista, con las lecciones en una tabla si se podía. Lecciones medía 2,8 pantallas: 14 filas con el mismo ícono de libro, en cuatro tarjetas con su título cada una.
  - **El segundo pedido (2026-12-21), al ver Eco-Datos en el emulador:** seguía mostrando demasiado, y eso puede hacer que la persona se pierda o se aburra; además, que fuera interactiva. Con el primer recorte, Eco-Datos aún medía 3,8 pantallas: el caudal de todos los tramos, las alertas y el periódico iban uno debajo del otro, aunque la persona hubiera elegido un río en el carrusel.
- **Decisión:**
  1. **El consejo de seguridad y el 911, una sola vez.** Un recuadro, "Qué hacer si el río crece" (`FloodSafetyBox`, en `core/`), cierra el bloque de alertas cuando va arriba y, si no, la pantalla (punto 2). Dice qué hacer, que la app no garantiza que el agua sea segura y que ante una emergencia hay que llamar al ECU 911, y debajo tiene el botón "Llamar al 911".
     - **La alerta vigente** ya no repite los pasos ni el botón. Lo que indica el INAMHI, que suele ser largo, y el enlace a su boletín se pliegan en "Ver detalle".
     - **Eco-Datos** ya no lleva el aviso honesto aparte ni "Desde un lugar seguro".
     - **El aviso de Inicio** ("Ver qué hacer →") sigue llevando a Eco-Datos. Con una alerta vigente, ahí las alertas van primero y el recuadro justo debajo.
  2. **Eco-Datos se llama "Cómo están los ríos" y muestra una cosa a la vez** (enmienda E-13).
     - **El orden:** la cabecera ("Desliza para elegir un río y mira cómo está."), el carrusel de los ríos y, debajo, tres pestañas del río elegido: **Caudal**, **Alertas** y **Periódico**. Al final va el recuadro de seguridad, sea cual sea la pestaña.
     - **Con una alerta vigente, o si las alertas no cargan,** las alertas van primero, antes del carrusel y con el recuadro debajo (ADR-0041), y la pestaña Alertas no se muestra.
     - **La pestaña elegida se mantiene** al cambiar de río, para comparar el mismo dato entre los tres.
     - **Caudal:** un tramo a la vez. Si el río tiene más de uno, unas pastillas con el lugar ("Sur", "Centro", "Norte") eligen cuál ver; empieza por el que más preocupa, como el carrusel.
       - **La tarjeta del tramo** muestra su peligro, el caudal de ahora y el máximo, y una o dos frases. La fuente ("modelo GEOGLOWS · estimado") y los sectores cercanos pasan a "Ver los próximos 3 días", con el gráfico.
       - **La nota de abajo** sigue a la vista: dice que es un modelo y no un sensor, que puede equivocarse, cuándo se consultó y la licencia CC BY 4.0. Qué son la vigilancia y la alerta se pliega.
       - **Los sensores** se pliegan en "¿Y los sensores?", justo debajo.
     - **Alertas:** las del río elegido y las que no nombran un río, como las del INAMHI, que valen para toda la ciudad. Sin título propio (la pestaña ya lo dice) y sin repetir el recuadro de seguridad.
     - **Periódico:** el estado del río y una sola tarjeta con una fila por dato: qué es, cuánto y su estado en texto. Cada fila se abre al tocarla y dice qué significa el dato y, si lo hay, el enlace a su sector. La regla del estado del río y la fuente van en la nota de abajo.
  3. **Inicio solo dice lo que no está en otro lado.** El orden queda así:
     - la alerta vigente, si hay;
     - el saludo (`PlayerHeroCard.compact`): el nombre, el nivel, la racha, la barra y cuánto falta para el siguiente nivel. No lleva el total de Gotas XP, que está en la cabecera y en Perfil. Toda la tarjeta lleva a los niveles, con un chevron;
     - "Los ríos hoy";
     - la misión del día;
     - "Mis reportes";
     - "Sigue aprendiendo", con su propio título (E-14): cuántas lecciones terminó la persona de todas, con su barra, y el botón "Ver las lecciones". Lo pone el router, como "Los ríos hoy", porque las lecciones son de `learning`.

     **Sale** el río destacado, con su use case (`GetHomeContentUseCase`), que solo lo armaba a él. El ViewModel de Inicio solo registra el ingreso del día.
  4. **Perfil muestra 3 insignias.** Son las que están más cerca de lograrse, en filas (`badgeNavItem`), con "Ver todas las insignias" al final.
     - **El orden** lo decide el dominio (`PlayerProgress.nextBadges`): primero las que van en progreso, de la más avanzada a la menos; después las bloqueadas, y al final las logradas. Las que vienen "Próximamente" no se muestran.
     - **"Ver niveles"** ya no está en la lista: se abre desde la tarjeta del jugador.
  5. **Fichas.**
     - **Sector:** se ven las 3 primeras secciones del periódico y "Ver las 8 secciones" muestra el resto. Los titulares se pliegan en "Ver los N titulares del periódico".
     - **Río:** después del resumen y las cifras va la lista de sectores, en una sola tarjeta con una fila por sector. Después van el trazado, plegado en "Ver el trazado del río" (así solo se dibuja si se abre), los temas del periódico y el consejo de seguridad. "Estado de este río" y "Crear un reporte" pasan de dos botones secundarios a una lista (E-04).
  6. **Lecciones en una tabla** (E-14). Una sola tarjeta con la cabecera "N.º · Lección · Dificultad", una banda por zona, de sur a norte, y una fila por lección. Cada fila lleva el número en el recorrido (1 a 14), el título, el sector debajo y la dificultad alineada a la derecha. Sale el ícono de libro de cada fila. La fuente de las lecciones pasa de un recuadro a una nota.
- **Alternativas consideradas:**
  - **Dejar el consejo en cada alerta y quitar el del final:** con dos o más alertas vigentes se repetiría igual, y "Ver qué hacer" de Inicio llevaría a la primera tarjeta, no al consejo.
  - **Quitar el aviso honesto ("no garantiza que el agua sea segura"):** el principio 4 del estándar pide que la seguridad sea de primer nivel, y el aviso es parte de ella. Se juntó con el consejo, a la vista.
  - **Plegar también la licencia de GEOGLOWS:** la licencia CC BY 4.0 pide reconocer la fuente de forma visible. Es una línea.
  - **Mostrar las 3 insignias en una fila de tres medallones:** a 360 de ancho, "Próximamente" no cabe en un tercio y la fila se apila con el texto al 130 %. En filas de lista caben siempre.
  - **Quitar el trazado de la ficha del río:** a un joven le sirve ver por dónde pasa el río, y el mapa grande está a dos toques. Plegado no pesa.
  - **Quitar lo del periódico de Eco-Datos, porque la ficha del río ya tiene los temas:** Eco-Datos da el estado del río ("Necesita cuidado") y los datos con su cifra; la ficha, cuántos sectores documenta cada tema. Se dejó compacto en los dos lados.
  - **Eco-Datos en tres pantallas separadas (caudal, alertas, periódico):** sería un toque más para cada cosa y se perdería el carrusel, que es lo que la gente usa para elegir el río. Las pestañas dejan todo en la misma pantalla.
  - **Pestañas con `TabBar` de Material:** el estándar ya tiene los filtros segmentados (§8, `GdrSegmentedFilters`) que usa la ficha del sector como pestañas; otro componente sumaría un estilo nuevo.
  - **Proponer en Inicio las próximas lecciones:** el progreso solo cuenta cuántas se terminaron, no cuáles (desviación 92), así que podría proponer una ya hecha. Inicio dice el avance y lleva a la tabla.
  - **Una columna para el sector en la tabla:** a 360 de ancho no caben tres columnas de texto; con el texto al 130 %, el título se partiría en más líneas. El sector va debajo del título.
  - **Poner el recuadro de seguridad solo en la pestaña Alertas:** el principio 4 pide que la seguridad sea de primer nivel. Va debajo de cualquier pestaña, una sola vez.
- **Consecuencias:**
  - **Más corto (de antes a después, en pantallas y palabras a la vista):**
    - Eco-Datos, con el primer recorte: de 5,8 a 3,8 pantallas y de 562 a 335 palabras; con una alerta, de 6,6 a 4,1 y de 677 a 358;
    - Eco-Datos con pestañas (E-13): la de Caudal, que se abre primero, mide 1,9 pantallas y 189 palabras; Alertas, 1,5 y 133; Periódico, 2,5 y 209. Con una alerta, 2,6 pantallas y 244 palabras;
    - Inicio: de 2,6 a 1,5 pantallas y de 140 a 99 palabras; con una alerta, de 2,7 a 1,7. Con "Sigue aprendiendo" como sección (E-14) sube a 1,7 pantallas y 110 palabras: el título, la barra y el botón ocupan más que una fila, pero ya no se confunden con "Mis reportes";
    - Lecciones (E-14): de 2,8 a 2,6 pantallas, con casi las mismas palabras (de 229 a 234, por los nombres de las columnas). Lo que gana es el orden: una tabla en lugar de cuatro tarjetas, sin 14 íconos iguales;
    - Perfil: de 2,3 a 1,6 pantallas;
    - ficha del sector: de 2,2 a 1,7 pantallas y de 183 a 119 palabras;
    - ficha del río: de 3,8 a 3,2 pantallas, con los sectores una pantalla más arriba.
  - **Lo que se pliega sigue a un toque** y en el mismo orden. El lector de pantalla anuncia cada "Ver…" como desplegable (`MoreInfo`), y cada fila del periódico como un botón que se abre, con su dato y su estado.
  - **Más interactiva:** elegir el río, la pestaña y el tramo, y abrir un dato, son toques que cambian lo que se ve en el sitio, sin ir a otra pantalla. Cambiar de pestaña no vuelve a pedir el caudal: lo pide la pantalla, no la pestaña.
  - **Lo que hay en las otras pestañas no se ve de un vistazo:** quien no las toque no ve el periódico. Por eso la pestaña que se abre primero es la del caudal, que es lo que cambia cada día, y una alerta vigente nunca queda dentro de una pestaña.
  - **Inicio carga menos:** ya no lee el catálogo de ríos y sectores para armar el río destacado.
  - **Inicio vuelve a leer las lecciones** (y los sectores, para sus nombres) para saber cuántas hay. Quedan en memoria: Lecciones abre sin volver a cargarlas.
  - **Las pruebas** cubren el recuadro único, las alertas con su detalle plegado, las pestañas de Eco-Datos, las pastillas de los tramos, las alertas filtradas por río, las filas del periódico que se abren, el orden de las insignias, "Ver las N secciones", los titulares plegados, el orden de la ficha del río, "Sigue aprendiendo" con su avance y la tabla de lecciones.
