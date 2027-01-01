"""Serve the built React app from the API, so one server gives the whole site.

Used in the single-container deploy (STATIC_DIR is set in the root Dockerfile). In local
development STATIC_DIR is empty, and the Vite dev server does this job.
"""

from pathlib import Path

from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse

# Files in /assets have a hash in the name, so a new build never reuses a name
LONG_CACHE = "public, max-age=31536000, immutable"


def serve_frontend(app: FastAPI, static_dir: str) -> None:
    """Add the route for the website. Call it AFTER all API routes: it matches every path."""
    root = Path(static_dir).resolve()
    index = root / "index.html"
    if not index.is_file():
        raise RuntimeError(f"STATIC_DIR is set, but there is no index.html in {root}")

    @app.api_route("/{path:path}", methods=["GET", "HEAD"], include_in_schema=False)
    async def frontend(path: str) -> FileResponse:
        # A wrong API address must stay an error, not become the web page with status 200
        if path == "api" or path.startswith("api/"):
            raise HTTPException(status_code=404, detail="Not Found")

        file = (root / path).resolve()
        # is_relative_to: a path with ".." must not read files outside the website folder
        if file.is_relative_to(root) and file.is_file():
            cache = LONG_CACHE if path.startswith("assets/") else "no-cache"
            return FileResponse(file, headers={"Cache-Control": cache})
        # A missing asset is a real error. Any other path is a page of the React app.
        if path.startswith("assets/"):
            raise HTTPException(status_code=404, detail="Not Found")
        return FileResponse(index, headers={"Cache-Control": "no-cache"})
