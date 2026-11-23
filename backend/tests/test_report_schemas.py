"""Modelo de reportes (DATA_MODEL `Report`): lo que acepta POST /reports y el documento."""

from __future__ import annotations

from datetime import UTC, datetime

import pytest
from pydantic import ValidationError

from app.schemas.reports import (
    MAX_DESCRIPTION,
    Report,
    ReportCategory,
    ReportIn,
    ReportStatus,
)


def test_accepts_minimal_report() -> None:
    report = ReportIn.model_validate({"id": "cliente-0001", "category": "trash", "sectorId": "A1"})

    assert report.category is ReportCategory.TRASH
    assert report.description is None
    assert report.photoUrl is None


def test_values_match_the_app() -> None:
    # features/reports/domain/entities/report.dart
    assert [c.value for c in ReportCategory] == ["trash", "sewage", "debris", "smell", "flood", "landslide"]
    assert [s.value for s in ReportStatus] == ["received", "in_review", "approved", "resolved", "rejected"]


@pytest.mark.parametrize("field", ["uid", "status", "createdAt", "anonymous", "lat"])
def test_rejects_fields_the_server_owns(field: str) -> None:
    with pytest.raises(ValidationError):
        ReportIn.model_validate({"id": "cliente-0001", "category": "trash", "sectorId": "A1", field: "x"})


def test_rejects_unknown_category() -> None:
    with pytest.raises(ValidationError):
        ReportIn.model_validate({"id": "cliente-0001", "category": "basura", "sectorId": "A1"})


def test_rejects_empty_sector() -> None:
    with pytest.raises(ValidationError):
        ReportIn.model_validate({"id": "cliente-0001", "category": "trash", "sectorId": ""})


def test_description_limit() -> None:
    ReportIn.model_validate({"id": "cliente-0001", "category": "trash", "sectorId": "A1", "description": "a" * MAX_DESCRIPTION})
    with pytest.raises(ValidationError):
        ReportIn.model_validate({"id": "cliente-0001", "category": "trash", "sectorId": "A1", "description": "a" * (MAX_DESCRIPTION + 1)})


def test_blank_description_is_none() -> None:
    report = ReportIn.model_validate({"id": "cliente-0001", "category": "trash", "sectorId": "A1", "description": "  \n "})

    assert report.description is None


def test_only_smell_skips_the_photo() -> None:
    assert not ReportIn(id="cliente-0001", category=ReportCategory.SMELL, sectorId="A1").needs_photo()
    assert ReportIn(id="cliente-0001", category=ReportCategory.FLOOD, sectorId="A1").needs_photo()


def test_document_starts_received() -> None:
    report = Report(
        id="r1",
        uid="invitado-1",
        anonymous=True,
        category=ReportCategory.SMELL,
        sectorId="B2",
        createdAt=datetime(2026, 11, 22, tzinfo=UTC),
    )

    assert report.status is ReportStatus.RECEIVED
    assert report.model_dump(mode="json")["status"] == "received"
