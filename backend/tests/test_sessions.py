from datetime import datetime, timedelta, timezone

import jwt

from app.core.config import get_settings


def test_two_logins_are_independent_and_only_current_session_is_revoked(client):
    credentials = {"Email": "session-test@example.com", "Password": "example-only123"}
    assert client.post("/api/auth/register", json=credentials).status_code == 201

    def headers():
        login = client.post("/api/auth/login", json=credentials)
        assert login.status_code == 200
        return {"Authorization": "Bearer " + login.json()["AccessToken"]}

    first = headers()
    second = headers()
    assert first != second
    assert client.get("/api/catalog", headers=first).status_code == 200
    assert client.get("/api/catalog", headers=second).status_code == 200
    assert client.post("/api/auth/logout", headers=first).status_code == 204
    assert client.post("/api/auth/logout", headers=first).status_code == 204
    assert client.get("/api/catalog", headers=first).status_code == 401
    assert client.get("/api/catalog", headers=second).status_code == 200


def test_signed_token_from_before_session_upgrade_requires_login(client, demo_user):
    now = datetime.now(timezone.utc)
    legacy = jwt.encode(
        {"sub": demo_user.id, "iat": now, "exp": now + timedelta(minutes=2)},
        get_settings().jwt_secret,
        algorithm="HS256",
    )
    assert (
        client.get("/api/projects", headers={"Authorization": f"Bearer {legacy}"}).status_code
        == 401
    )
