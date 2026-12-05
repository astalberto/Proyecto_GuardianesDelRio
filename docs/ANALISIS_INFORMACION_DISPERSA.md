# Análisis: información dispersa en la documentación

> **Fecha:** 2026-12-04, sobre la rama `feature/mvp-cierre`.
> **Alcance:** los 80 archivos `.md` del repositorio (unas 7.100 líneas sin contar el periódico).
> **Qué es:** un diagnóstico. No cambia ningún documento. Lo que se proponga aplicar pasa por la revisión de los dueños (CONTRIBUTING §2).
> **Aplicado (2026-12-04, rama `feature/docs-informacion-dispersa`):** los pasos 1 a 9 del §5. Los pasos 10 a 15 necesitan el acuerdo de los tres y están en [TODOS.md](TODOS.md), "Los tres". Desde entonces #29, #31 y #32 están en `main`, y los documentos ya lo reflejan.

---

## 1. Resumen

La documentación es abundante y en general está al día. El problema es que **un mismo dato vive en varios archivos**, y cada cierre de trabajo lo actualiza en unos y lo olvida en otros. Hay 15 hallazgos, agrupados en 8 temas:

| # | Tema | Dónde está repetido | Efecto |
|---|---|---|---|
| A | Estado del proyecto y conteo de pruebas | 5 lugares | El mismo archivo se contradice |
| B | Pendientes de aprobación | 3 listas distintas | Ninguna está completa |
| C | Decisiones D1–D12 | 4 lugares | Valores viejos ("Jugar", "niños") |
| D | ADR | Sin índice; estados solo dentro de cada archivo | Un duplicado, números sin explicar |
| E | Dueños de módulos | 5 tablas | `reports` tiene dos dueños |
| F | Comandos y configuración | 7 lugares | Trucos de `adb` dentro del backlog |
| G | Público objetivo | Restos del enfoque infantil en 6 documentos | Contradice a ADR-0026 |
| H | Material fuente y trabajo de rama | Mezclado con lo normativo en `docs/` | No se distingue qué manda |

---

## 2. Mapa actual: qué dice cada documento

| Documento | Debería decir | Además dice (y se repite en otro lado) |
|---|---|---|
| [CLAUDE.md](../CLAUDE.md) | Reglas, stack, enlaces | "Estado actual" de ~90 líneas, pendientes de aprobación, conteos de pruebas, comandos |
| [README.md](../README.md) | Qué es y cómo empezar | Tabla de módulos y equipo, reglas de oro |
| [CONTRIBUTING.md](../CONTRIBUTING.md) | Cómo trabajamos | Tabla de propiedad de módulos (§2) |
| [PLAN_DE_IMPLEMENTACION.md](PLAN_DE_IMPLEMENTACION.md) | Cuándo (sprints) | Decisiones D1–D12 (§3), avance entre paréntesis dentro de la tabla de sprints (§4) |
| [Reparto.md](Reparto.md) | Quién (historias F0–F5) | Dueños de módulo otra vez |
| [TRAZABILIDAD.md](TRAZABILIDAD.md) | Qué está hecho y dónde | Bitácora de 30 líneas en la cabecera, conteos de pruebas, tabla de decisiones y ADR (§5) |
| [TODOS.md](TODOS.md) | Qué quedó pendiente y por qué | "Estado y lo que sigue", pendientes por persona, guía para compilar y probar, ~400 líneas de Completed |
| [ARCHITECTURE.md](architecture/ARCHITECTURE.md) | Capas y flujos | Riesgos y pendientes (§1.6) que se solapan con el plan §3 |
| [API_CONTRACTS.md](architecture/API_CONTRACTS.md) | Contratos | Dueños de los datos (§7) |
| [ESTANDAR_DE_DISENO.md](ESTANDAR_DE_DISENO.md) | Tokens y componentes | Enmiendas E-01 a E-06 al final |
| `adr/` | Una decisión por archivo | — (falta el índice) |

Los propios documentos declaran su papel: TODOS dice "TRAZABILIDAD dice qué, el plan dice cuándo, Reparto dice quién; este archivo dice qué quedó pendiente". La regla es buena; lo que falla es que el **estado** no tiene un dueño en esa lista y por eso termina en todos.

---

## 3. Hallazgos

### A. El estado del proyecto vive en cinco lugares

1. **Cinco resúmenes del mismo estado:**
   - CLAUDE.md, "Estado actual" (la parte más larga del archivo);
   - TODOS.md, "Estado y lo que sigue (2026-12-04)";
   - TRAZABILIDAD.md, la bitácora en la cabecera (una entrada por rama desde el 2026-11-22) y la línea "Verificación al…";
   - PLAN §4, las notas entre paréntesis y en cursiva dentro de la tabla de sprints;
   - el commit `docs: cierre del MVP…`, que repite lo mismo en los tres anteriores.
2. **CLAUDE.md se contradice a sí mismo.** Arriba dice que `feature/mvp-cierre` ya tiene la foto del reporte y la capa de aprobados. Más abajo, en "Brechas", dice: *"Faltan la foto en la app y la capa de aprobados en el mapa"*.
3. **Conteos de pruebas:** se citan 18 veces con 10 valores distintos (309, 366, 381, 395, 410, 413, 445, 471, 504…). Cada uno era correcto en su fecha, pero no hay un lugar que diga cuál es el actual.
4. **TRAZABILIDAD mezcla bitácora y matriz.** La cabecera crece con cada rama y la línea de verificación acumula cinco fechas en un solo párrafo. Eso es historial de git, no trazabilidad.

### B. Tres listas de "pendientes de aprobación" y ninguna completa

| Qué falta aprobar | CLAUDE.md | TODOS "Los tres" | Estado en el propio archivo |
|---|---|---|---|
| ADR-0009, 0011–0013, 0015–0025 | ✅ | ✅ | Propuesta |
| ADR-0028, 0029, 0030 | ✅ | ✅ | Propuesta |
| ADR-0031, 0032 (alertas) | ❌ | Solo en la sección de Alberto | Propuesta |
| ADR-0033, 0034, 0035 | ❌ | ✅ | Propuesta |
| Enmienda E-01 | ✅ | ✅ | propuesta |
| Enmienda E-03 | ✅ | ✅ | propuesta |
| Enmiendas E-04 y E-05 (refinamiento de UI) | ❌ | ❌ | propuesta |
| Enmienda E-06 (fotos) | ❌ | ✅ | propuesta |

Además, la tabla de TRAZABILIDAD §5 no tiene filas para ADR-0030, ADR-0034 ni ADR-0035.

### C. Las decisiones D1–D12 están en cuatro lugares y algunas quedaron viejas

- **Dónde están:** PLAN §3 (fuente), TRAZABILIDAD §5 (con su estado en el código), ARCHITECTURE §1.6 (riesgos que repiten D5 y D7) y CLAUDE.md (D6, D11 y D12 en prosa).
- **Valores desactualizados:**
  - **D2** (plan §3): dice "Inicio · Mapa · [Escanear] · **Jugar** · Perfil". CLAUDE.md ya da por decidido Retos. Pero E-03, que hace el cambio en el estándar, sigue como *propuesta*, y por eso ESTANDAR §8.2 y ARCHITECTURE §2.3 también dicen "Jugar". Hay que decidir si E-03 está aceptada.
  - **D4** (plan §3): *"para lecciones y fichas largas que leen niños… niños de 8 a 10 años"*.
  - **D11** (TRAZABILIDAD §5): dice "Juegos actuales congelados ⏳". ADR-0028 ya está implementada y en `main`.
  - **ADR-0006** (TRAZABILIDAD §5): dice "🟡 Falta `POST /events`", que existe desde ADR-0022.
  - **ARCHITECTURE §1.6:** dice que las alertas de crecida (RF-10) están "diseñadas, pero no implementadas en v1". Están en `main` desde #29. También habla de "aulas masivas".

### D. ADR sin índice, con un duplicado y huecos sin explicar

1. **No hay `docs/adr/README.md`.** Para saber qué ADR está aceptada hay que abrir los 34 archivos. De los 34 archivos, el grupo aceptó 10 (0001–0008, 0026 y 0027), Josué aceptó 1 (0019) y 23 siguen como propuesta.
2. **Archivo duplicado:** `0024-reportes-en-el-servidor-con-envio-sin-conexion.md` y `0025-reportes-en-el-servidor-con-envio-sin-conexion.md` son idénticos salvo el título. La cabecera de TRAZABILIDAD (2026-11-23) dice que el ADR "pasó a 0025 (había dos ADR-0024)", pero el archivo viejo nunca se borró. Siguen existiendo dos archivos con el número 0024.
3. **Huecos con explicaciones distintas:**
   - **0010:** CLAUDE.md dice "queda sin usar"; TRAZABILIDAD §5 dice "reservada para D3". D3 se descartó, así que el número ya no tiene uso.
   - **0014:** se cita en ADR-0019, TRAZABILIDAD §5, TODOS ("La cirugía de los documentos de contenido y ADR-0014") y `docs/designs/`, pero el archivo no existe.

### E. Los dueños de los módulos están en cinco tablas que no coinciden

Las tablas están en README, CONTRIBUTING §2, Reparto, API_CONTRACTS §7 y en el encabezado de CLAUDE.md.

- **`reports` tiene dos dueños:**
  - CONTRIBUTING §2 pone `reports` (app) bajo **Cody**, y CLAUDE.md dice "Revisa Cody" para la foto.
  - API_CONTRACTS §7 pone los datos de `reports` bajo **Alberto**, y ADR-0025 dice que los contratos de reportes "son de Alberto".
- **Sin dueño en CONTRIBUTING §2:** las features `admin` y `home`.
- **Desactualizado:** README y Reparto todavía describen el módulo de Alberto como "avatar, puntos, insignias, **ranking**". El ranking quedó fuera de Perfil por D12.

### F. Comandos y configuración en siete lugares

| Lugar | Qué tiene |
|---|---|
| CLAUDE.md, "Comandos" | Todos los comandos |
| README.md, "Empezar" | Primeros pasos |
| `guardianes_del_rio/README.md` | Configurar, correr y probar la app |
| `guardianes_del_rio/CLAUDE.md` y `backend/CLAUDE.md` | Comandos de cada parte |
| `.claude/README.md` | Modo autónomo |
| TODOS.md, "Para compilar y probar" | `adb reverse`, por qué no sirve `127.0.0.1`, cómo crear el primer `admin` |

La sección de TODOS no es un pendiente: es una **guía de operación** que se perdió dentro del backlog. Es justo lo que alguien busca cuando conecta un teléfono por primera vez, y no está en ningún README.

### G. Quedan restos del enfoque infantil (ADR-0026)

ADR-0026 y la enmienda E-02 dejaron el público en "jóvenes y público general". Estos textos no se actualizaron:

- [README.md](../README.md) línea 3: *"para que niños y jóvenes conozcan…"*.
- [ARCHITECTURE.md](architecture/ARCHITECTURE.md) §1.1: *"App educativa para niños/jóvenes"*.
- [TESTING_DEPLOYMENT.md](architecture/TESTING_DEPLOYMENT.md) §1: *"sesiones con niños y docentes"*.
- PLAN: D4, la tabla original de sprints ("Primera prueba con niños", "ranking del aula") y el criterio de salida del Sprint 2 ("un niño entra como invitado…").
- TRAZABILIDAD §6 todavía se titula **"Checklist infantil"**, aunque E-02 lo renombró "checklist de accesibilidad".
- ESTANDAR §8.5 usa "Ya tengo cuenta escolar" como ejemplo; la cuenta escolar ya no existe.

### H. El material fuente y el trabajo de rama se mezclan con lo normativo

1. **Fuentes junto a las normas.** En `docs/` conviven los documentos que mandan (plan, estándar, TRAZABILIDAD) con material de entrada que no se edita:
   - `PERIÓDICO GENERAL TALLER URBANO ARQUITECTÓNICO (2).md`: 2.397 líneas de OCR. Su nombre tiene espacios, tildes y "(2)", y rompe los comandos de shell (`wc` falló al listarlo).
   - `transcripci_n_de_notas_completas.md`: el nombre está mal codificado, y TODOS dice que todavía nombra a una persona menor.
   - `estructura_de_la_app.md`: su propia nota aclara que es material fuente y que la navegación la define el estándar.
   - `requerimientos_app_guardianes_del_rio.md`: fechado el 13 de octubre. Sus cambios se anotan dentro de cada RF y en TRAZABILIDAD §7.
2. **`docs/designs/` no está en git ni en PROJECT_STRUCTURE.** Su propia revisión (R1) recomienda eliminar la carpeta y llevar el contenido a ADR-0014.
3. **`docs/ui-refinamiento/`:** 4 archivos de una sola rama (#30), ya integrada. Están bien agrupados, pero no hay un criterio para archivarlos una vez cerrados.
4. **TRAZABILIDAD §7:** 64 desviaciones en una sola tabla, y varias se reemplazan entre sí (la 40 por la 54). Se lee como bitácora y no como lista de lo vigente.
5. **TODOS.md:** 922 líneas, de las que unas 400 son "Completed". Lo cerrado ya queda en TRAZABILIDAD y en git.
6. **READMEs de features:** tienen uno `admin`, `games`, `gamification`, `learning`, `missions`, `notifications`, `reports` y `water_quality`. **No tienen** `auth`, `home`, `map`, `profile` ni `rivers`.
7. **La lista de tipos de evento** está en API_CONTRACTS §3, el plan, TRAZABILIDAD, TODOS, CLAUDE.md, el README de `water_quality` y ADR-0027. Esto ya figura en TODOS ("Que los documentos citen el esquema en vez de repetir la lista de tipos").

---

## 4. Propuesta: un solo lugar para cada dato

La idea es completar la regla que ya enuncia TODOS. Cada tipo de dato tiene **un solo hogar**, y los demás documentos enlazan a él sin copiarlo.

| Dato | Hogar único | Los demás documentos… |
|---|---|---|
| Estado actual (qué hay en `main` y en cada rama) | **TRAZABILIDAD**, una sección "Estado" corta al principio (no una bitácora) | CLAUDE.md lo resume en 5–10 líneas y enlaza; TODOS y el plan no lo repiten |
| Conteo de pruebas | TRAZABILIDAD "Estado", **solo el último** | Nadie más lo cita; los anteriores quedan en git |
| Qué falta aprobar | **TODOS, "Los tres"**, generado a partir del índice de ADR y enmiendas | CLAUDE.md enlaza |
| Decisiones D1–D12 | **PLAN §3** | TRAZABILIDAD §5 solo pone el estado en el código; ARCHITECTURE §1.6 se queda con los riesgos técnicos |
| ADR: lista y estado | **`docs/adr/README.md`** (nuevo): número, título, estado, fecha y qué ADR la reemplaza | TRAZABILIDAD §5 enlaza en vez de listarlas |
| Dueños de módulos y datos | **CONTRIBUTING §2** (ya alimenta `CODEOWNERS`) | README, Reparto y API_CONTRACTS §7 enlazan |
| Comandos y puesta en marcha | **`guardianes_del_rio/README.md`** y un `backend/README.md` | CLAUDE.md conserva un bloque corto; la guía de TODOS se muda a esos README |
| Lo cerrado | git y TRAZABILIDAD | TODOS borra "Completed" |
| Material fuente | **`docs/fuentes/`** (nuevo), con nombres sin espacios | Se enlaza desde requerimientos y desde `firebase/seeds/README.md` |
| Trabajo de una rama ya integrada | **`docs/archivo/<rama>/`** | — |

---

## 5. Pasos sugeridos, del más barato al más caro

**Correcciones (minutos, sin discusión):**

1. Borrar `adr/0024-reportes-en-el-servidor-con-envio-sin-conexion.md`, el duplicado de 0025.
2. Quitar la línea de "Brechas" de CLAUDE.md que dice que faltan la foto y la capa de aprobados.
3. Completar la lista de pendientes de aprobación con ADR-0031 a 0035 y E-04 a E-06, y sumar a TRAZABILIDAD §5 las filas de ADR-0030, 0034 y 0035.
4. Corregir en TRAZABILIDAD §5 las filas de D11 y ADR-0006.
5. Unificar qué pasa con 0010 ("sin usar") y anotar que 0014 está reservada para la cirugía de contenido.

**Reorganización ligera (una tarde):**

6. Crear `docs/adr/README.md` con la tabla de estados.
7. Llevar el "Estado actual" de CLAUDE.md y la bitácora de TRAZABILIDAD a una sola sección "Estado" en TRAZABILIDAD, y dejar en CLAUDE.md un resumen corto con el enlace.
8. Mudar "Para compilar y probar" de TODOS a `guardianes_del_rio/README.md`.
9. Quitar los restos del enfoque infantil (sección G) y renombrar TRAZABILIDAD §6.

**Necesitan acuerdo de los tres:**

10. Decidir quién es el dueño de `reports` y quién es el de `admin` y `home`, y dejarlo en CONTRIBUTING §2.
11. Decidir si E-03 (Retos) se acepta. Si se acepta, corregir D2, ESTANDAR §8.2 y ARCHITECTURE §2.3.
12. Mover el material fuente a `docs/fuentes/` y renombrar el periódico y la transcripción. Ningún script ni seed cita esas rutas; solo TODOS las nombra.
13. Archivar `docs/ui-refinamiento/` y resolver `docs/designs/` (ADR-0014 o borrarla).
14. Escribir los README de `auth`, `home`, `map`, `profile` y `rivers`.
15. Vaciar "Completed" de TODOS.
