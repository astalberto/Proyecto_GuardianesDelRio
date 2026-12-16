# ADR-0039: Caudal estimado de los ríos en Eco-Datos

- **Estado:** Propuesta (2026-12-12). Implementada en `main` con #39 (2026-12-15), sin aprobación todavía. Falta la revisión de Cody (`water_quality` y el exportador), de Alberto (`flood_watch`) y de los tres (contratos, reglas y `core/`). Agrega la colección `riverFlows/` con su regla y cambia el bloque "Sensores" de ADR-0037. No decide D5: la calidad del agua sigue sin proveedor. Cómo se muestra el caudal (decisiones 1 y 6: un río por tarjeta, la escala de peligro y el gráfico plegado) lo cambia [ADR-0040](0040-un-rio-por-tarjeta-y-alertas-de-crecida-sin-backend.md), que además lleva el contrato del caudal a `core/`.
- **Contexto:**
  - **Qué había:** el bloque "Sensores" de Eco-Datos era una tarjeta fija con un "Pronto". Detrás no había datos, ni contrato, ni proveedor.
  - **Qué se sabe de los ríos:** la vigilancia de crecidas (ADR-0031) pide a GEOGLOWS cada 3 horas el caudal de 5 tramos, decide si hay alerta y descarta el resto. Una persona solo se enteraba de algo si había crecida; el resto del año la pantalla no decía nada del agua.
  - **Sensores que existen (revisado el 2026-12-12):** la red [HydroMet](https://redhidro.unl.edu.ec/) de la Universidad Nacional de Loja mide con sensores el nivel del agua y el caudal en puntos de la ciudad, y desde junio de 2026 es de acceso libre. No se encontró una API pública, la misma razón por la que ADR-0031 la descartó.
  - **Lo que no se puede hacer:** inventar mediciones (ADR-0016) ni presentar como oficial un dato que no lo es (SECURITY §8).
- **Decisión:**
  1. **Eco-Datos muestra el caudal estimado del río elegido, tramo por tramo:** el de ahora, el máximo de los próximos 3 días con su hora, un gráfico, qué significa en palabras, los sectores cercanos y el detalle día por día. Reemplaza al "Pronto".
  2. **Siempre dice que es una estimación:** la etiqueta "Estimado" junto al título, la fuente en cada tarjeta ("Fuente: modelo GEOGLOWS · estimado") y una nota que explica que no es un sensor ni un dato oficial. Nunca dice "en vivo".
  3. **La misma pasada que decide las alertas guarda el caudal.**
     - `FloodWatchService` escribe `riverFlows/{tramo}` con los puntos que acaba de revisar, sin pedir nada más a GEOGLOWS. Son 40 escrituras al día (5 tramos, 8 pasadas).
     - Se guarda **después** de la alerta. Si falla, la alerta no se entera, la app sigue con el caudal anterior y su fecha, y el job queda en rojo.
     - La app y las alertas usan los mismos tramos, el mismo horizonte (72 h), la misma mediana y los mismos umbrales. Así nunca se contradicen.
  4. **La app lee según el modo (ADR-0020):**
     - **Servidor:** escucha `riverFlows/` en Firestore. Puede leerla cualquiera con sesión, invitado incluido, porque es información de seguridad sin datos personales; nadie la escribe desde la app. Sin conexión se ve el último caudal, con su fecha.
     - **Local:** sin backend no hay quien lo guarde, así que la app se lo pide a GEOGLOWS, con los tramos de `assets/content/flow_reaches.json`, que genera el exportador. Es una excepción a "la API externa solo la conoce el backend" (ARCHITECTURE §2.1), limitada a este modo. La respuesta se valida igual que en el backend, y la petición no lleva clave ni ningún dato de la persona.
  5. **Un dato viejo no parece actual.** Con más de 12 horas sin consultarse (4 pasadas perdidas), un aviso dice de cuándo es. Un pronóstico que ya se acabó no se muestra. Si un tramo se quedó atrás, manda su fecha.
  6. **El gráfico no alarma sin motivo.** La escala llega siempre al nivel que importa, así que una subida de 0.3 m³/s se ve como lo que es. El texto solo anuncia que sube o baja si el cambio llega al 5 % del nivel de vigilancia. Sin crecida prevista, el chip no va en verde: que el modelo no la vea no quiere decir que el río sea seguro. Los detalles visuales están en la enmienda E-09 del estándar.
  7. **"Sensores en los ríos" dice la verdad:** quién mide los ríos, que la app todavía no recibe esas lecturas y un enlace a la página de HydroMet. No copia ningún dato de esa página.
- **Alternativas consideradas:**
  - **Dejar el "Pronto" hasta decidir D5:** la app seguía sin decir nada del agua, teniendo ya un dato útil.
  - **Leer HydroMet desde su página web:** no hay API ni permiso, y se rompería con cualquier cambio de la página. Lo correcto es pedir acceso a la UNL (TODOS).
  - **Una ruta nueva de la API (`GET /water-quality/{riverId}`):** necesita Render, que no está desplegado, y las lecturas del proyecto van directo a Firestore (regla 8).
  - **Que la app pregunte siempre a GEOGLOWS, también en el modo servidor:** cada teléfono haría 5 peticiones por visita, no habría datos sin conexión y el valor podría no ser el que creó la alerta.
  - **Mostrar también la incertidumbre:** las alertas usan la mediana, y una banda hace más difícil leer el gráfico a 360 de ancho. Queda para cuando se revisen los umbrales.
  - **Decir si el caudal es "normal para el mes":** en los 3 tramos que se compararon (154 días, de julio a diciembre de 2026), el pronóstico que guarda GEOGLOWS sale entre 1.4 y 1.6 veces más alto que su propia simulación histórica. En julio y agosto habría dicho "más de lo normal" en al menos 2 de cada 3 días.
  - **Guardar el historial:** nada lo usa todavía.
- **Consecuencias:**
  - **Para verlo en el modo servidor**, en `dev` faltan tres pasos: recargar el seed, que trae los tramos (`config/flood_watch`); desplegar la regla nueva; y crear el secret `FIREBASE_SERVICE_ACCOUNT_DEV` en GitHub. Sin el secret, el cron solo simula la pasada; sin los tramos, termina en verde sin hacer nada. Hasta entonces, la pantalla dice "Sin caudal por ahora". El modo local ya muestra datos reales.
  - **Umbrales:** esa diferencia también puede afectar a ADR-0031, porque sus umbrales salen de la simulación histórica: las alertas podrían avisar de más. Es una señal, no una medida: la comparación usó el promedio del pronóstico, y las alertas usan la mediana. Se revisan con la temporada de marzo a mayo (TODOS).
  - **GEOGLOWS es un modelo global:** en ríos pequeños puede equivocarse. Nadie lo ha comparado todavía con una medición en Loja.
  - **D5 sigue abierta** para el pH, la turbidez y los sensores. Si la UNL da acceso, un DataSource nuevo alimenta la misma pantalla.
