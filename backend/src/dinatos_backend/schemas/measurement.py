from datetime import datetime

from pydantic import BaseModel, ConfigDict


class BodyMeasurementFields(BaseModel):
    """Every reading field except the time it was taken, shared by the app's
    own endpoints and the webhook, which relaxes the time.
    """

    weight_kg: float | None = None
    fat_percent: float | None = None
    muscle_mass_kg: float | None = None
    bone_mass_kg: float | None = None
    bmi: float | None = None
    dci_kcal: int | None = None
    metabolic_age: int | None = None
    water_percent: float | None = None
    visceral_fat: float | None = None
    right_arm_fat_percent: float | None = None
    right_arm_muscle_kg: float | None = None
    left_arm_fat_percent: float | None = None
    left_arm_muscle_kg: float | None = None
    right_leg_fat_percent: float | None = None
    right_leg_muscle_kg: float | None = None
    left_leg_fat_percent: float | None = None
    left_leg_muscle_kg: float | None = None
    trunk_fat_percent: float | None = None
    trunk_muscle_kg: float | None = None
    neck_cm: float | None = None
    shoulder_cm: float | None = None
    chest_cm: float | None = None
    left_bicep_cm: float | None = None
    right_bicep_cm: float | None = None
    left_forearm_cm: float | None = None
    right_forearm_cm: float | None = None
    abdomen_cm: float | None = None
    waist_cm: float | None = None
    hips_cm: float | None = None
    left_thigh_cm: float | None = None
    right_thigh_cm: float | None = None
    left_calf_cm: float | None = None
    right_calf_cm: float | None = None


class BodyMeasurementBase(BodyMeasurementFields):
    measured_at: datetime


class BodyMeasurementCreate(BodyMeasurementBase):
    pass


class BodyMeasurementWebhook(BodyMeasurementFields):
    """What a scale or other device posts to the measurements webhook. The
    time is optional: a device that sends none is recorded as received now.
    """

    measured_at: datetime | None = None


class BodyMeasurementRead(BodyMeasurementBase):
    model_config = ConfigDict(from_attributes=True)

    id: int
