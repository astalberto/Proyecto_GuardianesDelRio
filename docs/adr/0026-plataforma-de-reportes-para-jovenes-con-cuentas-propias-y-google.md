# ADR-0026: Plataforma de reportes ciudadanos para jóvenes y público general, con cuentas propias y Google

- **Estado:** Aceptada por el grupo (2026-11-23), en la discusión de producto de los tres.
  - Los contratos que cambia (`SessionRepository`, `POST /me`, `POST /reports/new`, la regla de `users/{uid}`) entran como propuesta en API_CONTRACTS, DATA_MODEL y SECURITY, y se aprueban en el PR del código, como pide CLAUDE.md.
  - **Reemplaza:**
    - la cuenta escolar de ADR-0020: el ingreso por correo se conserva, pero ahora cada persona crea su cuenta;
    - el punto de ADR-0025 por el que un invitado podía reportar.
  - **Descarta D3** (cuentas y consentimiento de menores): ADR-0010, reservada para D3, queda sin usar.
  - **Resuelve D14** (el público objetivo en la documentación).
- **Contexto:**
  - El plan y CLAUDE.md diseñaban "primero para niños de 8 a 12 años". Eso implicaba muchas piezas: checklist infantil, contenido en dos niveles, rango de edad, cuenta escolar creada por un admin, consentimiento del representante (D3), vista docente y familia, roles `child`, `teacher` y `parent`, y textos "con una persona adulta".
  - D3 bloqueaba el registro propio, Google y la foto de los reportes (ADR-0023), y con el calendario del semestre (D10: MVP al 31 de diciembre de 2026) no había tiempo para resolverla con una institución.
  - El grupo redefinió el producto: una plataforma informativa y de reportes ciudadanos ("reportes del pueblo") centrada en los ríos de Loja.
- **Decisión:**
  1. **Público.** Jóvenes y público general. Se descarta el enfoque infantil: no hay apartado "Kids", control parental ni flujos por rango de edad. Para los adolescentes de 13 a 17 años, que siguen siendo menores para la LOPDP, se mantienen tres protecciones:
     - minimización de datos;
     - moderación antes de publicar;
     - seudonimización de todo lo público (decisión 5).
  2. **Cuentas.** CRUD estándar de la propia cuenta, sin panel de administración.
     - **Registro:** con correo y contraseña, con correo de verificación y "Olvidé mi contraseña". Google Sign-In es una forma adicional y segura de crear la cuenta y entrar; Google exige 13 años o más.
     - **Perfil:** se ve y se edita desde la app (alias, y contraseña por correo de restablecimiento).
     - **Eliminar mi cuenta:** borra todo (decisión 6).
  3. **Invitado solo para lo informativo.** "Explorar sin cuenta" mantiene la sesión anónima, porque Firestore exige sesión para leer.
     - **Sin cuenta:** Inicio, el mapa, las fichas de ríos y sectores, las lecciones como lectura y Eco-Datos.
     - **Con cuenta:** reportar, jugar, trivias, misiones, Gotas XP e insignias.
     - **Sin progreso:** un invitado no acumula nada. La app no le envía eventos y la API rechaza su `POST /events` con 403 `account_required`.
     - **Al registrarse** desde una sesión de invitado se vincula la credencial (`linkWithCredential`), para no dejar usuarios anónimos huérfanos.
  4. **Reportar exige una cuenta con el correo verificado.** `POST /reports/new` responde 403 `account_required` a un invitado y 403 `email_not_verified` a un correo sin verificar. Sirve para frenar el spam.
  5. **Alias regulado, validado en el servidor.** Al crear la cuenta se propone un alias; nunca el correo ni el nombre de Google. Solo la API lo cambia (`PATCH /me`). Validación:
     - de 3 a 20 caracteres, con letras, números, espacios, `_` y `-`;
     - sin correos, teléfonos ni URLs;
     - contra una lista de palabras bloqueadas.
     `users/{uid}` guarda `{alias, role, provider, createdAt}`, sin correo ni nombre real. Solo su dueño lo lee y nadie lo escribe desde la app.
  6. **Eliminar la cuenta borra todo** (derecho de eliminación de la LOPDP): `users/{uid}`, `progress/{uid}`, los `events` y los `reports` del usuario, y después el usuario de Auth.
  7. **Roles por custom claims:** `user` (por defecto), `moderator` (modera reportes) y `admin`. Se quitan `child`, `teacher` y `parent`. Se asignan con `POST /admin/users/{uid}/role`, solo para `admin`.
  8. **Ranking (D12):** solo se implementa si hace falta para los objetivos de la app. Mientras tanto se oculta el ranking de muestra. Si vuelve, se muestra con el alias y sin `uid`.
  9. **Minijuegos (D11):** se rediseñan hacia la concientización ambiental para jóvenes y adultos. Josué presenta la propuesta en su propio ADR. Hasta entonces los juegos actuales se quedan como están, detrás de la cuenta.
- **Alternativas consideradas:**
  - **Solo Google:** más simple, pero deja fuera a quien no tiene o no quiere usar una cuenta de Google.
  - **Invitado con progreso que se conserva al registrarse:** atrae más, pero mezcla la economía de puntos con sesiones anónimas que nadie puede recuperar ni moderar.
  - **Mantener el enfoque infantil y resolver D3:** exige el consentimiento de los representantes y un acuerdo con una institución, que no caben en el semestre.
- **Consecuencias:**
  - Se reescriben el §2 del plan (checklist de accesibilidad general, contenido en lenguaje claro), la línea "Público" y la regla 7 de CLAUDE.md, RF-01 y SECURITY. El estándar de diseño recibe la enmienda E-02 (tono y checklist). Los tokens visuales no cambian.
  - Salen del alcance F4.3 (vista docente y familia), el rango de edad (`AgeRange`) y el consentimiento del representante.
  - La foto de los reportes (ADR-0023) ya no espera D3: depende solo de la moderación.
  - Las Gotas XP siguen, con fuentes nuevas (ADR-0027).
  - Pasos en la consola de `dev`: activar el proveedor Google, registrar la SHA-1 de cada keystore de debug y revisar las plantillas de correo en español.
