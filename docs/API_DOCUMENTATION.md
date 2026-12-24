# API Documentation (`/api/v1`)

Interactive OpenAPI / Swagger UI is auto-generated at `http://localhost:8000/docs` when running the FastAPI server.

| Method | Path | Auth | Description |
|---|---|---|---|
| `GET` | `/api/v1/health` | Public | Liveness probe |
| `POST` | `/api/v1/auth/register` | Public | Create user, return access + refresh token pair (`201`, `409` duplicate) |
| `POST` | `/api/v1/auth/login` | Public | Verify credentials, issue token pair (`200`, `401`, `429`) |
| `POST` | `/api/v1/auth/refresh` | Refresh token | Rotate refresh token and issue new pair (`200`, `401`) |
| `POST` | `/api/v1/auth/logout` | Bearer | Revoke supplied refresh token (`204`) |
| `GET` | `/api/v1/users/me` | Bearer | Read profile and preferences |
| `PATCH` | `/api/v1/users/me` | Bearer | Update `full_name`, `theme_preference`, `voice_responses_enabled` |
| `DELETE` | `/api/v1/users/me` | Bearer | Delete account, cascade DB rows, remove stored image folder (`204`) |
| `POST` | `/api/v1/analyses` | Bearer | Multipart `image` + optional `ocr_text` → validate → Gemini analyze → save (`201`, `413`, `415`, `429`, `502`, `503`) |
| `GET` | `/api/v1/analyses` | Bearer | Paginated list (`limit`, `offset`, optional `category`) |
| `GET` | `/api/v1/analyses/{id}` | Bearer | Full detail + chat history (`404` if missing or owned by another user) |
| `GET` | `/api/v1/analyses/{id}/image?variant=full\|thumb` | Bearer | Authorized JPEG stream (`Cache-Control: private`) |
| `PATCH` | `/api/v1/analyses/{id}` | Bearer | Rename title or toggle `is_saved` |
| `DELETE` | `/api/v1/analyses/{id}` | Bearer | Delete single analysis, chats, and image pair (`204`) |
| `DELETE` | `/api/v1/analyses` | Bearer | Clear all history and image folder for current user (`204`) |
| `GET` | `/api/v1/analyses/{id}/messages` | Bearer | Fetch follow-up conversation for an analysis |
| `POST` | `/api/v1/analyses/{id}/messages` | Bearer | Ask a follow-up question grounded in image + OCR + history |
