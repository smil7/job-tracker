# syntax=docker/dockerfile:1
# One image with the website and the API, for a single-server host such as Render.
# backend/Dockerfile (API only) is still used by docker-compose.prod.yml.

# ---- Stage 1: build the website ----
FROM node:22-bookworm-slim AS web
WORKDIR /web
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
# Vite puts these values INTO the website at build time. They are public, not secrets.
# Render passes the service settings to the build as build arguments.
ARG VITE_COGNITO_REGION
ARG VITE_COGNITO_USER_POOL_ID
ARG VITE_COGNITO_APP_CLIENT_ID
ARG VITE_COGNITO_DOMAIN
ARG VITE_AUTH_DISABLED
RUN npm run build

# ---- Stage 2: install the Python packages ----
FROM ghcr.io/astral-sh/uv:python3.13-bookworm-slim AS builder
WORKDIR /app
ENV UV_COMPILE_BYTECODE=1 UV_LINK_MODE=copy
COPY backend/pyproject.toml backend/uv.lock ./
RUN uv sync --locked --no-dev

# ---- Stage 3: the image that runs ----
FROM python:3.13-slim-bookworm AS runtime
WORKDIR /app
RUN useradd --system --uid 1000 --no-create-home app

COPY --from=builder /app/.venv /app/.venv
COPY backend/app ./app
COPY backend/alembic ./alembic
COPY backend/alembic.ini ./
COPY --from=web /web/dist ./static

ENV STATIC_DIR=/app/static \
    PATH="/app/.venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

USER app
EXPOSE 8000
# Update the database tables first, then start. If the migration fails, the app does not
# start and the host keeps the old version. The host sets PORT.
CMD ["sh", "-c", "alembic upgrade head && exec uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000} --proxy-headers --forwarded-allow-ips='*'"]
