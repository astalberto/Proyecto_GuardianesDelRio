# guardianes_del_rio — App Flutter

App móvil de Guardianes del Río (Android prioritario e iOS; web solo para desarrollo). Visión general del proyecto en el [README del repositorio](../README.md).

## Configurar (una vez)

Las claves no están en el repositorio ([ADR-0013](../docs/adr/0013-configuracion-del-cliente-en-env.md)):

1. `cp .env.example .env` y completa los valores (Firebase Console → `guardianes-del-rio-dev` → Configuración del proyecto → Tus apps, o pídelos al equipo por un canal privado).
2. `dart tool/google_services.dart`: arma `android/app/google-services.json` con las claves de `.env`, sin mostrarlas (el plugin de Gradle lo necesita). Repítelo si cambia `.env`.
3. Genera la clase `Env` desde `.env`:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # repetir cada vez que cambie .env
```

`.env`, `lib/core/config/env.g.dart` y `android/app/google-services.json` están en `.gitignore`: nunca se commitean. Si `flutter analyze` dice que falta `env.g.dart`, falta el paso 3.

- Va en `guardianes_del_rio/.env`, no en el de la raíz.
- `google-services.json` hace falta aunque Dart lea las claves de `.env`: el plugin de Gradle lo sigue exigiendo.
- **Si la app no entra y el log dice `API key expired`:** tus claves son anteriores a la rotación del 2026-11-23. Pide el `.env` actual al equipo y repite los pasos 2 y 3. No descargues `google-services.json` de la consola: el que entrega trae la clave vencida (comprobado el 2026-12-21). Los dos archivos tienen que llevar la misma clave de Android; si no coinciden, Firebase no arranca (`duplicate-app`).
- `MAPBOX_TOKEN` es el token público tal cual, `pk.<carga>.<firma>`. Mal copiado, Mapbox responde 403 y la app cae al mapa esquemático.
- `google_sign_in` lee `GOOGLE_SERVER_CLIENT_ID` (opcional) de `.env`: después de agregarlo, otra vez `build_runner`.
- Después de tocar `firebase/seeds/`, regenera el contenido empaquetado con `python backend/scripts/export_app_content.py` (desde la raíz).

## Correr

```bash
flutter run                     # Android físico por USB (validar rendimiento, permisos y gestos)
flutter run -d chrome           # Iterar UI rápido; sin config web de Firebase usa los fakes
```

- Claves y tokens (Firebase, `MAPBOX_TOKEN`): en `.env`, leídos con `envied` (`lib/core/config/env.dart`).
- Parámetros de compilación (`FLAVOR`, `API_BASE_URL`): `--dart-define`, con valores por defecto (`lib/core/config/app_config.dart`).

## Probar en un teléfono por USB

El backend corre en la computadora (todavía no está en Render) y el teléfono llega a él con `adb reverse`. El backend se arranca con `uvicorn app.main:app --reload` desde `backend/`, no con `fastapi dev`.

**Contra los emuladores de Firebase:**

```bash
adb reverse tcp:8000 tcp:8000 && adb reverse tcp:8080 tcp:8080 && adb reverse tcp:9099 tcp:9099
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000 --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.2
```

No sirven `127.0.0.1` ni `localhost` como `FIREBASE_EMULATOR_HOST`: el plugin de Firebase en Android los cambia por `10.0.2.2`, que solo existe en el emulador de Android, y el inicio de sesión falla con `network-request-failed`.

**Contra `dev`:**

```bash
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000   # sin FIREBASE_EMULATOR_HOST
```

uvicorn corre con `GOOGLE_APPLICATION_CREDENTIALS` y `FIREBASE_PROJECT_ID=guardianes-del-rio-dev`, sin las variables de los emuladores.

**Primer `admin`:** su claim se pone a mano con el Admin SDK (`auth.set_custom_user_claims`). Desde ahí, los demás se asignan con `POST /admin/users/{uid}/role`.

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
