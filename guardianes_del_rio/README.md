# guardianes_del_rio — App Flutter

App móvil de Guardianes del Río (Android prioritario e iOS; web solo para desarrollo). Visión general del proyecto en el [README del repositorio](../README.md).

## Configurar (una vez)

Las claves no están en el repositorio ([ADR-0013](../docs/adr/0013-configuracion-del-cliente-en-env.md)):

1. `cp .env.example .env` y completa los valores (Firebase Console → `guardianes-del-rio-dev` → Configuración del proyecto → Tus apps, o pídelos al equipo por un canal privado).
2. Descarga `google-services.json` de la app Android en esa misma pantalla y ponlo en `android/app/` (el plugin de Gradle lo necesita).
3. Genera la clase `Env` desde `.env`:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # repetir cada vez que cambie .env
```

`.env`, `lib/core/config/env.g.dart` y `android/app/google-services.json` están en `.gitignore`: nunca se commitean. Si `flutter analyze` dice que falta `env.g.dart`, falta el paso 3.

## Correr

```bash
flutter run                     # Android físico por USB (validar rendimiento, permisos y gestos)
flutter run -d chrome           # Iterar UI rápido; sin config web de Firebase usa los fakes
```

- Claves y tokens (Firebase, `MAPBOX_TOKEN`): en `.env`, leídos con `envied` (`lib/core/config/env.dart`).
- Parámetros de compilación (`FLAVOR`, `API_BASE_URL`): `--dart-define`, con valores por defecto (`lib/core/config/app_config.dart`).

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
