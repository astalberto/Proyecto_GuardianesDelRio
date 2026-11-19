"""Lo que inyectan los routers. Las pruebas reemplazan estas funciones (dependency_overrides)."""

from __future__ import annotations

from datetime import UTC, datetime
from functools import lru_cache

from app.config import get_settings
from app.firebase import get_firestore
from app.repositories.firestore_repo import FirestoreProgressStore
from app.services.progress import ProgressService


@lru_cache
def get_progress_service() -> ProgressService:
    return ProgressService(
        FirestoreProgressStore(get_firestore()),
        rules_ttl_seconds=get_settings().rules_cache_seconds,
    )


def get_now() -> datetime:
    return datetime.now(UTC)
