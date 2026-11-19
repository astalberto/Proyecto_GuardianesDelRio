"""Configuración desde variables de entorno (o backend/.env en local). Sin secretos en el código."""

from __future__ import annotations

from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    #: Proyecto de Firebase. Con el Emulator Suite cualquier ID sirve (p. ej. demo-guardianes).
    firebase_project_id: str = "guardianes-del-rio-dev"

    #: Cuánto se guardan en memoria las reglas de `config/gamification` (ADR-0022).
    rules_cache_seconds: int = 300

    #: Cloudinary (ADR-0023). Solo el secret es secreto: va en .env o en Render, nunca en el repo.
    cloudinary_cloud_name: str = ""
    cloudinary_api_key: str = ""
    cloudinary_api_secret: str = ""

    #: Las fotos están apagadas hasta que existan D3, la moderación y POST /reports (D9).
    photo_uploads_enabled: bool = False


@lru_cache
def get_settings() -> Settings:
    return Settings()
