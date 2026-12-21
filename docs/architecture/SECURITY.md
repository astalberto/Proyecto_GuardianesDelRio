# SECURITY.md — Seguridad y privacidad

> Entregable 6. La app es para jóvenes y público general ([ADR-0026](../adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md)); como incluye a adolescentes de 13 a 17, que son menores para la LOPDP, la seguridad y la minimización de datos son requisitos de diseño, no un añadido. Principio rector: **ocultar algo en la interfaz no lo protege; todo se protege en servidor (reglas Firestore + API)**.

## 1. Autenticación

- **Firebase Authentication**: email/contraseña, Google y **anónimo** (modo invitado, RF-01).
- La sesión persiste con el manejo de tokens del SDK (refresh automático); no se almacenan contraseñas ni tokens manualmente.
- El modo invitado puede explorar contenido y jugar; para ranking, misiones con recompensa y reportes no anónimos se pide crear cuenta (linking de la cuenta anónima, conserva el progreso).
- La API verifica el **ID token** en cada request con Admin SDK (firma, expiración, revocación) y deriva `uid` + rol. Nunca se confía en un `uid` enviado en el body. Con el emulador de Auth no se comprueba la revocación, que el emulador no admite.
- *Propuesta (ADR-0023):* un invitado (cuenta anónima) no puede pedir firmas para subir fotos, y las subidas están apagadas por defecto (`PHOTO_UPLOADS_ENABLED`).
- *Propuesta (ADR-0026):* cuentas por correo (con verificación) o Google. Un invitado solo lee contenido: `POST /events`, `POST /progress/refresh`, `POST /reports/new`, `/me` y la firma de fotos le responden 403 `account_required`. Reportar y pedir la firma de fotos exigen además el correo verificado (claim `email_verified`; si no, 403 `email_not_verified`). Lo aplican las dependencias `account_user` y `verified_user` de `backend/app/auth/firebase_auth.py`; la app solo lo explica (`AccountGate`). Un token de una cuenta ya eliminada es 401.

## 2. Autorización y roles

- Roles *(desde ADR-0029)*: `user` (por defecto) y `admin`, almacenados como **custom claims** (fuente de verdad). La copia en `users/{uid}.role` es solo informativa para UI: decide si la app muestra el panel de administración, pero cada ruta `/admin` vuelve a comprobar el claim del token (403 `forbidden`). Se quitaron `child`, `teacher` y `parent` (ADR-0026) y `moderator` (ADR-0029); un token que todavía diga `moderator` no entra a `/admin`.
- Un admin ve el `uid` de los reportes y borra reportes y cuentas (ADR-0029). Nunca ve el correo: `GET /admin/users` devuelve solo alias, rol, proveedor y fecha.
- Asignación: solo vía `POST /admin/users/{uid}/role` por un admin.
- *(Fuera de la v1 desde ADR-0026: la vinculación docente/familia de F4.3.)*

## 3. Reglas de Firestore (esqueleto normativo)

Deny-by-default; la matriz completa está en [API_CONTRACTS.md §6](API_CONTRACTS.md). Esqueleto de `firebase/firestore.rules`:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{db}/documents {
    // deny-by-default: sin match, no hay acceso

    function signedIn() { return request.auth != null; }
    function isSelf(uid) { return signedIn() && request.auth.uid == uid; }
    function role() { return signedIn() ? request.auth.token.get('role', 'user') : ''; }

    // Contenido publicado: lectura pública autenticada, escritura solo backend (Admin SDK bypasea)
    match /rivers/{r} { allow read: if signedIn() && resource.data.published == true; allow write: if false;
      match /sectors/{s} { allow read: if signedIn(); allow write: if false; } }
    match /lessons/{l} { allow read: if signedIn(); allow write: if false;
      match /questions/{q} { allow read: if signedIn(); allow write: if false; } }
    // ... species, games, missions, badges, water_quality, rankings: read signedIn, write false

    // Perfil (ADR-0026): solo el propio lo lee; lo crean, editan (alias validado)
    // y borran POST/PATCH/DELETE /me, nunca el cliente.
    match /users/{uid} {
      allow read: if isSelf(uid);
      allow write: if false;
    }

    // Estado derivado: solo lectura propia (docente: su aula vía claim classroomIds)
    match /user_points/{uid}  { allow read: if isSelf(uid); allow write: if false; }
    match /progress/{uid}     { allow read: if isSelf(uid); allow write: if false;
      match /items/{i}        { allow read: if isSelf(uid); allow write: if false; } }
    match /user_badges/{uid}/badges/{b} { allow read: if isSelf(uid); allow write: if false; }

    // Eventos: nadie desde el cliente
    match /progress_events/{e} { allow read, write: if false; }

    // Reportes: solo los propios (ADR-0025, ya en firestore.rules con sus tests).
    // Los aprobados NO se abren aquí: el documento trae el uid (regla 7); la capa
    // del mapa leerá un modelo público sin uid.
    match /reports/{id} {
      allow read: if signedIn() && resource.data.uid == request.auth.uid;
      allow write: if false;  // se crean (POST /reports/new) y moderan vía API
    }

    match /notifications/{uid}/items/{n} {
      allow read: if isSelf(uid);
      allow update: if isSelf(uid)
        && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['read']);
      allow create, delete: if false;
    }

    // Propuesta (ADR-0031): alertas de crecida sin datos personales; las lee
    // cualquiera con sesión (invitado incluido) y solo las crea el backend.
    // config/flood_watch cae en el deny por defecto.
    match /alerts/{alertId} {
      allow read: if signedIn();
      allow write: if false;
    }

    // Propuesta (ADR-0035): la capa del mapa. Copia de los reportes approved y
    // resolved sin uid, descripción ni foto; solo la escribe el backend.
    match /publicReports/{publicId} {
      allow read: if signedIn();
      allow write: if false;
    }

    // Propuesta (ADR-0039): caudal estimado de cada tramo, sin datos
    // personales; lo guarda la vigilancia de crecidas.
    match /riverFlows/{reachId} {
      allow read: if signedIn();
      allow write: if false;
    }
  }
}
```

Las reglas se **prueban** con el Emulator Suite (tests de reglas en CI, ver TESTING_DEPLOYMENT.md) y se despliegan solo desde `main` con `firebase deploy --only firestore:rules`.

## 4. Privacidad y datos de adolescentes (minimización de datos)

- **No se recolecta en Firestore**: nombre legal, fecha de nacimiento, rango de edad, dirección, teléfono ni geolocalización continua. El correo vive solo en Firebase Auth (para entrar y verificar) y nunca se copia a `users/{uid}` ni a nada que vean otros (ADR-0026).
- **Alias regulado**: lo valida la API (`PATCH /me`): de 3 a 20 caracteres, sin correos, teléfonos ni URLs y contra una lista de palabras bloqueadas.
- **Geolocalización**: solo on-demand (centrar mapa, adjuntar a un reporte) y con consentimiento explícito del sistema operativo + explicación en lenguaje claro. Los reportes pueden ser anónimos (RNF-07).
- **Fotos** *(ADR-0023, encendidas en el MVP)*: solo en reportes; se instruye no fotografiar personas. **La foto solo la ve la moderación** en el panel de admin: nunca se publica ni va a `publicReports`. La app la achica (1600 px) y la copia en el teléfono solo hasta enviarla. Borrar el reporte borra su foto, y "Eliminar mi cuenta" borra `reports/{uid}/` en Cloudinary antes que los datos.
- **Ranking** (D12, solo si se decide necesario): solo `alias` + `avatarId` + puntos (F3.3). El documento agregado jamás contiene `uid` ni permite correlacionar con `users` (que no es legible por terceros).
- **Marco legal**: LOPDP de Ecuador (Ley Orgánica de Protección de Datos Personales, 2021) — base de licitud, derechos ARCO (acceso/rectificación/cancelación: "Eliminar mi cuenta" llama a `DELETE /me`, que borra las fotos de Cloudinary, `users/{uid}`, `progress/{uid}`, sus `events`, sus `reports` y sus copias en `publicReports`, y después el usuario de Auth; ADR-0026, ADR-0023 y ADR-0035). Sin anuncios ni tracking de terceros; la ficha de Google Play declara público de 13 años o más y liga la política de privacidad (F5.3).

## 5. Integridad del juego (anti-trampa)

- Los puntos, niveles, insignias, progreso y ranking **solo** los escribe el backend (reglas: `write: if false`). Un cliente modificado no puede otorgarse nada.
- Idempotencia por ID determinista + transacción: el replay de eventos no duplica puntos (detalle en ARCHITECTURE.md §3).
- El backend **valida** las respuestas crudas de las trivias contra la lección (API_CONTRACTS §3.4) y descarta lo que no validó: nunca acepta un "score" del cliente. Todavía no calcula el puntaje, porque los puntos son fijos por tipo (D6). Para minijuegos aplica la `pointsRule` del servidor con topes por día.
- Limitación aceptada en v1: `correctIndex` de las preguntas es legible por el cliente (necesario para feedback inmediato offline, RNF-02). Mitigaciones: topes diarios de puntos por tipo de evento, 1 intento puntuable por día, y es una app educativa — el incentivo de trampa es bajo. Si se vuelve problema: endpoint de corrección server-side para modo online (registrado como deuda en ADR-0006).
- Rate limiting básico en la API (por uid/IP) contra abuso.

## 6. Protección de credenciales y secretos

| Secreto | Dónde vive | Dónde NUNCA |
|---|---|---|
| Service account de Firebase (Admin SDK) | Variable `FIREBASE_SERVICE_ACCOUNT` de Render, con el JSON completo (ADR-0043) / secret de GitHub Actions / en una computadora, un archivo fuera del repo | Repo, imagen Docker, app |
| Token de Mapbox | `.env` local o secret de CI, leído con `envied` ([ADR-0013](../adr/0013-configuracion-del-cliente-en-env.md)); restricción por aplicación en el dashboard de Mapbox | Hardcodeado en código commiteado |
| API secret de Cloudinary (el nombre de la nube y la *key* no son secretos: viajan a la app en cada subida firmada) | Solo backend (env var); el cliente sube con **firmas de un solo uso** emitidas por la API (ADR-0023) | Repo y app |
| `PUSH_TOPIC_SECRET` (ADR-0034) | Env var del backend (`.env` local o Render) | Repo y app |
| `X-Cron-Key` (cron de notificaciones) | Secret de GitHub Actions + env var `CRON_KEY` del backend. Sin ella, `POST /notify/*` responde 503 | Repo |
| Service account para el cron de crecidas (ADR-0031) | Secret `FIREBASE_SERVICE_ACCOUNT_DEV` de GitHub Actions; el workflow lo escribe en `$RUNNER_TEMP` y lo borra al terminar | Repo, logs |
| Claves de API de Firebase del cliente (`google-services.json`, valores de `firebase_options_dev.dart`) | `.env` local y `google-services.json`, armado desde `.env` (ADR-0043); en CI, desde GitHub Secrets. La app las lee con `envied`, ofuscadas ([ADR-0013](../adr/0013-configuracion-del-cliente-en-env.md)). Cada clave, restringida en Google Cloud a su app y a las APIs de Firebase | Repo. *(Cambio del 2026-11-17: antes se commiteaban las de `dev`. Siguen en el historial de git, así que hay que restringirlas o rotarlas.)* |

`.gitignore` incluye `.env` (con la excepción de la plantilla `.env.example`), `env.g.dart`, `google-services.json`, `GoogleService-Info.plist`, `*.serviceaccount.json`. Prohibido commitear secretos: si ocurre, se rota la credencial (no basta borrar el commit). Ofuscar una clave en la app solo la hace más difícil de leer: la protección real son las restricciones de la clave y las reglas.

## 7. Validación en servidor de operaciones críticas

Toda operación de esta lista pasa por la API con token verificado y validación completa (existencia, pertenencia, estado, rol): envío de eventos, creación/moderación de reportes, asignación de roles, carga de contenido, refresco de calidad del agua, envío de notificaciones. La interfaz puede deshabilitar botones por rol, pero eso es UX, no seguridad.

## 8. Datos de sensores / API externa

- El backend trata la API externa como **entrada no confiable**: valida rangos (`index` 0–100, fechas no futuras), timeouts y fallback a último valor cacheado.
- Todo dato mostrado lleva `source` (`official`/`estimated`/`editorial`) visible en la UI (observación §6.3 de requerimientos) para no presentar como oficial lo que no lo es.
- Las credenciales del proveedor (si las hay) viven solo en el backend.
- *(ADR-0031)* El pronóstico de caudal de GEOGLOWS no pide clave. `GeoglowsClient` valida fechas con zona, caudales finitos entre 0 y 100 000 y unidades `cms`, con timeout. Un dato inválido nunca produce una alerta. La app dice que es un pronóstico de un modelo, no una medición ni una alerta oficial, y remite al ECU 911.
- *(ADR-0039)* Eco-Datos muestra ese mismo caudal con la etiqueta "Estimado", su fuente y cuándo se consultó; con más de 12 horas, avisa que está atrasado. En el modo local la app hace la petición desde el teléfono: sin clave, sin ningún dato de la persona y con la misma validación (`GeoglowsDataSource`).
- *(ADR-0031)* Las alertas van por un tema de FCM (`flood-alerts`): no se guarda ningún token ni identificador del teléfono.
- *(ADR-0037, propuesta)* La zona de los avisos (`flood-alerts-sur`, `-centro` o `-norte`) la elige la persona; no se usa su ubicación. El backend no la guarda; FCM sabe a qué tema está suscrito el token del teléfono, sin `uid` ni cuenta.
- *(ADR-0034)* El aviso de cambio de estado de un reporte va al tema opaco de la cuenta: `acct-` + HMAC-SHA256(`PUSH_TOPIC_SECRET`, uid). Sin el secret no se puede adivinar el tema de otra cuenta a partir de su uid. No se guarda: lo devuelve `POST /me` solo a su dueño. El mensaje no lleva la descripción del reporte. `PUSH_TOPIC_SECRET` es un secreto más (§6).
- *(ADR-0032)* El feed CAP del INAMHI es XML de afuera. `InamhiCapClient` rechaza DTD y entidades (XXE, expansión de entidades), corta los documentos de más de 512 KB, no sigue redirecciones y solo pide los enlaces https de la misma carpeta del feed (sin `..`). Valida el CAP 1.2: identificador, fechas con zona, severidad, coordenadas y largo de los textos. El enlace al PDF se guarda solo si es https. La firma XML de los mensajes no se verifica (TODOS). En la app, cada alerta dice si es «Oficial · INAMHI» o «Pronóstico».

## 9. Moderación de contenido de usuarios

Único contenido generado por usuarios en v1: reportes (foto + texto) y alias. Flujo: nada es público sin pasar por `approved` (RF-07); filtro de palabras para alias y descripciones; modera un `admin` (ADR-0029); auditoría con `moderatedBy`/`moderatedAt`. *(ADR-0034)* El `history` que lee el autor no guarda quién moderó. *(ADR-0035)* Lo aprobado llega al mapa como `publicReports` (categoría, sector, estado y fecha), con un `publicId` al azar que no se deriva del uid.
