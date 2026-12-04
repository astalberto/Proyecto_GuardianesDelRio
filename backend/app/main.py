"""API de Guardianes del Río (FastAPI).

- `GET /healthz`: chequeo de salud de Render (TESTING_DEPLOYMENT.md §4). No toca Firestore.
- `POST /events` y `POST /progress/refresh`: el motor de Gotas XP (ADR-0022).
- `POST /reports/new` y `POST /reports/upload-signature`: reportes y firma de fotos (ADR-0023, ADR-0025).
- `POST/PATCH/DELETE /me` y `POST /admin/users/{uid}/role`: la propia cuenta y los roles (ADR-0026).
- `POST /notify/flood-check`: alertas de crecida con el pronóstico de GEOGLOWS, para el cron (ADR-0031).
"""

from fastapi import FastAPI

from app.errors import install_error_handlers
from app.routers import admin, events, me, notifications, reports

app = FastAPI(title="Guardianes del Río API", version="0.3.0")
install_error_handlers(app)
app.include_router(events.router)
app.include_router(reports.router)
app.include_router(me.router)
app.include_router(admin.router)
app.include_router(notifications.router)


@app.get("/healthz", tags=["salud"])
def healthz() -> dict[str, str]:
    """Responde 200 mientras el proceso esté vivo. No toca Firestore ni servicios externos."""
    return {"status": "ok"}
