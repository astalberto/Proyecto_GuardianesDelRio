"""Configuración desde variables de entorno (o backend/.env en local). Sin secretos en el código."""

from __future__ import annotations

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    #: Proyecto de Firebase. Con el Emulator Suite cualquier ID sirve (p. ej. demo-guardianes).
    firebase_project_id: str = "guardianes-del-rio-dev"

    #: Contenido del JSON de la service account, para Render (app/firebase.py). Secreto. En una
    #: computadora se deja vacío y se usa GOOGLE_APPLICATION_CREDENTIALS con la ruta del archivo.
    firebase_service_account: str = ""

    #: Cuánto se guardan en memoria las reglas de `config/gamification` (ADR-0022).
    rules_cache_seconds: int = 300

    #: Cloudinary (ADR-0023). Solo el secret es secreto: va en .env o en Render, nunca en el repo.
    cloudinary_cloud_name: str = ""
    cloudinary_api_key: str = ""
    cloudinary_api_secret: str = ""
    #: *Upload preset* firmado de Cloudinary que limita el tamaño de la foto (ADR-0023).
    #: Se crea a mano en la consola; sin él la subida no tiene tope de tamaño.
    cloudinary_upload_preset: str = ""

    #: Las fotos están apagadas hasta que existan D3, la moderación y POST /reports (D9).
    photo_uploads_enabled: bool = False

    #: Clave del cron (cabecera X-Cron-Key) para POST /notify/*. Secreta: va en .env, en
    #: Render o en los secrets de GitHub. Sin ella, esas rutas responden 503.
    cron_key: str = ""

    #: Clave del HMAC que arma el tema de FCM de cada cuenta (ADR-0034). Secreta: sin
    #: ella no hay aviso de cambio de estado de un reporte.
    push_topic_secret: str = ""

    #: Pronóstico de caudal de GEOGLOWS (ADR-0031): público y sin clave.
    geoglows_base_url: str = "https://geoglows.ecmwf.int/api/v2"
    geoglows_timeout_seconds: float = 10
    # Advertencias oficiales del INAMHI en CAP (ADR-0032): feed público registrado en la OMM.
    inamhi_cap_feed_url: str = "https://cap-sources.s3.amazonaws.com/ec-inamhi-es/rss.xml"
    inamhi_timeout_seconds: float = 10


@lru_cache
def get_settings() -> Settings:
    return Settings()
