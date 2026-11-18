# Árbol de Navegación de la App: "Ríos de Loja - Taller Urbano"

Esta estructura representa la organización de las páginas (pantallas) y componentes principales para una aplicación interactiva basada en el análisis urbano de los ríos Malacatos y Zamora.

> **Nota (2026-11-17):** este árbol organiza el **contenido del periódico** por zonas y sectores; es material fuente. La navegación de la app la define [ESTANDAR_DE_DISENO.md](ESTANDAR_DE_DISENO.md) §13, y sus rutas implementadas están en [TRAZABILIDAD.md](TRAZABILIDAD.md) §4.

## 🌳 Mapa del Sitio (Sitemap)

*   **🏠 Inicio (Home)**
    *   Introducción: "Un profundo análisis dentro de la ciudad" (Contexto de los ríos Malacatos y Zamora).
    *   Causas generales: Crecimiento poblacional, urbanización, canalización.
    *   Menú Principal de Navegación (Zonas).

*   **📍 Zona 01: SUR (Donde el río ingresa a la ciudad)**
    *   **A1. Sector Capulí II**
        *   *Evolución Urbana:* De zona rural a barrio en crecimiento.
        *   *Prácticas de Habitar:* Diálogos cotidianos (Agricultura, ganadería, lavado).
        *   *Topografía y Riesgos:* Geografía del borde y relieve.
        *   *Atlas Biológico:* Especies de flora (Faique, Capulí) y fauna (Colibrí).
    *   **A2. Sector Capulí I**
        *   *Problemática Central:* La indiferencia y la escombrera.
        *   *Servicios:* Cobertura y déficit (Alcantarillado, basura).
        *   *Percepción:* El distanciamiento de la comunidad con el río.
    *   **A3. La Tebaida**
        *   *El Parque Lineal:* Ecos del parque y percepciones ciudadanas.
        *   *Topografía:* Niveles de inundación y "efecto desarenador".
        *   *Biodiversidad:* El pulmón urbano (Flora y contrastes).
    *   **A4. Sector Supermaxi**
        *   *Crecimiento:* Urbanización guiada por el río (1990 - 2024).
        *   *Contrastes Urbanos:* Comercio vs. Inundación (El Mall vs. El Mercado).
        *   *Memoria del Río:* Bordes en contraste (Taludes vs. Cauce abierto).
        *   *Reflejos del Agua:* Usos actuales (Senderos, deporte, movilidad).

*   **📍 Zona 02: CENTRO (El cauce creciente)**
    *   **B1. El León**
        *   *Problemática:* El León bajo el agua (Costo ambiental del progreso).
        *   *Uso de Suelo:* Suelo activo y mixto.
        *   *Secciones Transversales:* Entre pendientes y desbordes.
    *   **B2. Parque Bolívar - Puerta de la Ciudad**
        *   *Impacto Climático:* El olvido del río y el colapso histórico (Puente Imbabura).
        *   *Inseguridad:* Percepción a la orilla del río.
        *   *Efecto Represa:* Basura sólida como causante de desbordes.
        *   *Refugio Verde:* Vegetación nativa vs. introducida.
    *   **B3. El Mayorista**
        *   *Memoria y Abandono:* De plaza de ganado a nodo comercial.
        *   *Servicios:* La influencia del comercio y falta de áreas verdes.
        *   *Conflictos del Habitar:* Caminerías inaccesibles, congestión, informalidad.
        *   *Horizontes Verdes:* Escenarios y secciones viales.

*   **📍 Zona 03: NORTE (Donde el río busca su salida)**
    *   **C1. Parque Jipiro**
        *   *La Laguna:* Crisis, contaminación y belleza paisajística.
        *   *Crecimiento:* Evolución demográfica (2005 - 2025).
        *   *Riesgo:* Análisis de inundación del río Jipiro/Zamora.
    *   **C2. Barrio La Paz**
        *   *Transformación:* De campos agrícolas a ciudad densificada.
        *   *Trama Urbana:* Fragmentación y búsqueda de nodos (Servicios).
        *   *Conflictos:* Erosión del talud, inseguridad en senderos.
    *   **C3. Amable María**
        *   *Borde y Conflicto:* Río, residencia y colapso del sistema de drenaje.
        *   *Voces del Barrio:* Relatos de vecinos, comerciantes y estudiantes.
        *   *Corredor Verde:* Bajo la sombra (Flora del lugar).
    *   **C4. Sector Comil**
        *   *Memoria Lojana:* El río Zamora como límite natural histórico.
        *   *Formas de Habitar:* Organización del suelo (Residencial, industrial, ganadero).
        *   *Quebradas:* Elementos naturales secundarios.
    *   **C5. Sauces Norte I**
        *   *Identidad:* La factura del desorden urbano.
        *   *Convivencia:* Tránsito, ganado y abandono ambiental.
        *   *Comunidad:* Canchas y espacios de encuentro.
    *   **C6. Sauces Norte II**
        *   *Alto Riesgo:* Inundaciones, lodo y deterioro de salud.
        *   *Productividad:* Un barrio con servicios incompletos (Canteras, cultivos).
        *   *Trayectoria del Agua:* La planta de aguas residuales y descargas directas.
        *   *Reflexión Final:* Fortalezas productivas vs. debilidades ambientales.

*   **🎮 Entretenimiento (Edu-Tainment / Gamificación)**
    *   *Mini-Juegos Sur:* "Detective del río" (Laberinto), Sopa de Letras, "Encuentra los errores".
    *   *Mini-Juegos Centro:* Historieta interactiva ("Lo que el río se llevó"), Relatos nocturnos.
    *   *Mini-Juegos Norte:* Crucigrama ecológico, Reto visual "Detectives del río Zamora" (Colorear y encontrar).

*   **ℹ️ Acerca de (Créditos)**
    *   Manifiesto: "Re-pensar el río Malacatos y Zamora".
    *   Listado del equipo: Docentes, edición, tutores y estudiantes del Taller de proyectos urbano arquitectónicos II.

## 📱 Sugerencia de Componentes UI transversales (Para cada página de sector):
*   **Visor de Mapas:** Para mostrar la "Evolución Urbana", "Topografía" y "Zonas Afectadas".
*   **Tarjetas de Testimonios:** Carrusel con citas de los moradores (ej. "Sra. María", "Don Alberto").
*   **Gráficos de Servicios:** Barras de progreso o íconos mostrando la cobertura de agua, electricidad, etc.
*   **Galería Botánica:** Carrusel de imágenes con la flora y fauna de la zona.