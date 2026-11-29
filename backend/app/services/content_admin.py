"""El admin revisa y ajusta el contenido de juegos: preguntas de los quizzes y actividades.

- Las preguntas se editan campo por campo y, antes de guardar, se comprueba que la
  respuesta correcta (`correctIndex`) siga apuntando a una opción que existe.
- Una actividad se habilita o deshabilita con `enabled` dentro de `games/{gameId}`. Sin
  el campo, está habilitada. El `gameId` es el prefijo del `activityId` (`A5-wordsearch`
  → `A5`), como en el resto del backend.

Ojo: `seed_firestore.py` escribe con `set()`, así que recargar el seed deshace lo que
el admin cambió aquí.
"""

from __future__ import annotations

from collections.abc import Callable
from typing import Any, Protocol

from app.errors import ApiError
from app.schemas.content_admin import GameActivity, QuestionPatch, Quiz, QuizQuestion


class ContentStore(Protocol):
    """`lessons/` y `games/` en Firestore (o un doble en las pruebas)."""

    def list_lessons(self) -> list[tuple[str, dict[str, Any]]]: ...

    def list_questions(self, lesson_id: str) -> list[tuple[str, dict[str, Any]]]: ...

    def update_question(
        self,
        lesson_id: str,
        question_id: str,
        change: Callable[[dict[str, Any]], dict[str, Any]],
    ) -> dict[str, Any] | None:
        """Lee la pregunta, le aplica `change` y la guarda, en una transacción. `None` si
        no existe. `change` puede lanzar `ApiError` para no guardar nada."""
        ...

    def list_games(self) -> list[tuple[str, dict[str, Any]]]: ...

    def set_activity_enabled(
        self, game_id: str, activity_id: str, enabled: bool
    ) -> bool:
        """Pone `enabled` en esa actividad, en una transacción. `False` si no existe."""
        ...


def game_id_of(activity_id: str) -> str:
    return activity_id.split("-", 1)[0]


class ContentAdminService:
    def __init__(self, store: ContentStore) -> None:
        self._store = store

    def list_quizzes(self) -> list[Quiz]:
        quizzes: list[Quiz] = []
        for lesson_id, lesson in sorted(
            self._store.list_lessons(), key=lambda item: item[1].get("order", 0)
        ):
            questions = []
            for question_id, data in self._store.list_questions(lesson_id):
                try:
                    questions.append(QuizQuestion(**{**data, "id": question_id}))
                except ValueError:
                    continue  # una pregunta que no se entiende no tumba el listado
            quizzes.append(
                Quiz(
                    lessonId=lesson_id,
                    title=lesson.get("title", lesson_id),
                    questions=questions,
                )
            )
        return quizzes

    def update_question(
        self, *, lesson_id: str, question_id: str, patch: QuestionPatch
    ) -> QuizQuestion:
        changes = patch.model_dump(exclude_unset=True)

        def change(current: dict[str, Any]) -> dict[str, Any]:
            updated = {**current, **changes}
            options = updated.get("options") or []
            index = updated.get("correctIndex")
            if not isinstance(index, int) or not 0 <= index < len(options):
                raise ApiError(
                    422,
                    "invalid_correct_index",
                    f"correctIndex tiene que estar entre 0 y {len(options) - 1}",
                )
            return updated

        saved = self._store.update_question(lesson_id, question_id, change)
        if saved is None:
            raise ApiError(404, "question_not_found", "Esa pregunta no existe")
        return QuizQuestion(**{**saved, "id": question_id})

    def list_activities(self) -> list[GameActivity]:
        activities: list[GameActivity] = []
        for game_id, game in sorted(self._store.list_games()):
            for activity in game.get("activities") or []:
                if not isinstance(activity, dict) or "id" not in activity:
                    continue
                activities.append(
                    GameActivity(
                        gameId=game_id,
                        activityId=activity["id"],
                        type=activity.get("type", ""),
                        title=activity.get("title", activity["id"]),
                        enabled=activity.get("enabled", True),
                    )
                )
        return activities

    def set_activity_enabled(self, *, activity_id: str, enabled: bool) -> GameActivity:
        game_id = game_id_of(activity_id)
        if not self._store.set_activity_enabled(game_id, activity_id, enabled):
            raise ApiError(404, "activity_not_found", "Esa actividad no existe")
        return next(a for a in self.list_activities() if a.activityId == activity_id)
