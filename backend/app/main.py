"""API de Guardianes del Río (FastAPI).

- `GET /healthz`: chequeo de salud de Render (TESTING_DEPLOYMENT.md §4). No toca Firestore.
- `POST /events` y `POST /progress/refresh`: el motor de Gotas XP (ADR-0022).
- `POST /reports/upload-signature`: firma de fotos en Cloudinary, apagada por defecto (ADR-0023).
"""

from fastapi import FastAPI

from app.errors import install_error_handlers
from app.routers import events, reports

app = FastAPI(title="Guardianes del Río API", version="0.2.0")
install_error_handlers(app)
app.include_router(events.router)
app.include_router(reports.router)


@app.get("/healthz", tags=["salud"])
def healthz() -> dict[str, str]:
    """Responde 200 mientras el proceso esté vivo. No toca Firestore ni servicios externos."""
    return {"status": "ok"}
