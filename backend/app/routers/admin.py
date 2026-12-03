"""Administración de la v1 por API, sin panel (CLAUDE.md). Todo exige el rol `admin`.

- Usuarios: ver todas las cuentas, eliminarlas y asignar roles (ADR-0026).
- Reportes: verlos todos, con todos sus campos, moderarlos (ADR-0030) y eliminarlos.
- Juegos: ver y editar las preguntas de los quizzes, y habilitar o deshabilitar actividades.
"""

from __future__ import annotations

from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends, Query, Response

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import (
    get_account_service,
    get_content_admin_service,
    get_now,
    get_report_service,
)
from app.errors import ApiError
from app.schemas.accounts import AdminAccountList, Role, RoleIn, RoleOut
from app.schemas.content_admin import (
    ActivityEnabledIn,
    GameActivity,
    GameActivityList,
    QuestionPatch,
    QuizList,
    QuizQuestion,
)
from app.schemas.reports import AdminReportList, ModerationIn, Report, ReportStatus
from app.services.accounts import AccountService
from app.services.content_admin import ContentAdminService
from app.services.progress import RulesUnavailable
from app.services.reports import ReportService

router = APIRouter(prefix="/admin", tags=["administración"])
Service = Annotated[AccountService, Depends(get_account_service)]
Reports = Annotated[ReportService, Depends(get_report_service)]
Content = Annotated[ContentAdminService, Depends(get_content_admin_service)]
Now = Annotated[datetime, Depends(get_now)]


def admin_user(user: Annotated[CurrentUser, Depends(current_user)]) -> CurrentUser:
    """El rol sale del claim del token, nunca del cuerpo ni de `users/{uid}`."""
    if user.role != Role.ADMIN:
        raise ApiError(403, "forbidden", "Solo un admin puede hacer esto")
    return user


Admin = Annotated[CurrentUser, Depends(admin_user)]


@router.post("/users/{uid}/role", response_model=RoleOut)
def set_role(uid: str, body: RoleIn, _: Admin, service: Service) -> RoleOut:
    """Pone el claim `role` y lo copia en `users/{uid}.role`. Llega a la app al renovar el token."""
    service.set_role(uid=uid, role=body.role)
    return RoleOut(uid=uid, role=body.role)


# --- Usuarios ----------------------------------------------------------------------


@router.get("/users", response_model=AdminAccountList)
def list_users(
    _: Admin, service: Service, limit: Annotated[int, Query(ge=1, le=1000)] = 200
) -> AdminAccountList:
    """Las cuentas con perfil, de la más nueva a la más vieja: alias, rol, proveedor y fecha.
    Sin correo (regla 7). Los invitados no tienen perfil y no aparecen."""
    return AdminAccountList(users=service.list_accounts(limit=limit))


@router.delete("/users/{uid}", status_code=204)
def delete_user(uid: str, admin: Admin, service: Service) -> Response:
    """Borra todo lo del usuario y su cuenta de Auth, igual que "Eliminar mi cuenta".
    404 si no existe; 400 si el admin intenta borrarse a sí mismo (para eso, DELETE /me)."""
    service.delete_account(uid=uid, admin=admin)
    return Response(status_code=204)


# --- Reportes ----------------------------------------------------------------------


@router.get("/reports", response_model=AdminReportList)
def list_reports(
    _: Admin,
    reports: Reports,
    sector_id: Annotated[
        str | None, Query(alias="sectorId", min_length=1, max_length=40)
    ] = None,
    status: ReportStatus | None = None,
    limit: Annotated[int, Query(ge=1, le=500)] = 100,
) -> AdminReportList:
    """Todos los reportes con todos sus campos (también el `uid`), del más nuevo al más
    viejo. Filtros opcionales: `sectorId` y `status`."""
    return AdminReportList(
        reports=reports.list_admin(sector_id=sector_id, status=status, limit=limit)
    )


@router.patch("/reports/{report_id}", response_model=Report)
def moderate_report(
    report_id: str, body: ModerationIn, admin: Admin, reports: Reports, now: Now
) -> Report:
    """Cambia el estado (`in_review`, `approved`, `resolved` o `rejected`) con quién y cuándo.
    Mismo estado: 200 sin reescribir nada. 404 si no existe.

    Aprobar el reporte de una cuenta registra `report_approved` (una vez en la vida del
    reporte). Si faltan las reglas responde 503 `rules_unavailable` con el estado ya
    guardado: reintentar repara el evento sin sumar dos veces (ADR-0030).
    """
    try:
        return reports.moderate(
            report_id, status=body.status, admin_uid=admin.uid, now=now
        )
    except RulesUnavailable as error:
        raise ApiError(503, "rules_unavailable", str(error)) from error


@router.delete("/reports/{report_id}", status_code=204)
def delete_report(report_id: str, _: Admin, reports: Reports) -> Response:
    """Borra el reporte del todo. 404 si no existe."""
    reports.delete(report_id)
    return Response(status_code=204)


# --- Juegos ------------------------------------------------------------------------


@router.get("/quizzes", response_model=QuizList)
def list_quizzes(_: Admin, content: Content) -> QuizList:
    """Cada lección con las preguntas de su quiz, en el orden de las lecciones."""
    return QuizList(quizzes=content.list_quizzes())


@router.patch(
    "/quizzes/{lesson_id}/questions/{question_id}", response_model=QuizQuestion
)
def update_question(
    lesson_id: str, question_id: str, patch: QuestionPatch, _: Admin, content: Content
) -> QuizQuestion:
    """Cambia solo los campos enviados (`text`, `options`, `correctIndex`, `feedbackCorrect`,
    `feedbackWrong`). 422 si la respuesta correcta no apunta a una opción; 404 si no existe."""
    return content.update_question(
        lesson_id=lesson_id, question_id=question_id, patch=patch
    )


@router.get("/games", response_model=GameActivityList)
def list_games(_: Admin, content: Content) -> GameActivityList:
    """Todas las actividades de juego y si están habilitadas."""
    return GameActivityList(activities=content.list_activities())


@router.patch("/games/activities/{activity_id}", response_model=GameActivity)
def set_activity_enabled(
    activity_id: str, body: ActivityEnabledIn, _: Admin, content: Content
) -> GameActivity:
    """Habilita o deshabilita una actividad (`{"enabled": false}`). 404 si no existe."""
    return content.set_activity_enabled(activity_id=activity_id, enabled=body.enabled)
