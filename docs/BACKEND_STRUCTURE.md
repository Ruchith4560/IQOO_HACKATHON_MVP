# Backend Structure (`backend/`)

Modular monolith built with FastAPI, SQLAlchemy 2.0, Pydantic v2, Pillow, PyJWT, and `google-genai`.

| Path | Purpose |
|---|---|
| `app/main.py` | Creates FastAPI app, CORS, security headers, request IDs, safe error handler, `/api/v1` routers |
| `app/core/config.py` | Typed environment settings (`DATABASE_URL`, `JWT_SECRET_KEY`, `GEMINI_API_KEY`, limits) |
| `app/core/security.py` | `hashlib.scrypt` password hashing, `PyJWT` access tokens, SHA-256 hashed refresh tokens |
| `app/core/rate_limit.py` | Thread-safe sliding-window rate limiter for auth & AI endpoints |
| `app/core/deps.py` | Bearer JWT auth guard, DB session, storage & AI service providers |
| `app/db/session.py` | SQLAlchemy engine & session factory (SQLite dev with FK enforcement; PostgreSQL prod) |
| `app/models/entities.py` | `User`, `RefreshToken`, `Analysis`, `ChatMessage` tables with `ON DELETE CASCADE` |
| `app/schemas/` | Pydantic contracts for auth, REST responses, and Gemini structured JSON output |
| `app/services/image_validator.py` | Pillow verification, decompression-bomb guard, EXIF strip, thumbnailing |
| `app/services/storage_service.py` | Path-traversal-safe private file storage (swappable for S3/R2) |
| `app/services/ai_service.py` | Real `google-genai` Interactions API client (`store=False`), prompt-injection delimiters, retries |
| `app/repositories/data_repo.py` | Strictly `user_id`-scoped queries preventing IDOR |
| `app/routers/` | `health.py`, `auth.py`, `users.py`, `analyses.py`, `chat.py` |
| `tests/` | `pytest` integration & security tests using an explicit `StubAIService` test double |
| `Dockerfile` & `render.yaml` | Ready for container deployment (non-root user) |
