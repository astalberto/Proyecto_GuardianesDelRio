# ADR-0043: Poner en marcha Firebase `dev` y la API

- **Estado:** Propuesta (2026-12-21), en la rama `feature/core-firebase-dev-funcional`, sin aprobación todavía.
  - **Quién la revisa:**
    - Alberto: la sesión, la cuenta y las transacciones del progreso (`firestore_repo.py`);
    - Cody: `render.yaml` y el despliegue;
    - los tres: `core/`.
  - **Qué cambia de otras decisiones:** de dónde sale `google-services.json` (ADR-0013, punto 4). No cambia ningún contrato de la API ni de los repositorios.
- **Contexto:**
  - **El pedido:** que la app guarde de verdad las cuentas, el progreso y los reportes en Firebase.
  - El modo servidor (ADR-0020) ya estaba escrito, pero en `dev` solo se había usado para entrar con Google: la API no está desplegada, y sin API solo se lee, porque los datos de las personas los escribe el backend (regla 5).
  - **Lo que encontró el recorrido contra los emuladores:**
    - En Render no se puede subir un archivo de credenciales como en una computadora: la service account tiene que llegar por una variable.
    - En el plan gratuito la API se duerme a los 15 minutos y tarda cerca de un minuto en despertar. Quien se registraba en ese momento perdía el apodo que había elegido.
    - Varios eventos de la misma cuenta al mismo tiempo a veces fallaban: las transacciones chocaban, y los reintentos volvían a chocar entre sí.
    - Al convertir un invitado en cuenta no se pedía su resumen de progreso hasta reabrir la app.
    - Los correos de la cuenta no pedían el idioma español.
    - El `google-services.json` que entregan la consola y la CLI trae una clave vencida. Las claves de `.env` sí funcionan.
- **Decisión:**
  1. **La API se crea con `render.yaml`**, en la raíz del repositorio. Trae la configuración; Render genera `CRON_KEY` y `PUSH_TOPIC_SECRET`, y solo pregunta por la service account.
  2. **`FIREBASE_SERVICE_ACCOUNT`** lleva el JSON completo. Si está vacía, se usan las credenciales por defecto (`GOOGLE_APPLICATION_CREDENTIALS`), como hasta ahora. Un JSON mal pegado responde 503 `auth_not_configured`, sin mostrar su contenido.
  3. **La app despierta la API al abrirse** (`GET /healthz`), sin hacer esperar a nadie y solo en el modo servidor.
  4. **El apodo elegido se guarda en el teléfono** (`PendingAliasSource`, uno por cuenta) hasta que el servidor lo recibe. Se borra cuando llega, cuando el servidor lo rechaza, al cambiarlo y al eliminar la cuenta.
  5. **Las transacciones del progreso esperan un tiempo al azar entre intentos**, hasta 6 intentos.
  6. **El progreso se vuelve a pedir al vincular un invitado.**
  7. **Los correos de Firebase Auth se piden en español.**
  8. **`dart tool/google_services.dart` arma `google-services.json` desde `.env`**, sin mostrar los valores. Así los dos archivos llevan siempre la misma clave.
- **Alternativas descartadas:**
  - **Que la app escriba directo en Firestore:** no haría falta la API, pero cualquiera podría darse Gotas XP o publicar sin moderación (reglas 5 y 7).
  - **Más reintentos sin espera:** se midió, y una ronda llegó a 47 intentos y 93 segundos.
  - **Un cron que mantenga despierta la API:** gasta las horas gratuitas, y basta con despertarla al abrir la app.
  - **Un "Secret File" de Render** para la service account: obliga a cuidar una ruta además del secreto.
- **Consecuencias:**
  - El primer uso después de un rato sin nadie sigue siendo lento, pero no se pierde nada: los eventos y los reportes esperan en su cola, y el apodo también.
  - `PUSH_TOPIC_SECRET` no se debe cambiar: los teléfonos ya suscritos dejarían de recibir el aviso hasta volver a entrar.
  - Falta lo que solo puede hacer una persona con acceso a cada panel: TODOS, "Encender `dev` de punta a punta".
