"""POST /events y POST /progress/refresh (ADR-0022)."""

from __future__ import annotations

from datetime import datetime
from typing import Annotated, Any

from fastapi import APIRouter, Depends

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import get_now, get_progress_service
from app.errors import ApiError
from app.schemas.events import EventIn, EventOut
from app.services.progress import ProgressService, RulesUnavailable

router = APIRouter(tags=["progreso"])

User = Annotated[CurrentUser, Depends(current_user)]
Service = Annotated[ProgressService, Depends(get_progress_service)]
Now = Annotated[datetime, Depends(get_now)]


@router.post("/events", response_model=EventOut)
def post_event(event: EventIn, user: User, service: Service, now: Now) -> EventOut:
    try:
        result = service.submit(
            uid=user.uid,
            event_id=event.id,
            event_type=event.type,
            ref_id=event.refId,
            payload=event.payload,
            client_created_at=event.clientCreatedAt,
            now=now,
        )
    except RulesUnavailable as error:
        raise ApiError(503, "rules_unavailable", str(error)) from error
    return EventOut(
        status=result.status,
        pointsAwarded=result.points_awarded,
        totalPoints=result.total_points,
        level=result.level,
        newBadges=result.new_badges,
        completedMissions=result.completed_missions,
    )


@router.post("/progress/refresh")
def refresh_progress(user: User, service: Service, now: Now) -> dict[str, Any]:
    """Recalcula el resumen con la hora actual. La app lo llama al iniciar."""
    try:
        return service.refresh(uid=user.uid, now=now)
    except RulesUnavailable as error:
        raise ApiError(503, "rules_unavailable", str(error)) from error
