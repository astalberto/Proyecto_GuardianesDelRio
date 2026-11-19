# ADR-0020: Sesión con Firebase Auth y modos local y servidor

- **Estado:** Propuesta (2026-11-19).
  - Cambia `SessionRepository`, un contrato compartido de `core/`, y la composición de la app, así que necesita la aprobación de los tres.
  - La forma salió de la revisión de ingeniería del plan (decisiones D2, D3 y D4).
- **Contexto:**
  - La app lee la sesión de forma síncrona en 12 lugares (`SessionRepository.currentUser`). Hasta ahora era un invitado local fijo (`LocalSessionRepository`).
  - Las reglas de Firestore exigen sesión para leer el contenido, y `POST /events` necesita un ID token.
  - API_CONTRACTS §2 ubica `AuthRepository` en `core/`, mientras PROJECT_STRUCTURE §2 lo ponía en `features/auth/data/`.
- **Decisión:**
  1. `SessionRepository` (`core/domain/repositories/`) es el único contrato de sesión. Sus miembros:
     - `status`: desconocido, sin sesión o con sesión.
     - `currentUser` y `watchSession()`.
     - `supportsEmailSignIn`, `signInAsGuest()`, `signInWithEmail()` y `signOut()`.
     - `hasSeenWelcome` y `markWelcomeSeen()`.

     Reemplaza al `AuthRepository` de API_CONTRACTS §2. `register` y `signInWithGoogle` quedan pendientes de D3.
  2. `FirebaseSessionRepository` (`core/data/firebase/`) es el único archivo que importa `firebase_auth`. `LocalSessionRepository` implementa el mismo contrato para el modo local, la web de desarrollo y las pruebas.
  3. **Invitado:** una cuenta anónima de Firebase. La primera vez necesita internet; después la sesión se conserva sin conexión.
  4. **Cuenta escolar:** correo y contraseña de una cuenta que crea un admin. No hay registro propio hasta D3.
  5. **Cerrar sesión** está en Perfil. El invitado pierde su avance y la app se lo advierte antes.
  6. **Router:** mientras la sesión es desconocida muestra una ruta de carga; sin sesión lleva a Bienvenida; con sesión, Bienvenida pasa a Inicio. Así un invitado que vuelve nunca termina, por llegar tarde Firebase, convertido en un invitado nuevo.
  7. **Modos**, decididos solo en la raíz de composición (`core_providers.dart`):
     - Si Firebase está configurado, la sesión y el contenido salen de Firebase.
     - Si además se define `--dart-define=API_BASE_URL`, el progreso va por la API (ADR-0022).
     - Si no, rige el modo local con `SimulatedProgressRepository`. `API_BASE_URL` deja de tener un valor por defecto.
  8. **Emuladores:** `--dart-define=FIREBASE_EMULATOR_HOST=<host>` conecta Auth (9099) y Firestore (8080) al Emulator Suite. Se ignora con `FLAVOR=prod`.
- **Consecuencias:**
  - La web de desarrollo y las pruebas siguen en modo local, igual que antes.
  - En el modo local, "Ya tengo cuenta escolar" sigue mostrando el aviso de "llegan pronto", porque no hay cuentas.
  - Hay que activar los proveedores Anónimo y Correo/contraseña en la consola de Firebase `dev`.
  - El avance de un invitado no pasa a una cuenta escolar existente: la vinculación queda para D3.
