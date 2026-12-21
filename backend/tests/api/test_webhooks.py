"""Incoming webhooks: a device posts a reading to a URL carrying an API key,
and it lands in the key owner's measurements. Nothing else is accepted.
"""

from httpx2 import AsyncClient


async def _key(client: AsyncClient, name: str = "Scale") -> dict[str, str]:
    response = await client.post("/api-keys", json={"name": name})
    assert response.status_code == 201, response.text
    body: dict[str, str] = response.json()
    return body


async def test_a_posted_reading_is_recorded_without_a_login_header(
    client: AsyncClient,
) -> None:
    created = await _key(client)
    # Sent without an Authorization header: the key in the URL is the credential.
    response = await client.post(
        f"/webhooks/measurements/{created['key']}",
        json={"weight_kg": 71.4, "fat_percent": 18.2},
        headers={"Authorization": ""},
    )
    assert response.status_code == 201, response.text
    assert response.json()["weight_kg"] == 71.4

    listed = (await client.get("/measurements")).json()
    assert [m["weight_kg"] for m in listed] == [71.4]


async def test_a_reading_without_a_time_is_recorded_as_now(client: AsyncClient) -> None:
    created = await _key(client)
    response = await client.post(
        f"/webhooks/measurements/{created['key']}",
        json={"weight_kg": 70.0},
        headers={"Authorization": ""},
    )
    assert response.status_code == 201
    assert response.json()["measured_at"] is not None


async def test_an_unknown_or_non_key_token_is_refused(client: AsyncClient) -> None:
    for token in ("dnk_not-a-real-key", "not-a-key"):
        response = await client.post(
            f"/webhooks/measurements/{token}",
            json={"weight_kg": 70.0},
            headers={"Authorization": ""},
        )
        assert response.status_code == 401


async def test_a_deleted_key_stops_working(client: AsyncClient) -> None:
    created = await _key(client)
    await client.delete(f"/api-keys/{created['id']}")
    response = await client.post(
        f"/webhooks/measurements/{created['key']}",
        json={"weight_kg": 70.0},
        headers={"Authorization": ""},
    )
    assert response.status_code == 401
