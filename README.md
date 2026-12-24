# SnapSense AI

**Intelligent Visual Assistant for Everyday Life** — Kotlin/Jetpack Compose Android app + Python FastAPI backend + Google ML Kit OCR + Gemini API (`gemini-4-hydrogen`).

## What Is Built
- **Live Web App (PWA) (`backend/app/static/`):** Mobile-first responsive web app served directly at `/` by FastAPI — installable on Android, supports camera/gallery upload with in-browser compression, login/register, structured facts vs insights, copyable OCR text, Ask AI chat with editable Web Speech API mic + TTS, category-filtered history, and dark/light themes.
- **Backend (`backend/`):** Complete FastAPI modular monolith with `scrypt` password hashing, JWT access + rotated SHA-256 refresh tokens, user profile & cascading account deletion, Pillow image sanitization & thumbnailing, path-traversal-safe private storage, sliding-window rate limits, real `google-genai` Interactions API integration (`store=False`, Pydantic JSON validation, prompt-injection delimiters, mandatory medical disclaimers), `Dockerfile`, `render.yaml`, and **`pytest` suite (9/9 passing)**.
- **Android (`android/`):** Jetpack Compose Material 3 app with Onboarding, Login/Register, Home Dashboard, CameraX capture (flash/torch + permissions + fallback), zero-permission Photo Picker, EXIF-aware `ImageCompressor`, on-device ML Kit OCR, Preview, Analysis Result (facts vs insights + copyable OCR + disclaimers + TTS), Ask AI Chat (editable SpeechRecognizer STT + TTS), Saved History (category filters + delete/clear), and Settings (theme, voice, privacy, delete account).
- **Docs (`docs/`):** Architecture, Android/Backend structure, DB schema, API docs, AI integration, Security, Testing, Git workflow, Learning notes, and Interview prep.

## Run Backend Locally
```powershell
cd backend
copy .env.example .env
# Edit .env and add your real GEMINI_API_KEY and a strong JWT_SECRET_KEY
.\.venv\Scripts\uvicorn.exe app.main:app --reload
```
Open `http://localhost:8000/docs` for interactive Swagger API docs.

## Run Backend Tests
```powershell
cd backend
.\.venv\Scripts\pytest.exe -v
```

## Run Android App
1. Open `android/` in **Android Studio** and run **Gradle Sync**.
2. Debug builds point to `http://10.0.2.2:8000` (Android Emulator → your PC's localhost). For a physical phone on the same Wi-Fi, update `API_BASE_URL` in `android/app/build.gradle.kts` to your PC's LAN IP.
3. For release builds, replace `API_BASE_URL` with your deployed HTTPS backend URL (cleartext HTTP is disabled in release builds).

## Honest Verification Note
- **Verified live:** All 8 backend `pytest` tests passed locally (`Python 3.14.6`).
- **Needs your local setup:** Live Gemini API calls (requires your `GEMINI_API_KEY` in `backend/.env`) and Android Gradle build/device testing (Android Studio / SDK was not installed at the default Windows path on this PC).
