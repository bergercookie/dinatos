from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from dinatos_backend.models.routine import SetType


class ActivitySetBase(BaseModel):
    # Bounds reject values no real set has (negative reps, a 1e9 kg bar) before
    # they reach the stored history, the records and the totals.
    set_type: SetType = SetType.normal
    weight_kg: float | None = Field(default=None, ge=0, le=10000)
    reps: int | None = Field(default=None, ge=0, le=100000)
    distance_km: float | None = Field(default=None, ge=0, le=100000)
    duration_seconds: int | None = Field(default=None, ge=0, le=1000000)
    completed: bool = True


class ActivitySetCreate(ActivitySetBase):
    pass


class ActivitySetRead(ActivitySetBase):
    model_config = ConfigDict(from_attributes=True)

    id: int
    position: int


class ActivityExerciseBase(BaseModel):
    exercise_id: int
    superset_group: int | None = None
    notes: str | None = Field(default=None, max_length=2000)


class ActivityExerciseCreate(ActivityExerciseBase):
    sets: list[ActivitySetCreate] = []


class ActivityExerciseRead(ActivityExerciseBase):
    model_config = ConfigDict(from_attributes=True)

    id: int
    position: int
    sets: list[ActivitySetRead]


class ActivityBase(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    description: str | None = Field(default=None, max_length=2000)
    started_at: datetime
    ended_at: datetime | None = None
    routine_id: int | None = None


class ActivityCreate(ActivityBase):
    """Also used to replace an activity in full via `PUT`."""

    exercises: list[ActivityExerciseCreate] = []
    # The planned workout this session was started from, if any: saving marks
    # that plan done. Only read on create; never stored on the activity itself.
    planned_workout_id: int | None = None

    @field_validator("started_at", "ended_at")
    @classmethod
    def _must_carry_an_offset(cls, value: datetime | None) -> datetime | None:
        # A timestamp without an offset means a different instant on each server
        # and client, so it's refused rather than guessed at. The app sends UTC.
        if value is not None and value.tzinfo is None:
            raise ValueError("timestamps must include a timezone offset, such as Z")
        return value

    @model_validator(mode="after")
    def _ends_after_it_starts(self) -> "ActivityCreate":
        if self.ended_at is not None and self.ended_at < self.started_at:
            raise ValueError("ended_at must not be before started_at")
        return self


class ActivityRead(ActivityBase):
    model_config = ConfigDict(from_attributes=True)

    id: int
    exercises: list[ActivityExerciseRead]
