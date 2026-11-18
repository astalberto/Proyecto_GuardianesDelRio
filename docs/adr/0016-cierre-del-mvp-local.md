# ADR-0016: Cierre del MVP local (misiones, reportes, ranking y Eco-Datos)

- **Estado:** Propuesta (2026-11-18), pendiente de aprobación de los tres porque cambia contratos de API_CONTRACTS.md §2 y toca módulos de los tres. Extiende ADR-0015 (MVP local con backend simulado). El 0014 queda reservado para la cirugía de los documentos de contenido (TODOS.md).
- **Contexto:** con ADR-0015 la app ya tenía contenido empaquetado y un backend de progreso simulado, pero la trivia, la lección, Eco-Datos, los reportes, las insignias y el ranking seguían como "Próximamente". Para cerrar el MVP había que construirlos sin F0.3 (sesión), sin `POST /events`/`POST /reports` y sin proveedor de calidad del agua (D5), y sin duplicar lo que el backend simulado ya calcula.
- **Decisión:**
  1. **Trivia y lección emiten eventos reales** por `ProgressEventRepository` (`question_answered`, `quiz_completed`, `lesson_completed`). `QuizRepositoryImpl` delega en él, como ya decía API_CONTRACTS. Los puntos, misiones e insignias los calcula el backend; la pantalla de resultado suma lo que respondió cada evento (`RewardSummary`).
  2. **Las misiones salen del progreso del jugador.** `PlayerProgress.missions` (calculado por el backend) reemplaza a `MissionRepository` y a su fake, que repetían las mismas misiones con otros datos. `features/missions` queda con `WatchMissionsUseCase`, que ordena y emite en vivo.
  3. **Reportes locales.** `LocalReportRepository` guarda en el teléfono y deja cada reporte en "Recibido": sin la API no hay moderación y la app no simula que la hubo. La ubicación es el sector elegido, nunca el GPS. La foto queda para cuando exista la firma de Cloudinary (ADR-0008).
  4. **Ranking de muestra.** `RankingRepository` (la parte `getRanking` de `GamificationRepository`) mezcla los guardianes de ejemplo de `gamification.json` con los puntos reales del jugador. La pantalla lo dice ("Vista de ejemplo") y solo muestra alias.
  5. **Eco-Datos editorial.** Sin sensores ni proveedor, los indicadores se derivan de lo que el periódico documenta por sector: inundaciones, contaminación, deslaves, alcantarillado, especies, agua tratada (C6) y lluvia récord (B2). El estado ("Estable", "Atención", "Necesita cuidado") sale de una regla que la pantalla muestra. No se inventan mediciones.
  6. Los minijuegos del periódico (sopa de letras y crucigrama) siguen como "Próximamente": RF-06 los marca como fase 2.
- **Consecuencias:**
  - El recorrido mapa → ficha → lección → trivia → Gotas XP → insignias → misiones funciona de punta a punta en el teléfono, sin backend.
  - Con F0.3 y la API se reemplazan las implementaciones en los `*_providers.dart` (`LocalReportRepository`, `SampleRankingRepository`) y en `core/core_providers.dart`, sin tocar pantallas.
  - Los reportes y el progreso no salen del dispositivo: los reportes aprobados aún no aparecen en el mapa.
  - Cambian contratos: `MissionRepository` se retira y se agregan los tipos de reportes y ranking (API_CONTRACTS.md §2.1).
