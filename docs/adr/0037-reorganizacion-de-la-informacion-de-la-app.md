# ADR-0037: Reorganización de la información de la app

- **Estado:** Propuesta (2026-12-04). Implementada en la rama `feature/app-informacion-reorganizada`, sin la aprobación de los dueños ni de los tres.
  - Cambia la barra inferior (enmienda E-07 del estándar), mueve las alertas de crecida a `core/`, borra el ranking (D12) y agrega temas de FCM por zona (contrato con el backend, API_CONTRACTS).
  - Por eso necesita la aprobación de los tres. Toca módulos de los tres dueños: Cody (ríos, mapa, Eco-Datos), Josué (lecciones, Retos, misiones) y Alberto (perfil, notificaciones).
  - Aplica los cambios 1 a 14 de [ANALISIS_INFORMACION_EN_LA_APP.md](../ANALISIS_INFORMACION_EN_LA_APP.md). El 15, los sensores reales, espera a D5.
- **Contexto:**
  - El análisis encontró información repartida y fuera de alcance:
    - "Mis reportes" no tenía entrada.
    - Reportar, la acción principal (ADR-0026), colgaba de Mapa, y el botón central era Escanear, que está en "Próximamente" (D1).
    - Las inundaciones estaban en tres pestañas que no se enlazaban entre sí: las alertas en Perfil, los datos en Eco-Datos y el filtro en Mapa.
    - La trivia de una lección saltaba a Retos.
    - Misiones tenía dos casas.
    - Perfil mezclaba el progreso con la cuenta.
  - Eco-Datos es de `water_quality` y las alertas son de `notifications`. Inicio y Perfil quieren mostrar "Mis reportes", que es de `reports`. La regla 4 no deja que una feature importe a otra.
- **Decisión:**
  1. **Barra inferior:** Inicio · Mapa · **[Reportar]** · Retos · Perfil.
     - El botón central lleva a `/reportes`, el centro de reportes: "Nuevo reporte" arriba, "Mis reportes" debajo y la nota de moderación.
     - Las rutas de reportes salen de Mapa: `/reportes`, `/reportes/nuevo`, `/reportes/confirmacion` y `/reportes/:id`.
     - Escanear vuelve al centro cuando se apruebe D1. Se borran `/inicio/escanear`, `/inicio/qr-completado` y `/inicio/misiones/:id/recorrido`, que estaban en "Próximamente".
  2. **Composición por ranuras.** Cuando una pantalla muestra algo de otra feature, lo recibe como widget desde el router (`HomeScreen(reportsSummary:)`, `ProfileScreen(reportsSection:)`).
     - El router ya es la única pieza de `core/` que importa features (ADR-0012), así que no aparece otra excepción a la regla 4.
     - Los widgets son de `reports` (`MyReportsSummaryCard` y `MyReportsProfileSection`) y leen su propio ViewModel.
  3. **Las alertas de crecida pasan a `core/`.** Se mueven:
     - la entidad `FloodAlert`;
     - el contrato `FloodAlertRepository` y su implementación con Firestore;
     - `WatchRecentFloodAlertsUseCase`;
     - `recentFloodAlertsProvider` y `activeFloodSectorIdsProvider`;
     - los widgets `FloodAlertsBlock`, `ActiveFloodAlertBanner` y `FloodAlertCard`.

     En `notifications` quedan los avisos push: la suscripción, la pantalla de preferencias y lo que llega con la app abierta.
  4. **El estado del río vive en Eco-Datos**, en tres bloques:
     1. **Alertas:** las de los últimos 7 días, con "Qué hacer".
     2. **Sensores:** "Pronto", sin valores, hasta que exista la fuente (D5).
     3. **Lo que documenta el periódico:** cada dato con el enlace a su sector.

     Inicio y el mapa muestran un aviso solo mientras hay una alerta vigente. Con el filtro "Inundación" y una alerta vigente, el mapa resalta los sectores que cubre. Esos sectores llegan en vivo y aparte del contenido: el mapa no espera por ellos.
  5. **Perfil** tiene el progreso (lecciones, retos y misiones), las insignias, "Mis reportes" y el enlace a **"Cuenta y privacidad"** (`/perfil/cuenta`).
     - Esa pantalla nueva tiene el alias, la verificación del correo, la contraseña, los avisos de crecida (`/perfil/cuenta/avisos`), la privacidad, cerrar sesión y eliminar la cuenta.
     - La administración sigue en Perfil, solo para admin.
  6. **Inicio**, en este orden:
     1. la alerta vigente, si hay una;
     2. el saludo con las Gotas XP;
     3. la "Misión del día", con el botón "Ver misiones";
     4. "Mis reportes";
     5. el río destacado;
     6. los accesos a Lecciones y Eco-Datos.

     Sale la vista previa del mapa, sale el acceso a Retos y sale "Generar reporte", porque los tres ya están en la barra.
  7. **Misiones** es una sección de Retos (`/jugar/misiones`). La trivia de una lección se abre en la rama de Inicio (`/inicio/explora/lecciones/:id/trivia`) y su resultado vuelve a Lecciones. Las trivias sueltas siguen en Retos.
  8. **Fichas:** la del sector enlaza "Lección de este sector". El sector toma la lección de menor `order` que lo cite. La del río enlaza "Estado de este río" (`/inicio/calidad-agua?rio=`).
  9. **Nombres:**
     - "Reto diario" pasa a ser "Misión del día".
     - "Historia viva" y "Explora" pasan a ser "Lecciones".
     - "Mapa de cuencas" pasa a ser "Mapa de los ríos".
     - "Detalle de cuenca" pasa a ser "Ficha del río".
     - En Insignias, "Toca Retos o Lecciones".
  10. **Se borra el ranking de muestra (D12):** su pantalla, la ruta `/perfil/ranking` y su feature. Si vuelve, lo calcula el backend y se publica seudonimizado (regla 7).
  11. **Avisos de crecida por zona** (H11):
      - **Temas:** `flood-alerts` es toda Loja y `flood-alerts-sur`, `-centro` y `-norte` son las zonas.
      - **La zona la elige la persona;** no se usa su ubicación. El teléfono se suscribe a un solo tema y lo recuerda en sus preferencias. El backend no guarda nada; FCM sabe a qué tema está suscrito el token del teléfono, sin `uid` ni cuenta.
      - **Envío:** el backend manda el aviso de toda Loja y uno por cada zona que tocan los `sectorIds` de la alerta. La zona sale de la letra del sector: A es Sur, B es Centro y C es Norte. Cada aviso de zona lleva su título ("Lluvias fuertes en tu zona (Norte)", "Posible crecida del río Zamora en tu zona (Norte)"), cierra con "Toca para ver qué hacer." y lleva `zone` en `data`.
      - **Canal de Android `flood_alerts`,** de importancia alta. Lo crea `MainActivity` y el backend lo pide con `channel_id`. Los avisos del reporte (ADR-0034) siguen en el canal por defecto.
      - **Con la app abierta,** el aviso se muestra abajo con su acción ("Ver qué hacer" o "Ver mis reportes"). Un aviso tocado en la bandeja abre su pantalla.
- **Alternativas consideradas:**
  - **Promover `Report` y su repositorio a `core/`** para que Inicio y Perfil lean los reportes. Mueve una feature entera sin necesidad: la ranura alcanza.
  - **Dejar Reportar en Mapa y sumar un acceso en Inicio** (H2, opción B). La acción principal seguiría sin lugar propio.
  - **Que el mapa espere a las alertas, con un tiempo máximo.** Retrasa el mapa y deja un temporizador vivo. Escucharlas aparte es más simple y además se actualiza solo.
  - **Un tema `flood-alerts-todas`,** como proponía el análisis. Conservar `flood-alerts` no rompe a los teléfonos ya suscritos.
- **Consecuencias:**
  - La lista de reportes queda abierta debajo del formulario. Riverpod pausa la suscripción de una pantalla tapada, así que el repositorio local de reportes guarda los cambios mientras está en pausa; sin eso se perdía el reporte recién enviado.
  - Una alerta que toca dos zonas sale en tres mensajes. Si falla uno, la próxima pasada reenvía todos: ninguno se queda sin ella, y como cada aviso lleva el `alertId` como `tag` de Android, el reenvío reemplaza al de la bandeja en vez de duplicarlo.
  - "Vigente" se recalcula cuando vence una alerta, aunque Firestore no cambie: el aviso de Inicio y el resaltado del mapa se apagan a tiempo.
  - Los teléfonos ya suscritos siguen en `flood-alerts` (toda Loja) hasta que elijan una zona.
  - iOS sigue sin push hasta configurar APNs (TODOS).
  - No se probó en un teléfono: el canal de importancia alta y los avisos con la app abierta faltan validarse en el Android físico (plan §2.5).
