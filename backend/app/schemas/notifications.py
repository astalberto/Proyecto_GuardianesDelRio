"""Respuesta de `POST /notify/flood-check` (ADR-0031 y ADR-0039): qué pasó con cada tramo."""

from __future__ import annotations

from datetime import datetime

from pydantic import BaseModel

from app.services.flood_watch import FloodCheckSummary


class ReachCheck(BaseModel):
    reachId: str
    status: str
    level: str | None = None
    peakFlow: float | None = None
    peakAt: datetime | None = None
    alertId: str | None = None
    detail: str | None = None
    flowSaved: bool | None = None


class FloodCheckOut(BaseModel):
    enabled: bool
    dryRun: bool
    checked: int
    created: int
    resent: int
    skipped: int
    failed: int
    reaches: list[ReachCheck]

    @classmethod
    def from_summary(cls, summary: FloodCheckSummary) -> FloodCheckOut:
        return cls(
            enabled=summary.enabled,
            dryRun=summary.dry_run,
            checked=len(summary.results),
            created=summary.count("created"),
            resent=summary.count("resent"),
            skipped=summary.count("skipped"),
            failed=summary.count("failed"),
            reaches=[
                ReachCheck(
                    reachId=result.reach_id,
                    status=result.status,
                    level=result.level,
                    peakFlow=result.peak_flow,
                    peakAt=result.peak_at,
                    alertId=result.alert_id,
                    detail=result.detail,
                    flowSaved=result.flow_saved,
                )
                for result in summary.results
            ],
        )
