# ADR-0038: Retos ambientales y fuentes oficiales

- **Estado:** Propuesta de Josué (2026-12-05). Implementada en `main` con #37. Enmienda ADR-0028 (decisión 5: de dónde salen los datos de un reto). Falta la revisión de Cody (el exportador es suyo) y la aprobación de los tres (`core/theme/app_icons.dart` y esta ADR). No cambia el esquema de eventos ni el estándar de diseño.
  - *(Cambio del 2026-12-21: Destapa el puente ya no se juega tocando lo que baja, sino arrastrando: ADR-0044.)*
- **Contexto:**
  - **Faltaban tres temas:** los Retos tenían un solo juego de acción (el Limpiador) y ninguno sobre tres temas que el periódico trata y que el equipo quiere reforzar:
    - la basura que tapa los puentes y hace que el río se desborde (B2, el «efecto represa»);
    - los residuos peligrosos que se tiran por el desagüe o a la orilla;
    - la vegetación de ribera que sostiene la orilla y da casa a la fauna.
  - **Datos que el periódico no trae:** el periódico no dice dónde van las pilas ni las medicinas vencidas, ni cuántos hogares las separan. ADR-0028 solo deja citar una sección o la portada del periódico, así que ese reto no se podía escribir con datos.
  - **Requisito para otras fuentes:** si un reto cita algo fuera del periódico, la fuente tiene que ser oficial y se tiene que poder abrir y revisar, igual que una sección del periódico.
- **Decisión:**
  1. **Tres retos nuevos en la página propia `GDR`.** Cada uno emite `game_completed` por actividad, como los demás (ADR-0017).
     - **Destapa el puente (`bridge_unclog`):**
       - **Cómo se juega:** la basura y los seres vivos bajan por tres carriles hacia un puente. Tocar la basura la saca del río, y tocar un pez o un ave lo deja seguir, sin castigo. La basura que llega al puente se atora y llena un medidor de tapón; con el medidor lleno, el río se desborda.
       - **Modo contrarreloj:** 60 s. Se completa si al acabar el tiempo el río no se desbordó.
       - **Modo sin tiempo:** el río va a la mitad de la velocidad, nunca se desborda y se completa al sacar la meta de basura.
       - **"Reducir movimiento":** el río avanza a saltos de 1 s, sin animación.
       - **Fuente:** B2 («efecto represa»).
     - **Antes de que llegue al río (`hazard_drain`):**
       - **Cómo se juega:** un objeto baja por el desagüe y se elige dónde va: Orgánico, Reciclable o "Aparte, a un punto de recolección".
       - **Errores:** un error, o un objeto que se deja llegar en el modo con tiempo (12 s por objeto), ensucia el medidor del agua del río.
       - **Explicación:** cada objeto dice por qué daña el río y de dónde sale el dato.
       - **Se completa** al pasar por todos los objetos, aunque haya errores.
     - **Ribera viva (`riverbank`):**
       - **Cómo se juega:** cuatro tramos de orilla dañada de sectores reales; en cada uno se elige qué hacer.
       - **Lo que protege la orilla** (sauces, alisos, molles y otras nativas) restaura el tramo y trae de vuelta su fauna ("Volvió el mirlo").
       - **Lo que la daña** (eucaliptos, escombros, cemento, ganado) queda descartado, con su explicación, y se prueba otra opción.
       - **Se completa** al restaurar los cuatro tramos. No tiene tiempo ni movimiento.
  2. **Fuentes oficiales, además del periódico.** Un `source` puede ser, además de las formas de ADR-0019, `{"externalId": "<id>"}`, que debe ser su única clave.
     - **Registro:** el id apunta a `firebase/seeds/app/external_sources.json`. Cada entrada lleva:
       - `id`, `publisher`, `title` y `label`;
       - `url`, solo https;
       - `checked`, con la fecha en que alguien la abrió (AAAA-MM-DD);
       - `supports`, con lo que dice la fuente que sostiene el dato.
     - **Qué fuentes se aceptan:** sitios del Estado ecuatoriano (`*.gob.ec`) y la base legal de la FAO (`faolex.fao.org`), que publica las normas ecuatorianas. Nada de prensa, blogs ni sitios parecidos (`gob.ec.ejemplo.com`).
     - **Lo que valida el exportador:** que cada `externalId` exista; que el registro no repita ids ni les falten campos; que use solo hosts oficiales y fechas bien escritas; y que no tenga entradas que nadie cite.
     - **Lo que agrega el exportador:** `sourceLabel` a cada dato y, solo para las fuentes oficiales, `sourceUrl`.
     - **En la app:** el dato muestra "Fuente oficial: …" y "Ver la fuente", que abre el enlace con el caso de uso de enlaces externos de `core/` (solo https). El dato del periódico sigue diciendo "Fuente: periódico del taller · …".
     - **Por qué dos fuentes:** el reto de residuos peligrosos cita la norma del MAE sobre pilas usadas (Acuerdo 022 de 2013, en FAOLEX) y la encuesta del INEC de 2014 sobre cómo los hogares desechan pilas y medicinas.
  3. **`SCHEMA_VERSION` pasa a 4.** Hay tipos y `play` nuevos, y `sourceUrl`: una app con el esquema 3 no los sabría leer de Firestore. Hasta que se recargue `dev`, esta app usa el contenido empaquetado (ADR-0021).
  4. **El backend y los eventos no cambian.** Las Gotas XP las decide el backend con `config/gamification`, y la app no calcula ni envía puntos (regla 5).
- **Alternativas consideradas:**
  - **Escribir el reto de residuos peligrosos solo con el periódico:** no se puede, porque el periódico no trata las pilas ni las medicinas. Inventar los datos rompería la regla de ADR-0028 de que cada dato se pueda verificar.
  - **Aceptar cualquier URL:** es más simple, pero un enlace a un blog o a una página parecida a una oficial se vería igual de confiable en la app. La lista de hosts permitidos y el registro con fecha de revisión hacen que cada fuente nueva pase por el PR.
  - **Poner la URL directo en cada tarjeta:** repetiría la misma fuente en varias tarjetas y dejaría la revisión de los hosts esparcida. Con el registro, se revisa en un solo lugar.
  - **Un "Decide el barrio" con presupuesto (ADR-0028):** sigue fuera, por la misma razón: sus efectos serían inventados.
- **Consecuencias:**
  - **Contenido:** los Retos pasan de 9 actividades a 12. Los textos de los tres retos nuevos esperan revisión docente.
  - **Datos que hay que vigilar:**
    - las cifras del INEC son de 2014;
    - los puntos de recolección de pilas y medicinas en Loja no se verificaron, y por eso el reto dice "a un punto de recolección", sin nombrar ninguno.
  - **`dev`:** hay que recargarlo con el seed nuevo (esquema 4) para que los retos existan en Firestore. Hasta entonces, el backend responde a su `game_completed` con un 422 `unknown_activity`.
  - **`core/`:** `app_icons.dart` suma íconos de Lucide (puente, pila, pastilla, conejo, hacha, muro, cerca, arbusto y otros) y sus nombres para el contenido. Por eso pide la revisión de los tres.
  - **Exportador:** `export_app_content.py` (de Cody) suma las validaciones de los tres `play` y del registro. Cada caso tiene su prueba en `test_seed_validation.py`.
  - **Pendiente:** recorrerlos en un teléfono, sobre todo "Destapa el puente", que es el único con tiempo y movimiento, en un Android de gama básica.
