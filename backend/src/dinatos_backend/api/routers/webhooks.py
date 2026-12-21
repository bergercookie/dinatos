"""Incoming webhooks: a device or another app posts its readings here, and
they land in the owner's record. No login and no header: the URL carries an
API key (Settings > API keys), so a sender that can only call a URL works too.

The key is a credential, and a URL can end up in a proxy or access log. Make a
key for each sender (its name shows where it is used), and delete a key to
cut a sender off.
"""

from datetime import UTC, datetime

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from dinatos_backend.db import get_db
from dinatos_backend.models.measurement import BodyMeasurement
from dinatos_backend.schemas.measurement import BodyMeasurementRead, BodyMeasurementWebhook
from dinatos_backend.services.api_keys import get_api_key, looks_like_api_key

router = APIRouter(prefix="/webhooks", tags=["webhooks"])


@router.post(
    "/measurements/{token}",
    response_model=BodyMeasurementRead,
    status_code=status.HTTP_201_CREATED,
)
async def receive_measurement(
    token: str,
    payload: BodyMeasurementWebhook,
    db: AsyncSession = Depends(get_db),
) -> BodyMeasurement:
    key = await get_api_key(db, token) if looks_like_api_key(token) else None
    if key is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "invalid webhook token")
    data = payload.model_dump(exclude={"measured_at"})
    measurement = BodyMeasurement(
        owner_id=key.user_id,
        measured_at=payload.measured_at or datetime.now(UTC),
        **data,
    )
    db.add(measurement)
    await db.commit()
    await db.refresh(measurement)
    return measurement
