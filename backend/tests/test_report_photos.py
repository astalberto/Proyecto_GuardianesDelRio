"""Borrar las fotos de los reportes (ADR-0023, regla 7): con el reporte y con la cuenta."""

from __future__ import annotations

from datetime import UTC, datetime
from typing import Any

import pytest
from fakes import MemoryAccountAuth, MemoryAccountStore

from app.auth.firebase_auth import CurrentUser
from app.errors import ApiError
from app.services.accounts import AccountService
from app.services.photos import PhotoDeleteFailed
from app.services.reports import ReportService

ACCOUNT = CurrentUser(uid="cuenta-1", role="user", is_anonymous=False, email_verified=True, provider="password")
NOW = datetime(2026, 12, 4, 15, 0, tzinfo=UTC)
PHOTO = "https://res.cloudinary.com/nube/image/upload/v1/reports/cuenta-1/r1abcdefgh.jpg"


class RecordingPhotos:
    def __init__(self, *, fail: bool = False) -> None:
        self.calls: list[str] = []
        self.fail = fail

    def delete_report_photo(self, uid: str, report_id: str) -> None:
        if self.fail:
            raise PhotoDeleteFailed("sin red")
        self.calls.append(f"report:{uid}/{report_id}")

    def delete_user_photos(self, uid: str) -> None:
        if self.fail:
            raise PhotoDeleteFailed("sin red")
        self.calls.append(f"user:{uid}")


class Reports:
    def __init__(self, reports: dict[str, dict[str, Any]]) -> None:
        self.reports = reports

    def get(self, report_id: str) -> dict[str, Any] | None:
        return self.reports.get(report_id)

    def delete(self, report_id: str) -> bool:
        return self.reports.pop(report_id, None) is not None


def report(photo: str | None) -> dict[str, Any]:
    return {"uid": "cuenta-1", "category": "trash", "sectorId": "A1", "photoUrl": photo}


def test_deleting_a_report_deletes_its_photo() -> None:
    photos = RecordingPhotos()
    store = Reports({"cuenta-1_r1abcdefgh": report(PHOTO)})

    ReportService(store, photos=photos).delete("cuenta-1_r1abcdefgh")  # type: ignore[arg-type]

    assert photos.calls == ["report:cuenta-1/r1abcdefgh"]
    assert store.reports == {}


def test_a_report_without_photo_does_not_call_cloudinary() -> None:
    photos = RecordingPhotos()
    store = Reports({"cuenta-1_r1abcdefgh": report(None)})

    ReportService(store, photos=photos).delete("cuenta-1_r1abcdefgh")  # type: ignore[arg-type]

    assert photos.calls == []


def test_if_cloudinary_fails_the_report_stays_and_it_is_a_503() -> None:
    store = Reports({"cuenta-1_r1abcdefgh": report(PHOTO)})

    with pytest.raises(ApiError) as raised:
        ReportService(store, photos=RecordingPhotos(fail=True)).delete("cuenta-1_r1abcdefgh")  # type: ignore[arg-type]

    assert (raised.value.status, raised.value.code) == (503, "photo_delete_failed")
    assert "cuenta-1_r1abcdefgh" in store.reports


def test_delete_me_deletes_the_photos_before_the_data() -> None:
    order: list[str] = []
    store, auth = MemoryAccountStore(), MemoryAccountAuth({"cuenta-1"})
    photos = RecordingPhotos()
    store.delete_all = lambda uid: order.append("datos")  # type: ignore[method-assign]
    auth.delete_user = lambda uid: order.append("auth")  # type: ignore[method-assign]
    photos.delete_user_photos = lambda uid: order.append(f"fotos:{uid}")  # type: ignore[method-assign]

    AccountService(store, auth, photos).delete(user=ACCOUNT)

    assert order == ["fotos:cuenta-1", "datos", "auth"]


def test_if_the_photos_fail_the_account_is_kept_to_retry() -> None:
    order: list[str] = []
    store, auth = MemoryAccountStore(), MemoryAccountAuth({"cuenta-1"})
    store.delete_all = lambda uid: order.append("datos")  # type: ignore[method-assign]

    with pytest.raises(ApiError) as raised:
        AccountService(store, auth, RecordingPhotos(fail=True)).delete(user=ACCOUNT)

    assert raised.value.code == "photo_delete_failed"
    assert order == []
    assert auth.uids == {"cuenta-1"}
