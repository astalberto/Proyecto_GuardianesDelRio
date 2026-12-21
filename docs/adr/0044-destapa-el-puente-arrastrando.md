# ADR-0044: Destapa el puente se juega arrastrando

- **Estado:** Propuesta (2026-12-21), sin aprobación todavía. La revisan otro integrante (`games` es de Josué, que pidió el cambio) y Cody (el exportador). Reemplaza la forma de jugar "Destapa el puente" de ADR-0038 (decisión 1); lo demás de esa ADR sigue igual.
- **Contexto:** "Destapa el puente" y el Limpiador de Ríos eran el mismo juego: tocar la basura que baja antes de que pase, con o sin reloj, y dejar seguir a los peces.
- **Decisión:**
  1. **El puente ya está tapado.** Tres arcos, cada uno con su pila. Se arrastra lo de encima a su sitio: la basura al contenedor, y los peces y las hojas río abajo.
  2. **El agua cuenta la historia.** Detrás del puente está represada, y baja con cada cosa que sale. Un arco vacío pasa de "Tapado" a "Libre".
  3. **Sin reloj y sin perder.** Lo que va al sitio equivocado vuelve al arco, con su explicación. Se completa con los tres arcos libres.
  4. **También se juega tocando** el objeto y después el sitio, para quien no puede arrastrar o usa el lector de pantalla.
  5. **El contenido** solo trae `items`: al menos 6, con basura y con algo del río. `SCHEMA_VERSION` pasa a 5. No cambian el tipo `bridge_unclog`, el id `GDR-puente`, los eventos ni las Gotas XP.
- **Alternativas descartadas:**
  - **Separar en orgánico, reciclable y peligroso:** ya lo hace "Antes de que llegue al río".
  - **Arrastrar la basura mientras baja:** seguiría siendo un juego de reflejos, como el Limpiador, y es difícil con el dedo en una pantalla pequeña.
- **Consecuencias:**
  - El Limpiador queda como el único reto de reflejos.
  - Hasta recargar `dev` con el esquema 5, la app usa el contenido empaquetado (ADR-0021), y el backend ya acepta el reto porque su id no cambia.
  - Falta probar el gesto en un teléfono.
