# SnapSense AI — Architecture

## System Overview
SnapSense AI uses a two-tier modular architecture:
- **Android Client (`android/`):** Kotlin, Jetpack Compose, CameraX, Android Photo Picker, on-device ML Kit OCR, optional SpeechRecognizer/TextToSpeech, Retrofit/OkHttp.
- **Backend API (`backend/`):** Python FastAPI modular monolith owning authentication, user isolation, image sanitization, private storage, and all Gemini API calls (`gemini-4-hydrogen` via `google-genai` Interactions API).

## Why Keys Never Live on Android
Any string embedded in an APK can be extracted within seconds. Keeping `GEMINI_API_KEY` solely in backend environment variables protects billing, enables per-user rate limits, and enforces upload validation before spending AI tokens.

## Request & Analysis Pipeline
1. User captures or selects an image on Android.
2. `ImageCompressor` validates MIME type, applies EXIF rotation, downscales to `<= 1280px`, and JPEG-compresses toward `<= 600 KB`.
3. `OcrProcessor` (ML Kit on-device) extracts line-structured text locally.
4. Client sends compressed image + optional OCR text with `Authorization: Bearer <jwt>` to `POST /api/v1/analyses`.
5. Backend verifies JWT, checks rate limit, re-validates & re-encodes image with Pillow (stripping metadata + creating 320px thumbnail), calls Gemini with delimited untrusted text and `store=False`, validates JSON with Pydantic, saves images + metadata, and returns structured results.
6. Every subsequent read, image fetch, rename, chat turn, or delete checks `user_id == current_user.id` and returns `404` on mismatch to avoid resource ID probing.
