# admin — Perfil de administración

**Dueño:** Cody · **Decisiones:** [ADR-0029](../../../../docs/adr/0029-perfil-de-administracion-y-dos-roles.md) y [ADR-0030](../../../../docs/adr/0030-moderacion-de-reportes-y-retiro-de-reports-all.md) (moderación) · Solo en el modo servidor.

| Capa | Piezas |
|---|---|
| `domain/` | `AdminReport`, `AdminUser`, `AdminQuiz`, `AdminQuestion`, `QuestionEdit`, `AdminActivity` · contrato `AdminRepository` · use cases de reportes, cuentas, quizzes y juegos. `UpdateQuestionUseCase` valida lo mismo que la API (texto de hasta 300, de 2 a 6 opciones sin vacías y una correcta que exista) `DeleteUserUseCase` no deja que el admin se borre a sí mismo y `ModerateReportUseCase` solo acepta los estados de `moderationStatuses` (sin "Recibido") |
| `data/` | `AdminApiDataSource`: las rutas `/admin` con `ApiClient` · `AdminRepositoryImpl`: JSON → entidades, `ApiException` → `Failure` |
| `presentation/` | `AdminGate` (solo deja pasar al rol `admin`) · `AdminHomeScreen`, `AdminReportsScreen` (filtro por estado y "Cambiar estado" con confirmación), `AdminUsersScreen`, `AdminGamesScreen` (interruptor por actividad), `AdminQuizzesScreen` y `AdminQuestionEditScreen` · un ViewModel por área |
| Composición | `admin_providers.dart` (ADR-0012), con `isAdminProvider` |

**Rutas:** `/perfil/admin` · `/perfil/admin/reportes` · `/perfil/admin/usuarios` · `/perfil/admin/juegos` · `/perfil/admin/quizzes` · `/perfil/admin/quizzes/:lessonId/:questionId`. El acceso aparece en Perfil solo para un admin.

**Seguridad:** `users/{uid}.role` solo decide qué se ve. La API comprueba el claim `role` del token en cada llamada y responde 403 `forbidden` a cualquier otra cuenta. El admin nunca ve el correo de nadie (regla 7).

**Para probarlo:** el primer admin se crea a mano. En el emulador de Auth, `POST /identitytoolkit.googleapis.com/v1/projects/{proyecto}/accounts:update` con `Authorization: Bearer owner` y `{"localId": "<uid>", "customAttributes": "{\"role\":\"admin\"}"}`; después hay que volver a iniciar sesión.

**Pendiente:** que Retos respete `enabled` (feature `games`, Josué); recargar el seed deshace las ediciones; el valor en Gotas XP de `report_approved` (D6). Detalle en [docs/TODOS.md](../../../../docs/TODOS.md).
