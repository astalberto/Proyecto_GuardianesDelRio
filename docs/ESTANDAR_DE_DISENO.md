# Estándar de Diseño — Guardianes del Río

> **Propósito.** Este documento define el estándar visual y de interacción del producto *Guardianes del Río*. Es la referencia normativa para leer, contextualizar y extender cualquier pantalla del proyecto. Todo valor aquí declarado se deriva del archivo de diseño fuente y constituye la única fuente de verdad visual.
>
> **Convención normativa.** Los términos **DEBE**, **NO DEBE** y **PUEDE** indican obligatoriedad. Lo que no esté declarado en este documento no forma parte del sistema.

---

## 1. Contexto del producto

| Atributo | Definición |
|---|---|
| Producto | Aplicación móvil de ciencia ciudadana y educación ambiental sobre las cuencas de Loja, Ecuador (ríos Zamora y Malacatos). |
| Audiencia principal | Estudiantes en edad escolar y su entorno (docentes, familias). |
| Pilares funcionales | **Explorar** (mapa, cuencas, sensores), **Aprender** (trivia, minijuegos, historia), **Participar** (reportes, escaneo de tótems), **Progresar** (XP, niveles, insignias, canjes). |
| Principio rector | **Seguridad primero.** Ninguna pantalla incentiva acercarse al río, tocar residuos o exponer datos personales. |
| Tono | Cercano, motivador, en segunda persona ("tú"), con lenguaje claro y apto para menores. |
| Plataforma de referencia | Móvil, orientación vertical, ancho base **390 pt**. |

---

## 2. Principios de diseño

1. **Claridad antes que decoración.** Cada tarjeta comunica una sola idea principal; la jerarquía se construye con tamaño y peso tipográfico, no con color adicional.
2. **Gamificación con propósito.** Puntos, rachas e insignias siempre se vinculan a una acción de aprendizaje o cuidado ambiental.
3. **Dato comprensible.** Toda métrica técnica (caudal, turbidez, pH, conductividad) DEBE acompañarse de su unidad y de una interpretación en lenguaje llano ("Excelente", "Normal", "Moderada").
4. **Seguridad visible.** Los mensajes de seguridad son componentes de primer nivel, no notas al pie.
5. **Privacidad por diseño.** Los formularios y rankings explicitan qué datos NO se recopilan (alias, ubicación manual, sin rostros).
6. **Consistencia estructural.** Todas las pantallas comparten la misma estructura: cabecera de marca → contenido en columna → navegación inferior.

---

## 3. Color

### 3.1 Paleta base

| Token | Valor | Rol |
|---|---|---|
| `color.brand.navy` | `#00376F` | Color primario de marca. Títulos, texto de énfasis, superficies destacadas (tarjeta héroe), iconografía principal, texto sobre acento lima. |
| `color.brand.navy-deep` | `#0D2B52` | Fondos inmersivos (bienvenida, leyendas, paneles de juego). Texto sobre chips lima. |
| `color.brand.lime` | `#C2F42F` | Acento de acción. Botón primario, botón central de escaneo, chips de recompensa, barras de progreso sobre fondo oscuro, valores destacados en superficies oscuras. |
| `color.brand.teal` | `#006781` | Color secundario/interactivo. Enlaces de regreso, sobretítulos, unidades, texto de progreso, casillas marcadas, barras de progreso sobre fondo claro, borde de zona de carga. |
| `color.water.light` | Celeste claro (cian del río Malacatos) | Exclusivo para representación de cuerpos de agua y datos hídricos en mapas y gráficos. |

### 3.2 Neutros y superficies

| Token | Valor | Rol |
|---|---|---|
| `color.bg.app` | `#F7FAFD` | Fondo general de pantalla. |
| `color.surface.default` | `#FFFFFF` | Tarjetas, campos de entrada, cabecera, navegación inferior, botón secundario. |
| `color.surface.tint` | `#E9F6FC` | Superficie suave: emblema, etiqueta XP, chips informativos, cajas de información, ítem activo de navegación, opción seleccionada, zona de carga. |
| `color.border.default` | `#DFE8EF` | Borde de tarjetas, campos, botón secundario, separador de navegación, carril vacío de barras de progreso, indicador de inicio. |
| `color.text.primary` | `#00376F` | Títulos y etiquetas. |
| `color.text.body` | `#142D43` | Texto de lectura extendida sobre fondo claro (casillas, párrafos de confirmación). |
| `color.text.muted` | `#64748B` | Descripciones, ayudas de campo, notas al pie, etiquetas inactivas de navegación. |
| `color.text.on-dark` | `#FFFFFF` | Títulos sobre navy. |
| `color.text.on-dark-muted` | `#BED8EB` | Texto secundario sobre navy. |

### 3.3 Colores semánticos (estado)

| Estado | Fondo | Texto/Ícono | Uso |
|---|---|---|---|
| Éxito / Seguro / Fácil | `#ECFDF5` | `#08795D` | "Nivel seguro", tendencias positivas, "Correcta", dificultad *Fácil*, índice *Seguro/Óptimo*. |
| Advertencia / Media / Difícil | `#FFFBEB` | `#92400E` (tonos ámbar) | Dificultad *Media* y *Difícil*, índice *Atención*. |
| Alerta | Naranja (línea discontinua) | Naranja | Umbrales de alerta en gráficos ("Límite de alerta"). |
| Bloqueado / Inactivo | Gris neutro claro | Gris medio | Insignias no obtenidas, ítems bloqueados. |
| Vida / Error lúdico | Rojo | Rojo | Exclusivo para indicadores de vidas dentro de minijuegos. |

### 3.4 Reglas de color

- El lima `#C2F42F` **DEBE** reservarse para acciones y recompensas; **NO DEBE** usarse como color de texto sobre fondo claro.
- El texto sobre lima **DEBE** ser navy (`#00376F` o `#0D2B52`).
- Solo **una** tarjeta navy (`#00376F`) por pantalla, como elemento héroe o de resumen principal.
- Los estados semánticos **DEBEN** comunicarse siempre con texto además del color.
- El escalado de colores semáforo (rojo–ámbar–verde) se usa únicamente para indicadores de calidad ambiental.
- Los gradientes se limitan a escalas de datos (p. ej., barra térmica frío → cálido) y a ilustraciones de juego.

---

## 4. Tipografía

### 4.1 Familia

- **Familia única:** *Plus Jakarta Sans*.
- Pesos permitidos: **Medium (500)**, **SemiBold (600)**, **Bold (700)**, **ExtraBold (800)**.
- **NO DEBEN** introducirse familias adicionales. Cualquier texto fuera de esta familia se considera una desviación del estándar.

### 4.2 Escala tipográfica

| Token | Tamaño | Peso | Interlineado | Tracking | Uso |
|---|---|---|---|---|---|
| `type.display` | 38–52 | ExtraBold | Auto | 0 | Métricas protagonistas (caudal, puntaje ambiental, puntos ganados). |
| `type.hero` | 34 | ExtraBold | 115 % | -0.8 % | Titular de bienvenida/onboarding. |
| `type.title.page` | 27 | ExtraBold | 115 % | -0.8 % | Título de pantalla. |
| `type.title.feature` | 23 | ExtraBold | 145 % | 0 | Título en tarjeta héroe. |
| `type.title.card` | 18–19 | ExtraBold | 145 % | 0 | Título de tarjeta principal y saludo. |
| `type.title.section` | 17–18 | ExtraBold | 145 % | 0 | Encabezado de sección dentro de la pantalla. |
| `type.title.tile` | 15–16 | ExtraBold | 145 % | 0 | Título de tarjeta compacta, minijuego, marca. |
| `type.body.lead` | 14 | Medium | 145 % | 0 | Descripción bajo el título de pantalla. |
| `type.button` | 14 | ExtraBold | 130 % | 0 | Etiqueta de botón. |
| `type.unit` | 13 | Bold | Auto | 0 | Unidades de medida junto a métricas. |
| `type.body` | 12–13 | Medium | 145 % | 0 | Texto de lectura en tarjetas. |
| `type.label` | 12 | ExtraBold | 145 % | 0 | Etiquetas de campo, enlaces de acción, valores de progreso. |
| `type.link.back` | 12 | Bold | Auto | 0 | Enlace de regreso (`← Destino`). |
| `type.chip` | 11 | ExtraBold | Auto | 0 | Chips, etiquetas de estado, XP. |
| `type.helper` | 11 | Medium | 145 % | 0 | Ayuda de campo, aclaraciones. |
| `type.overline` | 10 | ExtraBold | Auto | +1.2 % | Sobretítulo de sección en MAYÚSCULAS, color teal. |
| `type.nav` | 10 | SemiBold (inactivo) / ExtraBold (activo) | Auto | 0 | Etiquetas de navegación inferior. |
| `type.footnote` | 10 | Medium | 145 % | 0 | Notas al pie y avisos de vista ilustrativa. |

### 4.3 Reglas tipográficas

- El peso **ExtraBold** define jerarquía; **Medium** define lectura. No se usan pesos ligeros (< 500).
- El sobretítulo (`type.overline`) **DEBE** preceder siempre al título de pantalla en vistas internas.
- Las métricas numéricas **DEBEN** separar valor (display) y unidad (unit) en dos estilos distintos.
- Formato numérico local: separador de miles con punto (`1.240 XP`), decimales con punto en datos técnicos (`14.2 m³/s`).
- Texto alineado a la izquierda por defecto; el centrado se reserva para botones, tarjetas de insignia, accesos rápidos y estados de confirmación.

---

## 5. Espaciado y retícula

### 5.1 Escala de espaciado

`2 · 4 · 6 · 8 · 10 · 12 · 14 · 16 · 18 · 20 · 24`

| Token | Valor | Uso |
|---|---|---|
| `space.xxs` | 2–4 | Separación interna mínima (identidad de marca, título/subtítulo). |
| `space.xs` | 6–8 | Gap entre etiqueta y campo, entre íconos y texto, entre elementos de un chip. |
| `space.sm` | 10 | Gap entre tarjetas en filas de 2–3 columnas; gap interno de tarjetas compactas. |
| `space.md` | 12 | Gap vertical estándar dentro de tarjetas y entre grupos de una sección. |
| `space.lg` | 14 | Padding de tarjetas compactas, campos y cajas de información. |
| `space.xl` | 18 | Padding estándar de tarjeta. |
| `space.2xl` | 20 | Margen lateral de pantalla y gap entre bloques de contenido. |
| `space.3xl` | 24 | Padding inferior del contenido, padding de zonas de carga. |

### 5.2 Retícula de pantalla

| Elemento | Especificación |
|---|---|
| Ancho de pantalla | 390 |
| Margen lateral | 20 a cada lado → ancho útil **350** |
| Contenido | Columna vertical única; gap entre bloques **20**; padding superior **16**, inferior **24** |
| Filas de 2 columnas | 2 × 169–170 con gap 10–12 |
| Filas de 3 columnas | 3 columnas iguales con gap 10 |
| Ancho interno de tarjeta | 350 − (18 × 2) = **314** |

---

## 6. Forma y elevación

### 6.1 Radios

| Token | Valor | Uso |
|---|---|---|
| `radius.xs` | 5 | Casillas de verificación. |
| `radius.md` | 12 | Campos de entrada, cajas de información, ítem de navegación, métricas internas. |
| `radius.lg` | 16 | Zonas de carga, sub-tarjetas de métricas, paneles internos. |
| `radius.xl` | 20 | Tarjetas. |
| `radius.screen` | 28 | Contenedor de pantalla. |
| `radius.pill` | 999 | Botones, chips, etiquetas, barras de progreso, emblema, avatares. |

### 6.2 Bordes

- Grosor único de **1**, color `color.border.default`.
- Tarjetas navy llevan borde del mismo color que su fondo.
- Estado seleccionado: borde **teal/navy** sobre fondo `color.surface.tint`.
- Zona de carga: borde **discontinuo** teal.

### 6.3 Elevación

- Un único nivel de sombra: **suave, difusa y de baja opacidad**, aplicada a tarjetas principales.
- Tarjetas en retícula (minijuegos, insignias) y campos **NO** llevan sombra; se delimitan solo con borde.
- No existen niveles de elevación adicionales.

---

## 7. Iconografía e ilustración

### 7.1 Íconos

- Estilo **lineal (outline)**, trazo uniforme y redondeado, tamaño base **22** (rango 16–24).
- Color por defecto: navy `#00376F`; sobre fondos oscuros: blanco o lima.
- Contenedor circular opcional (`radius.pill`) con fondo `color.surface.tint` (estado neutro) o lima (estado logrado/activo).
- Los íconos de acción en botones se colocan a la izquierda del texto; la flecha de avance (`→`) a la derecha.

### 7.2 Ilustración

- **Ilustración narrativa** a sangre en pantallas de bienvenida: paisaje andino, río, vegetación nativa, personajes explorando desde zonas seguras.
- **Mascota** (personaje "Lewy Explorador"): aparece en burbujas de consejo dentro de paneles oscuros para guiar o explicar datos.
- **Ilustración de juego**: plana, con olas estilizadas y objetos en círculos blancos.
- Las ilustraciones **NUNCA** muestran a personas dentro del río o manipulando residuos.

### 7.3 Visualización de datos

- Gráficos de línea con relleno degradado suave hacia abajo, punto final marcado y línea de umbral discontinua.
- Ejes mínimos: solo etiquetas de inicio, umbral y fin.
- Mapas esquemáticos: retícula clara, ríos como trazos gruesos (navy para Zamora, celeste para Malacatos), hitos como círculos con borde navy y etiqueta en píldora blanca; hito activo resaltado en lima con halo.
- Toda visualización incluye leyenda textual.

---

## 8. Componentes

### 8.1 Cabecera de marca (App Bar)

- Alto **68**, fondo blanco, padding horizontal **20**, gap **9**.
- Izquierda: emblema circular 34 × 34 (gota navy sobre `surface.tint`).
- Centro: nombre del producto (`type.title.tile`, 16) + localidad (10, Bold, teal).
- Derecha: etiqueta XP en píldora `surface.tint`, texto navy 11 ExtraBold.
- Presente en **todas** las pantallas internas.

### 8.2 Navegación inferior (Tab Bar)

- Alto **80**, fondo blanco, borde superior 1, padding 10/12/8/12.
- Cinco destinos distribuidos uniformemente: **Inicio · Mapa · [Escanear] · Jugar · Perfil**.
- Destino: 66 × 49, ícono + etiqueta, gap 5.
  - Activo: fondo `surface.tint`, `radius.md`, etiqueta navy ExtraBold.
  - Inactivo: sin fondo, etiqueta `text.muted` SemiBold.
- Destino central **Escanear**: botón circular lima, elevado sobre la barra, ícono QR navy. Siempre visible, nunca adopta estado "activo" de pestaña.
- Indicador de inicio: barra 124 × 2.4, `border.default`, `radius.pill`.
- Existe una variante maestra por destino activo (Inicio, Mapa, Jugar, Perfil). Cada pantalla **DEBE** usar la variante de la sección a la que pertenece.

### 8.3 Encabezado de pantalla interna

Orden vertical fijo:
1. Enlace de regreso `← {Pantalla anterior}` (teal, 12 Bold).
2. Sobretítulo en mayúsculas (`type.overline`, teal).
3. Título de pantalla (`type.title.page`, navy).
4. Descripción (`type.body.lead`, muted).

Gap interno 7; el bloque se separa del contenido por 20.

### 8.4 Tarjetas

| Variante | Fondo | Borde | Sombra | Padding | Gap | Radio |
|---|---|---|---|---|---|---|
| **Estándar** | Blanco | `border.default` | Sí | 18 | 12 | 20 |
| **Héroe** | Navy `#00376F` | Navy | Sí | 18 | 12 | 20 |
| **Compacta / retícula** | Blanco | `border.default` | No | 14 | 10 | 20 |
| **Métrica interna** | `surface.tint` (claro) o navy translúcido (oscuro) | No | No | 12–14 | 4–6 | 12–16 |
| **Información** | `surface.tint` | No | No | 14 | 5 | 12 |

Estructura canónica de tarjeta estándar: fila superior (chip izquierda / meta derecha, `space-between`) → título → contenido/métrica → descripción → acciones.

### 8.5 Botones

| Variante | Fondo | Borde | Texto | Uso |
|---|---|---|---|---|
| **Primario** | Lima `#C2F42F` | Lima | Navy, 14 ExtraBold | Acción principal; uno por bloque. |
| **Secundario** | Blanco | `border.default` | Navy, 14 ExtraBold | Acción alternativa. |
| **Texto / Enlace** | — | — | Navy o teal, 12–14 ExtraBold | Acciones terciarias ("Ya tengo cuenta", "Jugar →"). |
| **Flotante de escaneo** | Lima | — | Ícono navy | Exclusivo de la navegación inferior. |
| **Icónico circular** | Navy translúcido | — | Ícono blanco | Controles sobre cámara o medios. |

- Alto **50**, padding 14 / 16, gap 8, `radius.pill`, ancho completo del contenedor.
- La flecha `→` indica avance a otra pantalla.
- Cuando dos botones se apilan, el primario va **arriba** y el gap es 12.
- El botón primario puede incluir la recompensa en su etiqueta ("Reportar residuo · +25 XP").

### 8.6 Chips y etiquetas

- Alto **24**, padding 5 / 10 (5 / 13 / 5 / 11 con ícono), `radius.pill`, texto 11 ExtraBold.

| Variante | Fondo | Texto | Uso |
|---|---|---|---|
| Informativo | `surface.tint` | Navy | Conteos, borradores, contexto ("6 disponibles", "3 de 6"). |
| Recompensa | Lima | Navy deep | Retos, bonos, niveles ("Reto diario · +50 XP"). |
| Éxito | `#ECFDF5` | `#08795D` | Estados seguros/correctos, dificultad fácil. |
| Advertencia | `#FFFBEB` | Ámbar `#92400E` | Dificultad media/difícil, atención. |
| En vivo | Lima con punto | Navy deep | Datos en tiempo real. |
| Sobre oscuro | Navy translúcido | Blanco | Rachas, metadatos en tarjeta héroe. |

### 8.7 Filtros segmentados (pestañas en píldora)

- Fila horizontal desplazable de píldoras.
- Activa: fondo lima, punto indicador, texto navy ExtraBold.
- Inactiva: fondo blanco, texto navy.

### 8.8 Barras de progreso

- Alto **7**, `radius.pill`, carril `border.default` (sobre claro) o navy translúcido (sobre oscuro).
- Relleno: teal sobre fondo claro; lima sobre fondo oscuro.
- **DEBEN** acompañarse de etiqueta textual (`1 / 3 zonas limpias`, `83 %`, `1.240 / 1.500`).
- Variante segmentada (pasos discretos, p. ej. tótems escaneados): segmentos iguales, completados en teal, pendientes en `border.default`.

### 8.9 Campos de formulario

- Etiqueta: 12 ExtraBold navy; obligatorio marcado con `*`; opcional explícito (`· Opcional`).
- Campo: fondo blanco, borde `border.default`, `radius.md`, padding 14, alto mínimo 47 (multilínea ≥ 85).
- Texto de ayuda: 11 Medium muted, debajo del campo, gap 8.
- **Zona de carga:** fondo `surface.tint`, borde discontinuo teal, `radius.lg`, padding 24, contenido centrado (ícono, título, ayuda).
- **Casilla:** 20 × 20, `radius.xs`, marcada en teal con check blanco; texto 12 Medium `text.body`.

### 8.10 Opciones de respuesta (selección única)

- Tarjeta blanca con borde, `radius.md`–`radius.lg`, padding 14–16.
- Indicador de letra (A, B, C) en círculo `surface.tint` a la izquierda.
- **Seleccionada:** fondo `surface.tint`, borde navy/teal 1.5–2, indicador navy con letra blanca, texto ExtraBold.
- Bajo el grupo, línea de estado en teal ("Opción B seleccionada · Aún no confirmada").

### 8.11 Listas de clasificación

- Filas en tarjeta blanca con borde, `radius.md`, padding 12–14.
- Posición en círculo (lima para podio, `surface.tint` para el resto), nombre, valor alineado a la derecha en teal ExtraBold.
- Fila del usuario: fondo `surface.tint` y borde teal.
- Nota de privacidad obligatoria al pie.

### 8.12 Insignias

- Retícula 2 columnas de tarjetas compactas centradas.
- Medallón circular: lima (lograda), `surface.tint` (en progreso), gris (bloqueada) con ícono de candado.
- Nombre 14–15 ExtraBold navy; estado 10–11 Medium muted ("¡Lograda!", "4 / 8 · En progreso", "Bloqueada").

### 8.13 Accesos rápidos

- Fila de 3 tarjetas compactas centradas, ícono en círculo + etiqueta 12 ExtraBold.
- El acceso destacado usa círculo lima; el resto `surface.tint`.

### 8.14 Paneles inmersivos (cámara, juego)

- Fondo navy deep o escena ilustrada, `radius.xl`.
- Elementos superpuestos: chip de estado superior, controles icónicos circulares a la derecha, burbuja de mascota inferior en navy translúcido.
- Marco de escaneo con esquinas redondeadas en lima.
- HUD de juego: barra navy con métricas en columnas (etiqueta 10 en mayúsculas + valor 20–24 ExtraBold; puntaje en lima).

---

## 9. Patrones de pantalla

| Tipo | Estructura |
|---|---|
| **Onboarding** | Ilustración a sangre (≈45 % superior) con chip de territorio y emblema → panel navy deep con titular `hero`, descripción, 3 pilares en tarjetas, CTA primario, CTA de texto, nota de propósito. |
| **Dashboard** | Cabecera → tarjeta héroe de perfil (avatar, saludo, nivel, racha, progreso XP) → tarjeta de dato en vivo → mapa → reto diario → accesos rápidos → CTA de reporte → navegación. |
| **Listado / Hub** | Encabezado interno → métricas resumen (2 columnas) → tarjeta héroe de destacado → sección con chip de conteo → retícula de tarjetas compactas → tarjeta de logro → nota al pie. |
| **Detalle de datos** | Encabezado interno → filtros segmentados → tarjeta héroe con índice principal → tarjetas de índice (título + chip de estado, fuente, 2 métricas, visualización, interpretación) → CTA → aviso de seguridad. |
| **Formulario** | Encabezado interno → chip de estado del borrador → caja de seguridad → campos secuenciales → zona de carga → casilla de confirmación → CTA primario → nota. |
| **Pregunta / Juego** | Encabezado interno → chips de progreso y recompensa → barra de progreso → tarjeta héroe con la pregunta → opciones → estado de selección → CTA → caja informativa de apoyo. |
| **Resultado / Confirmación** | Encabezado interno → tarjeta héroe centrada (medallón lima, valor `display` en lima, resumen) → tarjeta de retroalimentación → comparación antes/ahora → progreso de logro → CTA primario + secundario. |
| **Colección / Perfil** | Encabezado interno → tarjeta héroe de identidad → clasificación → retícula de insignias → canjes con progreso y botón secundario de estado. |

---

## 10. Contenido y microcopy

- Voz en **segunda persona singular**, tono amable y motivador; exclamaciones solo en titulares celebratorios.
- Títulos en **sentence case**; sobretítulos en **MAYÚSCULAS**.
- Separador de metadatos: punto medio con espacios (`Nivel 4 · Explorador de Cobre`).
- Recompensas siempre con signo y unidad. La unidad es **Gotas XP** (decisión D9; el wireframe aún muestra "pts" y "XP"): `+50 Gotas XP`, con miles separados por punto (`+1.240 Gotas XP`).
- Tiempos en formato `04h 22m`.
- Unidades técnicas con notación correcta (`m³/s`, `mg/L`, `NTU`, `µS/cm`, `°`).
- Toda acción que involucre el entorno físico incluye recordatorio de seguridad ("desde un lugar seguro", "con una persona adulta").
- Toda captura de datos aclara su tratamiento de privacidad.
- Las vistas ilustrativas o de ejemplo se identifican explícitamente con nota al pie.

---

## 11. Estados e interacción

| Estado | Tratamiento |
|---|---|
| Por defecto | Según componente. |
| Activo / Seleccionado | Fondo `surface.tint` + borde teal/navy, o fondo lima para filtros y pestañas destacadas. |
| Logrado / Completado | Lima (medallones, chips de recompensa) o verde semántico (respuesta correcta). |
| En progreso | Barra de progreso + etiqueta de fracción. |
| Bloqueado | Gris neutro, ícono de candado, etiqueta "Bloqueada". |
| En vivo | Chip lima con punto indicador. |
| Pendiente de confirmación | Línea de estado teal bajo el grupo de selección. |

- Toda tarjeta interactiva comunica su acción con texto (`Jugar →`, `Toca un hito`).
- Las acciones destructivas o de envío requieren confirmación explícita (casilla de seguridad, botón "Confirmar").

---

## 12. Accesibilidad

- Contraste mínimo **4.5:1** para texto de cuerpo; el texto sobre lima es siempre navy.
- Ningún estado se comunica solo con color: siempre se acompaña de texto o ícono.
- Área táctil mínima **44 × 44**; botones a 50 de alto.
- Tamaño mínimo de texto **10**, reservado para metadatos y notas; el texto de lectura no baja de **12**.
- Los valores numéricos se presentan con su interpretación textual.
- La mascota y las ilustraciones son de apoyo; la información crítica nunca depende de ellas.

---

## 13. Arquitectura de navegación

```
Bienvenida
└── Inicio (Dashboard)
    ├── Sensores y calidad del agua ── Reportar residuo
    ├── Mapa de cuencas ── Detalle de cuenca ── Nuevo reporte ── Confirmación ── Detalle de reporte
    ├── Explora (Historia y Eco-Datos)
    ├── Escáner QR ── Misión QR completada
    ├── Zona de juegos ── Trivia en progreso ── Resultado de trivia
    │                 └── Minijuego (Limpiador de Ríos)
    ├── Misiones ambientales ── Mapa del recorrido
    └── Perfil y progreso ── Premios e insignias
```

- Cada pantalla pertenece a exactamente una sección de la navegación inferior.
- El regreso jerárquico se expresa con el enlace `← {Padre}` y nombra siempre la pantalla de origen.

---

## 14. Nomenclatura

- Nombres de pantalla en español, descriptivos y en sentence case: `{Sección} - {Propósito}`.
- Capas nombradas por función, no por apariencia (`Cabecera de explorador`, `Alerta hidrológica`, `Reto diario`, `Campo de reporte`, `Confirmación de seguridad`).
- Componentes maestros con sufijo de variante: `Barra inferior (maestra) - {Destino}`.

---

## 15. Criterios de conformidad

Una pantalla cumple el estándar cuando:

- [ ] Usa exclusivamente los colores, radios y espaciados declarados.
- [ ] Usa exclusivamente *Plus Jakarta Sans* con los pesos permitidos.
- [ ] Respeta el ancho útil de 350 y márgenes de 20.
- [ ] Incluye cabecera de marca y navegación inferior con el destino correcto activo.
- [ ] Contiene como máximo una tarjeta héroe navy y un botón primario por bloque.
- [ ] Acompaña cada métrica con unidad e interpretación.
- [ ] Comunica estados con texto además de color.
- [ ] Incluye mensaje de seguridad cuando la acción involucra el entorno físico.
- [ ] Explicita el tratamiento de datos en formularios y rankings.
- [ ] Sigue el orden canónico del encabezado interno.

---

## 16. Enmiendas

Las decisiones visuales nuevas entran aquí como enmienda (plan §9). Una enmienda **propuesta** no es todavía parte del sistema: necesita la revisión del responsable del sistema de diseño (F0.2, Alberto) y la aprobación del equipo.

### E-01 · Estados de carga, vacío y error — *propuesta (Sprint 2, 2026-11-17)*

Los requerimientos (§6.4) los marcaban como pantallas faltantes y el checklist infantil del plan (§2.1) exige que lleven a la mascota y una salida. Patrón:

- Se mantiene el encabezado interno de la pantalla (§8.3); el estado ocupa el lugar del contenido, centrado (como los estados de confirmación, §4.3).
- **Orden:** mascota (círculo de 96 en `color.surface.tint` con la gota en navy, provisional hasta la ilustración de Lewy, D8) → título (`type.title.card`, navy) → mensaje (`type.body`, `color.text.muted`) → acciones.
- **Carga:** mascota, indicador circular (se omite con "reducir movimiento") y "Cargando…".
- **Error:** un mensaje por tipo de fallo, en segunda persona y sin detalles técnicos ("Parece que no hay conexión" · "Revisa el wifi o los datos y vuelve a intentarlo."). Botón primario "Intentar otra vez" y debajo, a 12, el secundario "Volver a {Sección}".
- **Vacío:** título que anuncia lo que viene ("Pronto habrá lecciones") y un solo botón para salir.
- Sin exclamaciones (§10: solo en titulares celebratorios).

Implementación: `guardianes_del_rio/lib/core/widgets/state_views.dart` y `mascot.dart`. Al aprobarse, los valores pasan a los tokens de `core/theme/`.

### E-02 · Público joven y general: tono, seguridad y checklist — *aceptada por el grupo (2026-11-23, [ADR-0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md))*

La app deja el enfoque infantil y pasa a ser una plataforma informativa y de reportes ciudadanos para jóvenes y público general. **Los tokens visuales, los componentes y la navegación no cambian.** Cambia lo siguiente:

- **§1, audiencia principal:** jóvenes (13 a 17) y público general (vecinos, estudiantes, docentes). Ya no son "estudiantes en edad escolar".
- **§1, pilar Aprender:** los minijuegos se rediseñan hacia la concientización ambiental (D11).
- **§1, tono:** cercano y en segunda persona ("tú"), con lenguaje claro. Ya no se pide "apto para menores", pero sigue sin haber contenido que exponga datos personales.
- **§10, seguridad:** el recordatorio de seguridad sigue en toda acción que involucre el entorno ("desde un lugar seguro", "sin acercarte al agua"), pero se quita "con una persona adulta".
- **Checklist:** el "checklist infantil" del plan pasa a ser el checklist de accesibilidad (plan §2.1). Se mantienen 44×44, el texto al 130 %, TalkBack, el color y 360 de ancho. Salen las reglas propias de niños: 48×48 en juegos, temporizadores apagados para `child` y la mascota obligatoria en los errores, que queda opcional (E-01 sigue igual).
- **Cuentas (§9, onboarding):** la Bienvenida ofrece "Explorar sin cuenta", "Crear cuenta", "Ya tengo cuenta" y "Continuar con Google". Las pantallas que piden cuenta usan un estado de "Necesitas una cuenta" con el mismo patrón de E-01: mascota, título, mensaje y acciones.

### E-03 · La pestaña Jugar pasa a llamarse Retos — *propuesta (2026-11-25, [ADR-0028](adr/0028-retos-de-concientizacion-para-jovenes-y-adultos.md))*

D11 reorienta los juegos hacia la concientización ambiental para jóvenes y adultos. **La barra sigue teniendo cinco destinos en el mismo orden; solo cambia el cuarto.**

- **§8.2, barra inferior:** Inicio · Mapa · [Escanear] · **Retos** · Perfil. El ícono es una pieza de rompecabezas (`AppIcons.play`, Lucide `puzzle`). Las rutas no cambian (`/jugar`).
- **§13, árbol:** "Zona de juegos" pasa a llamarse "Retos": arriba va el reto destacado, después los retos del río y al final los juegos del periódico por zona. "Minijuego" es la pantalla de cada reto.
- **§8.14, HUD de juego:** con contrarreloj, el HUD muestra el tiempo, lo logrado y el récord. Un objetivo que se toca dentro del panel de juego sigue teniendo al menos 44×44 (los objetos del Limpiador miden 64).
- **§9, patrón Pregunta / Juego:** al responder, la retroalimentación dice cuál era la respuesta y por qué, sin rojo (§12), y debajo va la fuente del dato en el periódico ("Fuente: periódico del taller · Puerta de la Ciudad (B2)").
- **Un solo botón primario por pantalla (plan §2.1):** en el resultado de "¿Esto se reporta?", "Hacer un reporte" va como secundario, junto al recordatorio de seguridad.

### E-04 · Lista de destinos en una tarjeta y retícula de Retos adaptable — *propuesta (2026-12-04, rama `feature/ui-refinamiento`)*

Sale de la auditoría de UI (`docs/ui-refinamiento/UI_AUDIT.md`, hallazgos A4 y A5). Compone valores ya declarados; no agrega colores, radios ni sombras.

- **§8.4, lista de destinos (`GdrNavList`):** varios accesos seguidos a otras pantallas van en una sola tarjeta compacta, con una fila de al menos 60 por destino: ícono en círculo de 36 (§7.1), nombre en `AppText.button` y chevron teal. Las filas se separan con la línea de borde (§6.2), que arranca donde empieza el texto. Las acciones (guardar, cerrar sesión, eliminar) siguen siendo botones. Se usa en Perfil.
- **§5, retícula de Retos:** las dos columnas de 169–170 se usan donde caben, cuando cada columna mide al menos 168 y el texto no supera el 115 %. Si no, los retos van en una columna, con la misma tarjeta en horizontal: ícono a la izquierda y, debajo del texto, los chips y "Jugar →" en una fila. En la retícula, el pie de la tarjeta se alinea abajo.

### E-05 · Enlace de regreso más visible — *propuesta (2026-12-04, rama `feature/ui-refinamiento`)*

A 12 Bold, con una flecha de texto, el regreso se perdía bajo el título de 27 y se confundía con el sobretítulo, que es del mismo teal (`docs/ui-refinamiento/UI_AUDIT.md`, hallazgo A14). Cambia el punto 1 de §8.3 y el token `type.link.back` de §4.2. El orden del encabezado y el texto, que es el nombre del padre (§13), siguen igual.

- **§8.3, enlace de regreso:** el ícono `arrow-left` de Lucide, de 18 y en teal, va dentro de un círculo de 32 de `color.surface` con la línea de borde (§6.2). Al lado, a 8, va el nombre del padre. Todo el control mide 44 de alto (§12) y al presionar se resalta como una píldora. El sobretítulo va justo debajo de esa fila.
- **§4.2, `type.link.back`:** 14 ExtraBold (el tamaño de `type.button`), interlineado de 130 %, en teal, en una línea.
- **Accesibilidad:** el lector de pantalla lo anuncia como "Volver a {Padre}", como un botón aparte del sobretítulo.

### E-06 · Fotos del contenido — *propuesta (2026-12-04, rama `feature/rivers-fotos-libres`, [ADR-0033](adr/0033-fotos-de-los-rios-con-licencia-libre-empaquetadas.md))*

El estándar no tenía fotos: solo ilustración (§7.2). Esta enmienda las suma para el contenido editorial, con valores ya declarados; no agrega colores ni radios.

- **Foto suelta (`ContentPhotoView`):** recorte `cover`, `radius.xl` como una tarjeta o `radius.lg` dentro de una (§6.1), sin borde ni sombra. Si no carga, queda el fondo `color.surface.tint` con el ícono `image` de 22 en `color.text.muted`.
- **Crédito:** debajo de cada foto, a 4–8, va "Foto: autor · licencia" en `type.helper` (§4.2). Nunca va encima de la imagen.
- **Galería de la ficha de río:** 3:2, después del encabezado interno y antes de la tarjeta héroe (patrón Detalle de datos, §9). Con varias fotos se deslizan de lado y asoma la siguiente; junto al crédito, un chip "1 de 3" dice la posición con texto (§12).
- **Visor:** al tocar una foto se abre a pantalla completa sobre `color.brand.navy-deep`, con zoom y el botón "Cerrar" de 48. Debajo van el texto alternativo en `type.body` blanco y, en `type.helper` con `color.text.on-dark-muted`, el autor, la licencia con su enlace, la fuente y los cambios.
- **Río destacado de Inicio:** la primera foto va arriba de la tarjeta, en 16:9 y con `radius.lg`, seguida de su crédito.
- **Qué fotos entran:** licencia libre con crédito (CC0, CC BY y CC BY-SA), sin personas identificables ni nadie dentro del río ni manipulando residuos (como §7.2), y siempre del lugar que dicen mostrar. Cada una lleva un texto alternativo que describe lo que se ve.

### E-07 · Reportar en el centro y nuevo árbol de navegación — *propuesta (2026-12-04, rama `feature/app-informacion-reorganizada`, [ADR-0037](adr/0037-reorganizacion-de-la-informacion-de-la-app.md))*

Sale del análisis de la información de la app ([ANALISIS_INFORMACION_EN_LA_APP.md](ANALISIS_INFORMACION_EN_LA_APP.md)). Usa valores ya declarados y no agrega colores, radios ni sombras.

- **§8.2, barra inferior:** Inicio · Mapa · **[Reportar]** · Retos · Perfil.
  - El destino central es un círculo lima de 52, elevado sobre la barra, con el ícono de reporte en navy. Lleva debajo la etiqueta "Reportar", en `type.nav`.
  - A diferencia de Escanear, **sí tiene estado activo**: con el centro de reportes abierto, el círculo lleva un borde navy de 2 y la etiqueta pasa a ExtraBold. Así el estado no depende solo del color (§12).
  - El lector de pantalla lo anuncia una sola vez, como "Reportar".
  - Escanear vuelve al centro cuando se apruebe D1; Reportar pasaría entonces a Inicio y a Mapa.
- **§13, árbol:**

```
Bienvenida
└── Inicio (Dashboard)
    ├── Sensores y calidad del agua (Eco-Datos): Alertas · Sensores · Periódico
    └── Lecciones ── Lección ── Trivia de la lección ── Resultado
Mapa de los ríos ── Ficha del río · Ficha del sector
Reportar ── Nuevo reporte ── Confirmación
        └── Detalle de reporte
Retos ── Misiones ambientales
     ├── Trivia en progreso ── Resultado de trivia
     └── Minijuego
Perfil y progreso ── Premios e insignias
                 ├── Cuenta y privacidad ── Avisos de crecida
                 └── Administración (solo admin)
```

- **Aviso de alerta vigente (Inicio y Mapa):** una tarjeta con el estado Advertencia de §3.3 (fondo `#FFFBEB` y borde ámbar `#92400E` de 1) y `radius.lg`, solo mientras hay una alerta vigente. Lleva el ícono de crecida, "Alerta de crecida vigente" o "Vigilancia de crecida vigente", el nombre de la alerta y "Ver qué hacer →" en teal. Abre Eco-Datos. Es región viva para el lector de pantalla.
- **Selector de zona (Avisos de crecida):** píldoras `GdrChoicePill` con "Toda Loja", "Zona Sur", "Zona Centro" y "Zona Norte". La elegida lleva check y borde teal.
- **§14, nomenclatura:** "Reto diario" pasa a llamarse "Misión del día" (es una misión, no un reto de la pestaña Retos).

### E-08 · Métricas que se apilan con el texto grande — *propuesta (2026-12-09, en `main` con #38)*

Sale de la revisión de la app a 360 de ancho con el texto al 130 %. En la ficha del río y en la del sector, tres métricas en columnas iguales dejaban 65–77 de ancho para la etiqueta, y Flutter partía una palabra a la mitad ("registrada-s", "especie-s"). No agrega valores nuevos.

- **§8.4, métricas internas en fila (`GdrRow`):** siguen en columnas iguales y de la misma altura mientras cada una quepa sin partir una palabra. Si alguna no cabe, todas se apilan a lo ancho, una debajo de otra, con el mismo gap y la misma tarjeta (valor arriba, etiqueta debajo). Perfil, Insignias y Retos siguen en fila; la ficha del río y la del sector, con el texto grande, las apilan.
- **§8.4, fila superior de una tarjeta:** el chip a la izquierda y el dato a la derecha, en `space-between`. Si los dos no caben, el dato baja a su propia línea y el chip no se parte (la "Misión del día" de Inicio).

Implementación: `guardianes_del_rio/lib/core/widgets/gdr_common.dart` (`GdrRow`), con la prueba `test/core/widgets/gdr_row_test.dart`.

### E-09 · Caudal estimado: tarjeta y gráfico — *propuesta (2026-12-12, en `main` con #39, [ADR-0039](adr/0039-caudal-estimado-en-eco-datos.md))*

Aplica el patrón Detalle de datos (§9) y el gráfico de línea (§7.3) al caudal que calcula un modelo. Usa colores, radios y tamaños ya declarados.

- **Tarjeta de un tramo:** nombre y chip de estado, la fuente ("Fuente: modelo GEOGLOWS · estimado"), dos métricas internas (el caudal de ahora y el máximo, con su hora), el gráfico, qué significa en una o dos frases, los sectores cercanos y "Ver día por día", con los datos del gráfico en texto. El título de la sección lleva la etiqueta "Estimado".
- **Chip de estado:** los mismos de las alertas. "Alerta" va en `warning` y "Vigilancia" en `info`, los dos con el ícono de advertencia. "Sin crecida prevista" va en `info`, sin ícono. No va en verde, porque que el modelo no vea una crecida no quiere decir que el río sea seguro.
- **§7.3, escala:** empieza en cero y llega siempre al nivel que se muestra. Así, una subida pequeña en época seca no parece una crecida.
- **§7.3, punto marcado:** se marca **el máximo**, no el último punto, porque en un pronóstico es lo que importa. Su valor se escribe solo si no tapa nada; también está en la métrica.
- **§7.3 y §3.3, umbral:** una sola línea discontinua, la del nivel que alcanza el máximo o, si no alcanza ninguno, la de vigilancia. Lleva su nombre y su valor en texto. §3.3 pide naranja sin decir cuál: es `#B4470F`, el de `errorSoft`, que da 5.4:1 sobre blanco (`AppColors.threshold`).
- **§4.3, números:** el caudal va con un decimal ("7.1 m³/s"). Los litros van sin el punto de miles ("7100 litros", "15 mil litros"), porque "7.100 litros" al lado de "7.1 m³/s" parece el mismo número.
- **Lector de pantalla (§12):** el gráfico se anuncia en una frase, con el caudal de ahora, el máximo, su hora y el nivel. Cada día del detalle se lee junto con sus valores.

Implementación: `guardianes_del_rio/lib/features/water_quality/presentation/widgets/river_flow_block.dart` y `flow_chart.dart`, con los textos en `presentation/flow_texts.dart`. La tarjeta del tramo y su chip de estado los cambia E-10.

### E-10 · Un río por tarjeta y el peligro en palabras — *propuesta (2026-12-15, en `main` con #39, [ADR-0040](adr/0040-un-rio-por-tarjeta-y-alertas-de-crecida-sin-backend.md))*

Toma la idea del carrusel de variables de HydroMet y la aplica a un río por tarjeta. Usa colores, radios y tamaños ya declarados; la capa sobre la foto es un color de la paleta con transparencia, no un degradado (§3.4).

- **Carrusel de ríos (Eco-Datos):**
  - **Tarjetas:** una por río, verticales y de `radius.xl`. La del centro ocupa el 80 % del ancho y las de los lados asoman, al 90 % de tamaño y al 60 % de opacidad. Al cambiar de tarjeta se animan con `motion.standard`, o sin animación con "reducir movimiento".
  - **Cómo se elige un río:** deslizando, o tocando la tarjeta que asoma. Reemplaza los filtros "Elige un río".
  - **Fondo:** la primera foto del río (E-06), con una capa de `color.brand.navy-deep` al 72 %. Sin foto, `color.brand.navy` sólido.
  - **Contenido, centrado:**
    - el ícono de olas de 32 en blanco;
    - el nombre del río en `type.title.card` blanco;
    - el caudal en `type.hero` lima, con "m³/s" en `type.unit` blanco (§4.3);
    - "caudal estimado ahora" en `type.body` blanco;
    - el chip de peligro.

    Sobre la foto solo va texto blanco o lima: en el peor caso, un cielo blanco, dan 5.8:1 y 4.5:1.
  - **Chip de peligro:** "Peligro alto" en `warning` y "Peligro moderado" en `info`, los dos con el ícono de advertencia. "Sin crecida prevista" va en `info` sin ícono, y nunca en verde (E-09).
  - **Altura:** la de la tarjeta más alta, medida con el ancho real. Crece con el texto del sistema, sin cortar nada al 200 %, y nunca baja de 240.
  - **Debajo de la tarjeta:** el crédito de la foto, o "Sin foto de este río todavía.", en `type.helper`, nunca encima de la imagen (E-06). Al lado, el chip "1 de 3", que el lector de pantalla anuncia como "Río 1 de 3".
  - **Lector de pantalla:** cada tarjeta es un botón con el río, el caudal y el peligro en una frase. Llega también a las de los lados.
  - **El tramo que se muestra:** el que más preocupa del río. El detalle de abajo empieza por ese mismo tramo.
- **Escala de peligro (tarjeta de un tramo):** reemplaza el chip de estado de E-09.
  - **Forma:** tres segmentos de 8 de alto, en píldora y separados por 4, que se llenan hasta el paso del nivel. "Sin crecida prevista" llena 1 en `teal`, "Peligro moderado · vigilancia" llena 2 en `warning` y "Peligro alto · alerta" llena 3 en el naranja del umbral (`#B4470F`, E-09).
  - **Texto:** debajo, en `type.label` del mismo color. El lector de pantalla dice "Nivel de peligro: …, 2 de 3".
- **Tarjeta de un tramo (cambia E-09):** el orden es el nombre del tramo, la fuente, la escala, las dos métricas, qué significa y los sectores cercanos. El gráfico y el detalle por día se pliegan en "Ver los próximos 3 días" (`MoreInfo`). El título de la sección es el nombre del río, con la etiqueta "Estimado".
- **Alertas (cambia E-07):** el aviso de Inicio y del mapa dice "Alerta de crecida: peligro alto" o "Vigilancia de crecida: peligro moderado". El resumen de cada alerta empieza por su peligro: "Peligro alto: el pronóstico llega a …".

Implementación: `guardianes_del_rio/lib/features/water_quality/presentation/widgets/river_carousel.dart`, `danger_scale.dart` y `river_flow_block.dart`, y las palabras del peligro en `lib/core/widgets/flood_alert_widgets.dart` (`floodDanger`).

### E-11 · Listas compactas con detalle, los ríos hoy y el avance — *propuesta (2026-12-15, en `main` con #40 y #41, [ADR-0041](adr/0041-los-rios-hoy-en-inicio-y-listas-compactas.md))*

Sale de revisar la app a 360 de ancho pensando en su público (plan §2): los jóvenes buscan un desafío y ver su avance, y el público general, cómo está su río. Usa colores, radios y tamaños ya declarados. **Reemplaza la retícula de Retos de E-04.**

- **§8.4, fila con detalle (`GdrNavList`, amplía E-04):**
  - **Detalle:** debajo del nombre, una línea en `type.label` con lo que hay que saber antes de entrar. Sus partes se separan con " · " en `color.text.muted`.
  - **Ícono:** por defecto, navy sobre `color.surface.tint`. Si la fila avisa de algo, va el fondo del estado (§3.3) con el ícono en su color. Si ya se logró, va lima con el ícono en `navy-deep`.
  - **Sin destino:** una fila que ya no lleva a ningún lado (una misión cumplida) no lleva chevron y no es un botón.
  - **Lector de pantalla:** cada fila se lee en una frase. Si el texto visible no se lee bien en voz alta ("m³/s"), lleva su propia frase.
- **Los ríos hoy (Inicio):** después de la tarjeta del jugador, el título "Los ríos hoy" con la etiqueta "Estimado" y una lista con una fila por río.
  - **Detalle:** el caudal en navy ("1.0 m³/s") y el peligro en palabras: "Sin crecida prevista" en `teal`, "Peligro moderado" en `warning` y "Peligro alto" en el naranja del umbral (E-09). Sin caudal, "Sin caudal por ahora" en `color.text.muted`.
  - **Ícono:** olas sobre `tint`. Con una crecida pronosticada, el de advertencia, en el color de su peligro: sobre el fondo de Advertencia de §3.3, `#FFFBEB`, si es moderado, o sobre `#FFF4ED` (`errorSoftBackground`) si es alto.
  - **Debajo de la lista**, en `type.helper`: "Lo calcula un modelo con el pronóstico del clima; no es una medición. Toca un río para ver los próximos 3 días."
  - **Mientras carga:** "Calculando el caudal de los ríos…". **Si falla:** "No pudimos calcular el caudal ahora", "Revisa el wifi o los datos y vuelve a intentarlo." y el enlace "Intentar otra vez". Lo demás de Inicio no cambia.
  - **Al tocar** una fila, se abre Eco-Datos con ese río elegido.
- **Filas de Lecciones, Retos y Misiones (en lugar de una tarjeta por cada uno):**
  - **Lección:** ícono de libro. Detalle: la dificultad ("Fácil" en `success`, "Media" en `warning`) y la zona.
  - **Reto:** el ícono de su tipo. Detalle: el tipo (si el nombre no lo dice ya), la dificultad con los mismos colores y la recompensa en navy ("+30 Gotas XP").
  - **Misión especial:** ícono de diana. Detalle: qué pide y, debajo, el avance en `teal` ("0 / 1 lección") y la recompensa en navy. Cumplida: check en lima, "¡Misión cumplida!" en `success` y sin destino.
  - **Lo que sigue en tarjeta grande:** el reto destacado de Retos y la misión del día y la semanal de Misiones. Las secciones de Lecciones y Retos van en lista también en un teléfono ancho.
- **Tu avance (Lecciones):** al empezar la lista, una tarjeta compacta (§8.4).
  - **Arriba:** "Tu avance" en `type.label` y, a la derecha, "3 de 14" en teal.
  - **Al medio:** la barra de avance (§8.8).
  - **Abajo,** en `type.helper`: "Empieza por la que quieras: cada una suma Gotas XP.", "Te faltan 11 lecciones." o "Terminaste todas las lecciones. Puedes repasarlas cuando quieras.".
  - **Sin progreso** (un invitado en el modo servidor), no se muestra.
- **Misiones:** dos secciones.
  - **"Para hoy y esta semana":** su chip dice cuántas quedan ("1 por cumplir" o "Todas cumplidas").
  - **"Especiales":** su chip dice cuántas se cumplieron ("2 de 12 cumplidas"). Las pendientes van primero.
- **Orden de Eco-Datos (cambia E-07):**
  - **Sin alertas:** los ríos hoy (el carrusel y el detalle del río elegido de E-10), las alertas con su recordatorio de seguridad, los sensores y el periódico.
  - **Con una alerta vigente, o si las alertas no cargan:** las alertas primero.
  - **De dónde salen las alertas** (INAMHI, GEOGLOWS y la licencia) se pliega en "¿De dónde salen las alertas?" (`MoreInfo`).
- **§8.1, chip de puntos de la cabecera:** dice "5 Gotas XP" si cabe junto al nombre de la app sin cortarlo, y si no "5 XP". El nombre nunca se corta para que entre el chip. El lector de pantalla dice siempre "5 Gotas XP, ir a tu perfil".

Implementación:
- `guardianes_del_rio/lib/core/widgets/gdr_nav_list.dart` y `brand_header.dart`;
- `lib/features/water_quality/presentation/widgets/rivers_today_card.dart`;
- `lib/features/learning/presentation/widgets/lesson_row.dart` (E-14 lo reemplaza por `lesson_table.dart`);
- `lib/features/games/presentation/widgets/game_card.dart` (`gameNavItem`);
- `lib/features/missions/presentation/widgets/mission_card.dart` (`missionNavItem`).

Las pruebas están en `test/core/widgets/brand_header_test.dart` y `test/features/water_quality/rivers_today_test.dart`.

### E-12 · Menos carga: lo repetido va una vez y el detalle se pliega — *propuesta (2026-12-21, rama `feature/ui-menos-carga`, [ADR-0042](adr/0042-menos-carga-visual-y-de-informacion.md))*

Sale de medir la app a 360 de ancho: Eco-Datos medía casi seis pantallas y repetía cuatro veces el consejo de seguridad. Usa componentes, colores y tamaños ya declarados.

- **Regla (amplía la guía de contenido del plan §2.2 a los datos):** lo que ya está en la misma pantalla o en la cabecera no se repite. El detalle (lo que indica el INAMHI, definiciones, el gráfico, titulares, fuentes largas) va en un `MoreInfo` cuyo título dice qué hay dentro: "Ver detalle", "¿Y los sensores?", "Qué significa cada dato".
- **Recuadro de seguridad único (`FloodSafetyBox`):** un `InfoBox` de tono seguridad (§3.3) con el título "Qué hacer si el río crece". Dice qué hacer, que la app no garantiza que el agua sea segura y que ante una emergencia hay que llamar al ECU 911. Debajo lleva el botón secundario "Llamar al 911". Va una sola vez, al final del bloque de alertas, y sigue siendo de primer nivel (principio 4).
- **Alerta vigente:** chips, título, resumen y sectores. Debajo, "Ver detalle" con lo que indica el INAMHI y el enlace a su boletín. Ya no lleva "Qué hacer" ni el botón del 911.
- **Eco-Datos se llama "Cómo están los ríos"** (cambia el árbol de E-07).
  - **Tarjeta del tramo** (cambia E-09 y E-10): el nombre, la escala de peligro, las dos métricas y una o dos frases en `type.body`. "Ver los próximos 3 días" suma, debajo del gráfico y los días, los sectores cercanos y la fuente, en `type.helper`.
  - **Nota del caudal** (`GdrFootnote`): que es un modelo y no un sensor, que puede equivocarse, la hora de consulta y la licencia. Debajo, plegados, "¿Qué son la vigilancia y la alerta?" y "¿Y los sensores?".
  - **Lo del periódico:** la tarjeta héroe del estado y una tarjeta compacta con una fila por dato, con la línea de borde entre filas (§6.2). Cada fila lleva el nombre en `type.label`, el valor en `type.label` navy con la unidad en `type.helper`, y a la derecha el chip de estado (Éxito o Advertencia, §8.6). Sin barra por dato. Debajo, "Qué significa cada dato" plegado.
- **Inicio:**
  - **Saludo compacto (`PlayerHeroCard.compact`):** tarjeta héroe con padding `space.lg`. Lleva el saludo en `type.titleFeature` con un chevron lima a la derecha (el lector de pantalla dice "Ver niveles"), los chips de nivel y racha, la barra y "Te faltan…". No lleva el ícono de 56, el subtítulo ni el total de Gotas XP.
  - **"Sigue aprendiendo":** un `GdrNavList` de una fila, con el detalle en `type.label` y `color.text.muted`. E-14 lo pasa a una sección propia.
  - **Salen** el río destacado (E-06 ya no se aplica en Inicio) y los accesos rápidos (§8.13 ya no se usa en Inicio). Cambia el patrón Dashboard de §9 para esta app.
- **Perfil:** el "Álbum de insignias" muestra 3 filas (`badgeNavItem`), sin destino. Cada una lleva el medallón de §8.12 en el círculo de la fila, el nombre y el estado en texto ("1 / 5 · En progreso", "Bloqueada" o "¡Lograda!" en `success`). La última fila es "Ver todas las insignias". La retícula de §8.12 queda para el álbum completo.
- **Ficha del sector:** "Del periódico" muestra 3 secciones y el enlace "Ver las N secciones" (`GdrTextLink`). Los titulares se pliegan en "Ver los N titulares del periódico".
- **Ficha del río**, en este orden:
  1. la galería, la tarjeta héroe y las métricas;
  2. "Sectores del recorrido" en un `GdrNavList` (detalle: la zona y las especies) y "Saber más";
  3. "Ver el trazado del río", plegado;
  4. lo que documenta el periódico y "Cuídate y cuídalo";
  5. el botón primario de la lección y un `GdrNavList` con "Estado de este río" y "Crear un reporte" (E-04).

Implementación:
- `guardianes_del_rio/lib/core/widgets/flood_alert_widgets.dart` (`FloodSafetyBox`), `player_hero_card.dart` y `badge_tile.dart` (`badgeNavItem`);
- `lib/core/domain/entities/player_progress.dart` (`nextBadges`);
- `lib/features/water_quality/presentation/screens/eco_data_screen.dart`, `widgets/river_flow_block.dart`, `widgets/sensors_block.dart` y `flow_texts.dart`;
- `lib/features/home/presentation/screens/home_screen.dart` y `lib/features/profile/presentation/screens/profile_screen.dart`;
- `lib/features/rivers/presentation/screens/sector_detail_screen.dart` y `river_detail_screen.dart`.

Las pruebas están en `test/core/flood_alerts_test.dart`, `test/core/domain/entities/player_progress_test.dart`, `test/features/home/home_test.dart`, `test/features/water_quality/eco_data_test.dart` y `river_flow_block_test.dart`, y `test/features/rivers/presentation/sector_story_test.dart` y `river_links_test.dart`. Lo de Eco-Datos lo cambia E-13.

### E-13 · Eco-Datos por pestañas: una cosa a la vez — *propuesta (2026-12-21, rama `feature/ui-menos-carga`, [ADR-0042](adr/0042-menos-carga-visual-y-de-informacion.md))*

Sale de ver Eco-Datos en el emulador: aun con E-12 medía 3,8 pantallas, con el caudal de todos los tramos, las alertas y el periódico uno debajo del otro. Aplica el patrón Detalle de datos (§9): filtros segmentados debajo de lo que se elige, y el aviso de seguridad al final. Usa componentes, colores y tamaños ya declarados.

- **Orden de "Cómo están los ríos"** (cambia E-11 y E-12):
  1. el encabezado interno, con la descripción "Desliza para elegir un río y mira cómo está.";
  2. con una alerta vigente, o si las alertas no cargan, el bloque de alertas con su recuadro de seguridad, como en E-11;
  3. el carrusel de ríos (E-10), sin título de sección ni texto de ayuda encima;
  4. a `space.lg`, los filtros segmentados (§8.7) del río elegido: "Caudal" (ícono de olas), "Alertas" (advertencia) y "Periódico" (libro). Sin margen lateral propio: se alinean con la retícula. "Alertas" no aparece cuando las alertas ya van arriba;
  5. a `space.md`, el contenido de la pestaña;
  6. sin alerta arriba, el recuadro de seguridad (`FloodSafetyBox`, E-12), debajo de cualquier pestaña.
- **La pestaña elegida se mantiene** al cambiar de río, y "Caudal" es la que se abre primero.
- **Caudal:**
  - **Pastillas de tramo:** si el río tiene más de uno, una fila de `GdrChoicePill` (como el selector de zona de E-07), separadas por `space.xs`, con el lugar del tramo en una palabra ("Sur", "Centro", "Norte"). La elegida lleva check y borde teal. Empieza por el tramo que más preocupa, el mismo que muestra el carrusel. Con un solo tramo no se muestran.
  - **Una sola tarjeta de tramo** (E-12), la del elegido. Ya no hay título de sección con el nombre del río y la etiqueta "Estimado" (cambia E-09 y E-10): el río lo dice el carrusel y la nota de abajo dice que es un modelo.
  - Debajo, la nota del caudal, "¿Qué son la vigilancia y la alerta?" y "¿Y los sensores?", como en E-12.
- **Alertas:** las del río elegido y las que no nombran un río (las del INAMHI valen para toda la ciudad). Sin el título "Alertas", que ya dice la pestaña, y sin el recuadro de seguridad, que va al final. Siguen "Recibir los avisos en tu teléfono" y "¿De dónde salen las alertas?".
- **Periódico:**
  - la tarjeta héroe del estado y, debajo, en `type.helper`, "Toca un dato para ver qué significa.";
  - **filas que se abren:** la tarjeta compacta de E-12, con un chevron teal de 18 a la derecha del chip. Toda la fila es un área táctil (`GdrPressable`, `radius.md`). Al tocarla, el chevron gira y se despliega debajo qué significa el dato, en `type.body`, y el enlace "Ver el sector …" si lo hay. Se anima con `motion.standard`, o sin animación con "reducir movimiento". Reemplaza "Qué significa cada dato";
  - el botón "Conocer el …" y una nota (`GdrFootnote`) con la regla del estado y la fuente.
- **Lector de pantalla (§12):** cada pestaña se anuncia como seleccionada o no (§8.7). Cada fila del periódico es un botón que se lee en una frase ("Inundaciones: 7 de 8 sectores. Atención") y se anuncia como desplegada o plegada.

Implementación:
- `guardianes_del_rio/lib/features/water_quality/presentation/screens/eco_data_screen.dart` (las pestañas y las filas que se abren);
- `widgets/river_flow_block.dart` (las pastillas de tramo) y `flow_texts.dart` (`reachPlace`);
- `lib/core/widgets/flood_alert_widgets.dart` (`FloodAlertsBlock` con `riverId` e `inTab`).

Las pruebas están en `test/features/water_quality/eco_data_test.dart`, `river_flow_block_test.dart` y `flow_texts_test.dart`, y en `test/core/flood_alerts_test.dart`.

### E-14 · Tabla de lecciones y "Sigue aprendiendo" con su sección — *propuesta (2026-12-21, rama `feature/ui-menos-carga`, [ADR-0042](adr/0042-menos-carga-visual-y-de-informacion.md))*

Sale de ver la app en el emulador. "Sigue aprendiendo" era una fila suelta debajo de "Mis reportes" y se leía como parte de esa sección. Lecciones repetía el mismo ícono de libro en 14 filas, repartidas en cuatro tarjetas. Usa componentes, colores y tamaños ya declarados.

- **Inicio, "Sigue aprendiendo"** (cambia E-12): una sección propia, con su título (`SectionTitle`), como "Mis reportes". Debajo va una tarjeta compacta (§8.4) con:
  - "Lecciones terminadas" en `type.label` y, a la derecha, "3 de 14" en teal;
  - la barra de progreso (§8.8);
  - una línea en `type.helper`: "Empieza por la que quieras: cada una suma Gotas XP.", "Te quedan 11 lecciones." o "Terminaste todas. Puedes repasarlas cuando quieras.";
  - el botón secundario "Ver las lecciones".

  Mientras no se sabe cuántas lecciones hay, solo van la línea y el botón. No propone una lección en particular: el progreso no dice cuáles se terminaron (desviación 92).
- **Tabla de lecciones** (cambia E-11 en Lecciones): una sola tarjeta (`radius.xl`, borde estándar) con:
  - **la cabecera:** "N.º", "LECCIÓN" y "DIFICULTAD" en `type.overline` y `color.text.muted`. "Dificultad" termina donde terminan sus valores. El lector de pantalla no la lee, porque cada fila ya lo dice;
  - **una banda por zona,** de sur a norte y al final "Toda la ciudad": fondo `surface.tint`, el nombre en `type.label` navy y, a la derecha, cuántas lecciones en `type.helper`. El lector de pantalla la anuncia como encabezado ("Zona Sur, 4 lecciones");
  - **una fila por lección:**
    - el número en el recorrido (1 a 14) en `type.button` teal, alineado a la derecha en una columna de 20 que crece con el texto;
    - el título en `type.button` navy y debajo, si la lección es de un sector, su nombre en `type.helper`;
    - a la derecha, la dificultad en `type.label` con el color de su estado ("Fácil" en `success`; "Media" y "Difícil" en `warning`, §3.3) y el chevron teal de 16;
    - alto mínimo 56, padding `space.lg` a los lados y `space.md` arriba y abajo, y la línea de borde entre filas (§6.2), desde donde empieza el título;
    - toda la fila es el área táctil, sin achicarse al tocarla. Sin el ícono de libro.
  - **Lector de pantalla (§12):** cada fila es un botón que se lee en una frase: "Lección 3: El río Malacatos y el parque La Tebaida. Sector La Tebaida. Dificultad fácil."
- **La fuente de las lecciones** pasa del recuadro informativo a una nota al final (`GdrFootnote`), porque no pide hacer nada.

Implementación:
- `guardianes_del_rio/lib/features/learning/presentation/widgets/lesson_table.dart` (`LessonTable`) y `keep_learning_card.dart` (`KeepLearningCard`);
- `lib/features/learning/presentation/screens/explore_screen.dart`;
- `lib/features/home/presentation/screens/home_screen.dart`, con la ranura `keepLearning` que llena `lib/core/navigation/app_router.dart`.

Las pruebas están en `test/features/learning/presentation/explore_screen_test.dart` y `test/features/home/home_test.dart`.
