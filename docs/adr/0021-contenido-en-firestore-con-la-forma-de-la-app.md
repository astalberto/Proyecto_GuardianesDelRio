# ADR-0021: Contenido en Firestore con la forma de la app

- **Estado:** Propuesta (2026-11-19).
  - Cambia lo que se carga en Firestore (DATA_MODEL §4) y el script del seed, que son de Cody, así que necesita la aprobación de los tres.
  - El marcador de versión salió de la revisión de ingeniería del plan (D10).
- **Contexto:**
  - `export_app_content.py` arma el contenido de la app desde `firebase/seeds/`.
    - Quita `dataQuality`.
    - Deja solo el nombre de pila de los adultos.
    - Marca lo sensible.
    - Une los overlays (textos de nivel 1, ubicación sobre el río) y nunca exporta las respuestas de los quizzes del periódico.
  - Firestore, en cambio, recibe el seed **crudo**. Si la app leyera esos documentos, se saltaría ese filtro.
  - Además, un documento crudo de `games` se puede leer sin errores aunque no tenga sus descripciones ni la lección de la trivia. Por eso fallar al leerlo no sirve para detectar la forma vieja.
- **Decisión:**
  1. `seed_firestore.py` sube a `sectors` y `games` los mismos documentos que genera `export_app_content.build_all()`, con la privacidad aplicada y los overlays unidos.
  2. También sube `config/gamification`, las reglas provisionales de Gotas XP que lee el backend (ADR-0022).
  3. `zones` y `content` siguen crudos, porque no traen datos personales.
  4. Los documentos de `sectors` y `games` llevan `schemaVersion`. La constante vive solo en `export_app_content.py`, que la escribe en el contenido empaquetado y, a través del seed, en Firestore.
  5. La app lee `sectors` y `games` de Firestore con `FirestoreContentSource` (`core/data/firebase/`). Usa el contenido empaquetado si hay un error, si no hay conexión ni caché, o si algún documento no trae la versión esperada. Ese cambio se registra una vez.
  6. Los ríos y su trazado siguen empaquetados: son estáticos y pesados.
  7. Se retira `--include-review`: los documentos con la forma de la app nunca llevan `dataQuality`.
- **Consecuencias:**
  - Corregir el contenido ya no exige publicar la app de nuevo.
  - Hay que recargar `dev` con el seed nuevo, lo que necesita la service account. Hasta entonces la app usa lo empaquetado, por la versión.
  - DATA_MODEL §4 pasa a describir la forma de la app.
  - Los repositorios (`RiverRepositoryImpl`, `GameRepositoryImpl`) reciben un `ContentSource` y no cambian su contrato.
