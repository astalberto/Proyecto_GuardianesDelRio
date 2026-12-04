# ADR-0033: Fotos de los ríos con licencia libre, empaquetadas en la app

- **Estado:** Propuesta (2026-12-04, rama `feature/rivers-fotos-libres`). La propone Alberto como apoyo a `rivers`, que es de Cody. Toca `lib/core/**` (`River`, `ContentPhoto` y el widget de foto), así que necesita la aprobación de los tres.
- **Contexto:**
  - La ficha de cada río y la tarjeta "Río destacado" de Inicio eran solo texto. El plan (§2.2) pide que "lo que se ve primero" lleve una imagen o un dato, la ficha de río de Reparto (F1.3) pide "texto corto, imágenes y datos" y los requerimientos (§4) piden sectores "con textos, imágenes, mapas y testimonios".
  - El periódico del taller no sirve como fuente de fotos: sus imágenes vienen de RTU, La Hora y Hora 32 ("información y fotografías adaptadas"), y el seed decidió no usarlas (`firebase/seeds/README.md`).
  - ADR-0008 ya permite que el contenido editorial lleve imágenes empaquetadas o por URL. Los ríos no están en Firestore: viajan solo en `assets/content/rivers.json` (ADR-0015; `FirestoreContentSource` lee `sectors`, `games` y `lessons`).
  - Búsqueda del 2026-12-04 en Wikimedia Commons (por categoría, texto y coordenadas del trazado de cada río) y en Openverse, que suma Flickr:
    - **Malacatos:** fotos recientes y buenas en Commons. Dos del cauce canalizado desde el puente de la calle Cristóbal Colón (CC BY-SA 4.0, 2025) y una de basura y escombros río arriba (CC BY 4.0, 2019).
    - **Jipiro:** fotos de la laguna del parque (CC BY-SA 3.0) y una garza (CC BY-SA 4.0, 2022).
    - **Zamora:** no hay ninguna foto libre del tramo de Loja. La categoría `Río Zamora` de Commons es de Zamora-Chinchipe, río abajo. Tres fotos CC BY-SA 2.0 de Flickr tituladas "Rio Zamora" muestran un río ancho entre selva, que tampoco es el de Loja. Las fotos de la UTPL del Zamora en Loja son CC BY-NC-SA. La panorámica desde la Puerta de la Ciudad apenas deja ver el cauce.
- **Decisión:**
  1. **Licencias:** solo dominio público, CC0, CC BY y CC BY-SA, que permiten cualquier uso dando crédito. Las NC y ND quedan fuera, porque la app puede publicarse en una tienda. Una foto con dudas sobre su origen o su lugar no entra, aunque su licencia sirva.
  2. **Empaquetadas como assets**, no en Firestore ni en Cloudinary.
     - Van en `guardianes_del_rio/assets/images/img_rio_<riverId>_<n>.webp`, con la convención de `assets/README.md`.
     - Funcionan sin conexión y sin cuota, y no tocan las reglas ni el backend.
     - Cambiar una foto pide una versión nueva de la app, igual que cambiar el texto de un río.
  3. **Datos:** `firebase/seeds/app/rivers.json` suma `photos[]` a cada río, en orden, y la primera es la portada.
     - Cada foto lleva `asset`, `alt`, `author`, `license`, `licenseUrl` y `sourceUrl`, y opcionalmente `changes` (por ejemplo "Recortada").
     - El exportador copia el campo a `assets/content/rivers.json`.
     - En la app es `River.photos` (`List<ContentPhoto>`, vacía si el río no tiene fotos).
  4. **Validación** (`validate_river_photos` en `export_app_content.py`), que corre con `--check`:
     - campos completos y nada desconocido;
     - licencia de la lista blanca;
     - URLs https;
     - un `.webp` de `assets/images/` que exista y pese **≤ 350 KB**;
     - ningún asset repetido.
  5. **Preparación de cada foto:**
     - lado largo de 1440 px como máximo (sin agrandar), WebP y **sin EXIF**, que puede traer el GPS del fotógrafo;
     - las 6 de esta versión suman 1,7 MB.
     - Sin personas identificables ni nadie dentro del río (SECURITY §7 y estándar §7.2).
  6. **Crédito visible** (enmienda E-06 del estándar):
     - debajo de cada foto va "Foto: autor · licencia";
     - al tocarla, un visor a pantalla completa con zoom muestra el texto alternativo, el autor, la licencia con su enlace, la fuente y los cambios ("Reducida para la app" o "Recortada y reducida para la app"), que es lo que piden las licencias CC.
  7. **Dónde se ven:** la ficha del río (galería y visor) y la tarjeta "Río destacado" de Inicio (la portada, 16:9). Un río sin fotos se ve como antes.
- **Alternativas descartadas:**
  - **Fotos en Firestore** (base64): ADR-0008 ya la descartó por el límite de 1 MB por documento y la cuota.
  - **Cloudinary con `imageUrl`:** sumaría red, cuota y un caso sin conexión para un contenido que no cambia sin versión.
  - **Enlazar las fotos de Commons:** depende de un tercero en cada carga, no funciona sin conexión y descarga más de lo necesario.
  - **Aceptar NC o pedir permiso a la UTPL:** queda como camino para el Zamora si el equipo no puede fotografiarlo.
  - **Usar fotos del Zamora río abajo:** sería mostrar otro lugar como si fuera Loja, en una app educativa.
- **Consecuencias:**
  - El APK crece 1,7 MB. El tope por foto lo cuida el validador, y `cacheWidth` hace que en gama básica la foto se decodifique al ancho en pantalla, no a 1440 px.
  - **El Zamora queda sin fotos** hasta que el equipo lo fotografíe en Loja y publique esas fotos como CC BY 4.0 (TODOS), o hasta que la UTPL dé permiso. Con fotos propias, el crédito es "Equipo Guardianes del Río".
  - Sumar una foto: dejar el `.webp` en `assets/images/`, sumar su entrada en `app/rivers.json` y correr `export_app_content.py`.
  - El mismo `ContentPhoto` sirve después para los sectores y el atlas de especies.
