# assets/ — Recursos estáticos de la app

Solo recursos **empaquetados con la app**: identidad visual y contenido que no cambia sin release. Las fotos de los ríos son de este tipo: viajan con el contenido de `assets/content/rivers.json`, que tampoco está en Firestore (ADR-0033). El contenido editorial que se administre sin publicar una versión nueva (flora/fauna, insignias) iría por URL en Firestore/Cloudinary (ADR-0008).

| Carpeta | Contenido | Convención de nombre |
|---|---|---|
| `logos/` | Logo de Guardianes del Río y variantes (claro/oscuro, horizontal, isotipo) | `logo_<variante>.png` / `.svg` |
| `icons/` | Íconos propios de la UI que no cubre Material (mascotas, categorías de reporte, avatares) | `ic_<nombre>.png` / `.svg` |
| `images/` | Ilustraciones e imágenes de pantallas (onboarding, estados vacíos, fondos) | `img_<pantalla>_<nombre>.png` |

Reglas:
- Nombres en minúsculas con guion bajo; sin espacios ni tildes.
- Optimizar antes de commitear (la app debe correr en gama básica, RNF-03): PNG comprimido o SVG; WebP para fotos.
- **Fotos de los ríos** (ADR-0033): `images/img_rio_<riverId>_<n>.webp`, cada una con su entrada en `firebase/seeds/app/rivers.json` (autor, licencia y fuente). Solo licencias CC0, CC BY o CC BY-SA, sin personas identificables, con el lado largo de 1440 px como máximo, sin EXIF y de ≤ 350 KB. `export_app_content.py --check` lo valida.
- Las tres carpetas ya están declaradas en `pubspec.yaml` (sección `flutter.assets`); al crear una subcarpeta nueva hay que agregarla ahí también (Flutter no incluye subdirectorios recursivamente).
- El ícono del launcher y el splash NO viven aquí: se generan en `android/`/`ios/` (en F5.3 con `flutter_launcher_icons`).
