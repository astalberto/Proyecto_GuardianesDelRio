# ADR-0015: MVP local con contenido empaquetado y backend simulado

- **Estado:** Propuesta (2026-11-17), pendiente de aprobación de los tres porque toca `core/` y módulos de Cody y Josué.
- **Contexto:** las reglas de Firestore exigen sesión y F0.3 no existe; `POST /events` tampoco. El MVP necesita mapa, fichas y progreso sin esperar a ninguno de los dos, y sin copiar el periódico a mano dentro del código Dart.
- **Decisión:**
  1. `backend/scripts/export_app_content.py` genera `guardianes_del_rio/assets/content/` desde `firebase/seeds/`. Excluye `dataQuality`, quita nombre y edad de menores, reduce a nombre de pila a los adultos y marca los testimonios sensibles. `--check` detecta si quedó desactualizado.
  2. Lo que el seed no trae (ubicación, texto de nivel 1, temas del mapa, ríos) vive en `firebase/seeds/app/` y aún no se sube a Firestore. El trazado de los ríos sale de OpenStreetMap (© colaboradores, ODbL) con `build_river_geometry.py`.
  3. `River`, `Sector`, `RiverRepository`, `PlayerProgress` y `ProgressEventRepository` viven en `core/` porque los usan varias features (regla 4).
  4. `SimulatedProgressRepository` reemplaza a `POST /events`: mismo contrato, idempotencia por ID y reglas provisionales en `gamification.json` (D6). Guarda en el teléfono con `shared_preferences`.
  5. El mapa es Mapbox (ADR-0005). Si no hay token o el estilo no carga, se muestra `SchematicRiverMap`, que dibuja los mismos ríos sin red.
- **Consecuencias:** la app funciona sin cuenta ni backend, pero el progreso y los datos no salen del dispositivo y nada de esto es dato en vivo. Con F0.3 y `POST /events` se cambian las implementaciones en `core/core_providers.dart`, sin tocar pantallas. Antes hay que subir la capa de `firebase/seeds/app/` al modelo de contenido (ADR-0014) y revisar con un docente los textos de nivel 1.
