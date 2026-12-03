"""Lo que inyectan los routers. Las pruebas reemplazan estas funciones (dependency_overrides)."""

from __future__ import annotations

from datetime import UTC, datetime
from functools import lru_cache

from app.config import get_settings
from app.firebase import get_firestore
from app.repositories.firestore_content_admin import FirestoreContentStore
from app.repositories.firestore_repo import FirestoreProgressStore
from app.repositories.firestore_reports import FirestoreReportStore
from app.repositories.firestore_users import FirebaseAccountAuth, FirestoreAccountStore
from app.services.accounts import AccountService
from app.services.content_admin import ContentAdminService
from app.services.progress import ProgressService
from app.services.reports import ReportService


@lru_cache
def get_progress_service() -> ProgressService:
    return ProgressService(
        FirestoreProgressStore(get_firestore()),
        rules_ttl_seconds=get_settings().rules_cache_seconds,
    )


@lru_cache
def get_report_service() -> ReportService:
    return ReportService(FirestoreReportStore(get_firestore()), get_progress_service())


@lru_cache
def get_account_service() -> AccountService:
    return AccountService(FirestoreAccountStore(get_firestore()), FirebaseAccountAuth())


@lru_cache
def get_content_admin_service() -> ContentAdminService:
    return ContentAdminService(FirestoreContentStore(get_firestore()))


def get_now() -> datetime:
    return datetime.now(UTC)
