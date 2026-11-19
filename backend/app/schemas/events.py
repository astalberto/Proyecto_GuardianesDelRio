"""Cuerpos de POST /events (API_CONTRACTS §3.1 y §3.4). El cliente nunca envía puntos."""

from __future__ import annotations

from datetime import datetime
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field


class EventIn(BaseModel):
    # Un campo de más (por ejemplo "points") es un 422: los puntos los calcula el servidor.
    model_config = ConfigDict(extra="forbid")

    id: str = Field(min_length=1, max_length=400)
    type: str = Field(min_length=1, max_length=40)
    refId: str = Field(min_length=1, max_length=200)
    payload: dict[str, Any] = Field(default_factory=dict)
    clientCreatedAt: datetime | None = None


class EventOut(BaseModel):
    status: Literal["processed", "duplicate"]
    pointsAwarded: int
    totalPoints: int
    level: int
    newBadges: list[str]
    completedMissions: list[str]
