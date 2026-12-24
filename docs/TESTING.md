# Testing Report — SnapSense AI

## Backend Automated Tests (`pytest`)
Command run inside `backend/`:
```powershell
.\.venv\Scripts\pytest.exe -v
```
**Verified Results (Python 3.14.6, pytest 9.2.0):**
- `test_health_and_security_headers` — PASSED
- `test_auth_lifecycle_and_refresh_rotation` — PASSED
- `test_unauthenticated_access_rejected` — PASSED
- `test_upload_validation_blocks_fake_and_oversized_images` — PASSED
- `test_missing_api_key_returns_503_not_fake_answer` — PASSED
- `test_full_analysis_chat_and_idor_isolation` — PASSED
- `test_prompt_injection_delimiter_escapes_closing_tags` — PASSED
- `test_rate_limiting_blocks_abuse` — PASSED

Summary: **8 passed** (fixed Starlette `HTTP_413_CONTENT_TOO_LARGE` deprecation warning afterward).

## Manual QA Still Needed on Your Machine
1. **Live Gemini API Test:** Add your real `GEMINI_API_KEY` to `backend/.env`, start `uvicorn app.main:app --reload`, open `/docs`, and test `POST /api/v1/analyses` with real notices/receipts/labels.
2. **Android Build & Device QA:** Android Studio / SDK was not installed in the default Windows paths here, so Gradle build, CameraX capture, ML Kit OCR, SpeechRecognizer/TTS, and end-to-end phone testing have **not** been executed yet.
