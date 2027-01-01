from collections.abc import AsyncIterator
from pathlib import Path

import pytest
from fastapi import FastAPI
from httpx import ASGITransport, AsyncClient

from app.config import Settings
from app.frontend import serve_frontend


@pytest.fixture
async def site(tmp_path: Path) -> AsyncIterator[AsyncClient]:
    static = tmp_path / "static"
    (static / "assets").mkdir(parents=True)
    (static / "index.html").write_text("<html>app</html>")
    (static / "assets" / "main-abc.js").write_text("console.log(1)")
    (tmp_path / "secret.txt").write_text("secret")

    app = FastAPI()
    serve_frontend(app, str(static))
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        yield client


@pytest.mark.parametrize("path", ["/", "/auth/callback", "/anything/else"])
async def test_app_pages_get_index_html(site: AsyncClient, path: str) -> None:
    response = await site.get(path)
    assert response.status_code == 200
    assert "app" in response.text
    assert response.headers["cache-control"] == "no-cache"


async def test_asset_is_served_with_long_cache(site: AsyncClient) -> None:
    response = await site.get("/assets/main-abc.js")
    assert response.text == "console.log(1)"
    assert "immutable" in response.headers["cache-control"]


@pytest.mark.parametrize("path", ["/api", "/api/nothing", "/assets/old-file.js"])
async def test_missing_api_route_and_asset_are_404(site: AsyncClient, path: str) -> None:
    assert (await site.get(path)).status_code == 404


async def test_cannot_read_outside_the_folder(site: AsyncClient) -> None:
    response = await site.get("/%2e%2e/secret.txt")
    assert "secret" not in response.text


def test_missing_build_stops_the_start(tmp_path: Path) -> None:
    with pytest.raises(RuntimeError):
        serve_frontend(FastAPI(), str(tmp_path))


def test_version_comes_from_render(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.delenv("GIT_SHA", raising=False)
    monkeypatch.setenv("RENDER_GIT_COMMIT", "f00ba4")
    assert Settings(_env_file=None).git_sha == "f00ba4"
