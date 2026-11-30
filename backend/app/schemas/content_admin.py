"""Cuerpos de `/admin/quizzes` y `/admin/games`: el admin revisa y ajusta el contenido.

Las preguntas viven en `lessons/{lessonId}/questions/{questionId}` (ADR-0019) y las
actividades, dentro de `games/{gameId}.activities[]` (ADR-0018).
"""

from __future__ import annotations

from pydantic import BaseModel, ConfigDict, Field, model_validator


class QuizQuestion(BaseModel):
    """Una pregunta tal como está guardada. Deja pasar los demás campos (`tags`, `source`…)."""

    model_config = ConfigDict(extra="allow")

    id: str
    text: str
    options: list[str]
    correctIndex: int
    feedbackCorrect: str | None = None
    feedbackWrong: str | None = None


class Quiz(BaseModel):
    lessonId: str
    title: str
    questions: list[QuizQuestion]


class QuizList(BaseModel):
    quizzes: list[Quiz]


class QuestionPatch(BaseModel):
    """`PATCH .../questions/{questionId}`: solo lo que se quiere cambiar. Un campo de más
    (por ejemplo `id`) es un 422."""

    model_config = ConfigDict(extra="forbid")

    text: str | None = Field(default=None, min_length=1, max_length=300)
    options: list[str] | None = Field(default=None, min_length=2, max_length=6)
    correctIndex: int | None = Field(default=None, ge=0)
    feedbackCorrect: str | None = Field(default=None, max_length=300)
    feedbackWrong: str | None = Field(default=None, max_length=300)

    @model_validator(mode="after")
    def _something_to_change(self) -> QuestionPatch:
        if not self.model_fields_set:
            raise ValueError("No hay nada que cambiar")
        if self.options is not None and any(
            not option.strip() for option in self.options
        ):
            raise ValueError("Ninguna opción puede quedar vacía")
        return self


class GameActivity(BaseModel):
    """Una actividad (lo que el usuario ve como "un juego") y si está habilitada."""

    gameId: str
    activityId: str
    type: str
    title: str
    enabled: bool


class GameActivityList(BaseModel):
    activities: list[GameActivity]


class ActivityEnabledIn(BaseModel):
    model_config = ConfigDict(extra="forbid")

    enabled: bool
