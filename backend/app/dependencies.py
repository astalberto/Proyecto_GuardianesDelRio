"""Lo que inyectan los routers. Las pruebas reemplazan estas funciones (dependency_overrides)."""

from __future__ import annotations

import os
from datetime import UTC, datetime
from functools import lru_cache

from app.config import get_settings
from app.firebase import get_firestore
from app.repositories.cloudinary_photos import CloudinaryPhotoStore
from app.repositories.fcm_messenger import FcmMessenger
from app.repositories.firestore_alerts import FirestoreAlertStore
from app.repositories.firestore_content_admin import FirestoreContentStore
from app.repositories.firestore_flows import FirestoreFlowStore
from app.repositories.firestore_repo import FirestoreProgressStore
from app.repositories.firestore_reports import FirestoreReportStore
from app.repositories.firestore_users import FirebaseAccountAuth, FirestoreAccountStore
from app.services.accounts import AccountService
from app.services.content_admin import ContentAdminService
from app.services.flood_watch import FloodWatchService
from app.services.hydrology import GeoglowsClient
from app.services.official_alerts import InamhiCapClient
from app.services.photos import NoPhotoStore, PhotoStore
from app.services.progress import ProgressService
from app.services.push import LogMessenger, PushMessenger
from app.services.report_notifier import PushReportNotifier
from app.services.reports import ReportService


@lru_cache
def get_progress_service() -> ProgressService:
    return ProgressService(
        FirestoreProgressStore(get_firestore()),
        rules_ttl_seconds=get_settings().rules_cache_seconds,
    )


@lru_cache
def get_report_service() -> ReportService:
    return ReportService(
        FirestoreReportStore(get_firestore()),
        get_progress_service(),
        PushReportNotifier(get_push_messenger(), get_settings().push_topic_secret),
        get_photo_store(),
    )


@lru_cache
def get_account_service() -> AccountService:
    return AccountService(
        FirestoreAccountStore(get_firestore()), FirebaseAccountAuth(), get_photo_store()
    )


def get_photo_store() -> PhotoStore:
    """Con las claves de Cloudinary se borran las fotos; sin ellas no puede haber ninguna.
    No depende de `PHOTO_UPLOADS_ENABLED`: apagar las subidas no deja fotos sin borrar."""
    settings = get_settings()
    if settings.cloudinary_cloud_name and settings.cloudinary_api_key and settings.cloudinary_api_secret:
        return CloudinaryPhotoStore(
            cloud_name=settings.cloudinary_cloud_name,
            api_key=settings.cloudinary_api_key,
            api_secret=settings.cloudinary_api_secret,
        )
    return NoPhotoStore()


@lru_cache
def get_content_admin_service() -> ContentAdminService:
    return ContentAdminService(FirestoreContentStore(get_firestore()))


def get_push_messenger() -> PushMessenger:
    """FCM no tiene emulador: con el Emulator Suite el push solo queda en el log."""
    if os.environ.get("FIRESTORE_EMULATOR_HOST"):
        return LogMessenger()
    return FcmMessenger()


@lru_cache
def get_flood_watch_service() -> FloodWatchService:
    settings = get_settings()
    return FloodWatchService(
        GeoglowsClient(settings.geoglows_base_url, timeout_seconds=settings.geoglows_timeout_seconds),
        FirestoreAlertStore(get_firestore()),
        get_push_messenger(),
        InamhiCapClient(settings.inamhi_cap_feed_url, timeout_seconds=settings.inamhi_timeout_seconds),
        FirestoreFlowStore(get_firestore()),
    )


def get_now() -> datetime:
    return datetime.now(UTC)
