"""API de Guardianes del Río (FastAPI).

Por ahora solo expone `/healthz`, el chequeo de salud que usa Render
(TESTING_DEPLOYMENT.md §4). Los demás endpoints llegan con sus historias.
"""

from fastapi import FastAPI

app = FastAPI(title="Guardianes del Río API", version="0.1.0")


@app.get("/healthz", tags=["salud"])
def healthz() -> dict[str, str]:
    """Responde 200 mientras el proceso esté vivo. No toca Firestore ni servicios externos."""
    return {"status": "ok"}
