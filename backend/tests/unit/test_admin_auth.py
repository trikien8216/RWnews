import pytest
from httpx import ASGITransport, AsyncClient

from app.main import app


@pytest.mark.asyncio
async def test_admin_requires_auth():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.get("/api/v1/admin/dashboard")
    assert response.status_code == 401


@pytest.mark.asyncio
async def test_admin_login_returns_token(monkeypatch):
    from app.config import get_settings

    settings = get_settings()
    monkeypatch.setattr(settings, "ADMIN_USERNAME", "testadmin")
    monkeypatch.setattr(settings, "ADMIN_PASSWORD", "testpass")
    monkeypatch.setattr(settings, "ADMIN_PASSWORD_HASH", "")

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        token_resp = await client.post(
            "/api/v1/auth/token",
            data={"username": "testadmin", "password": "testpass"},
        )
    assert token_resp.status_code == 200
    assert "access_token" in token_resp.json()


@pytest.mark.asyncio
async def test_invalid_token_rejected():
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        response = await client.get(
            "/api/v1/admin/sources",
            headers={"Authorization": "Bearer invalid-token"},
        )
    assert response.status_code == 401
