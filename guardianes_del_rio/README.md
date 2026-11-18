# guardianes_del_rio — App Flutter

App móvil de Guardianes del Río (Android prioritario e iOS; web solo para desarrollo). Visión general del proyecto en el [README del repositorio](../README.md).

## Correr

```bash
flutter pub get
flutter run                     # Android físico por USB (validar rendimiento, permisos y gestos)
flutter run -d chrome           # Iterar UI rápido; sin config web de Firebase usa los fakes
```

Variables con `--dart-define`: `FLAVOR` (`dev` por defecto), `API_BASE_URL` y `MAPBOX_TOKEN`; ver `lib/core/config/app_config.dart`. Nunca se commitean secretos.

## Probar

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

- Los tests de pantallas montan la app con `test/helpers/pump_app.dart`: 360 de ancho, texto al 130 %, fakes sin retardo y sin reintentos.
- `test/` es espejo de `lib/`: cada `_test.dart` vive en la misma ruta relativa que el código que prueba.

## Cómo está organizada

- `lib/core/`: lo compartido (errores, navegación, widgets, eventos de progreso); ver [lib/core/README.md](lib/core/README.md).
- `lib/features/<feature>/`: un módulo vertical por dueño, con `domain/`, `data/`, `presentation/` y su `<feature>_providers.dart` (ADR-0012).
- Reglas y estructura: [docs/architecture/PROJECT_STRUCTURE.md](../docs/architecture/PROJECT_STRUCTURE.md). Estado de cada historia: [docs/TRAZABILIDAD.md](../docs/TRAZABILIDAD.md).
