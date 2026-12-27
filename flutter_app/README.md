# SnapSense AI — Flutter Android App

Cross-platform Flutter Android client for **SnapSense AI**, connected directly to the existing FastAPI backend (`/api/v1`).

## Features
- **Auth & Sessions:** Sign in / Create Account, secure token storage (`flutter_secure_storage`), automatic JWT refresh token rotation, and live backend health status.
- **Configurable Backend URL:** Change the API server URL directly from the Sign In screen or Settings (no rebuild needed for LAN testing or Render URLs).
- **Camera & Gallery Capture:** Uses `image_picker` with EXIF-safe JPEG compression (`flutter_image_compress`).
- **On-Device OCR:** Extracts text locally via `google_mlkit_text_recognition` before uploading (editable before analysis).
- **Structured Results:** Full authorized image viewing, category badge, safety disclaimer & uncertainty banners, plain-English summary, Key Facts (source & confidence), Smart Insights (Direct vs Insight), and copyable OCR text.
- **Ask AI Follow-Up Chat:** Grounded follow-up Q&A with suggested chips, editable Speech-to-Text (`speech_to_text`), and Text-to-Speech (`flutter_tts`).
- **History & Settings:** Category-filtered history, rename/delete/clear all, System/Light/Dark themes, auto-TTS replies toggle, and cascading account deletion.

## Architecture
Follows MVVM + Repository separation under `lib/`:
- `lib/data/models/` — Typed Dart models matching FastAPI Pydantic schemas
- `lib/data/services/` — `ApiClient`, `TokenStorage`, `ImageService`, `OcrService`, `VoiceService`
- `lib/data/repositories/` — `AuthRepository`, `AnalysisRepository`
- `lib/ui/core/` — Material 3 theme, `GoRouter` navigation, shared widgets
- `lib/ui/features/` — `auth`, `home`, `analysis`, `history`, `settings`

## Toolchain Target
- **Flutter:** `3.50.4` (stable) with decoupled `material_ui: ^1.14.0`
- **Dart:** `3.14.4` (`sdk: ">=3.13.0 <4.0.0"`)
- **Android:** AGP `9.3.1` · Gradle `9.5.0` · Kotlin `2.4.20` · `compileSdk` / `targetSdk` `36` · `minSdk` `24` (via `flutter.*` Gradle properties; `android.newDsl=false`, `android.builtInKotlin=false`)
- **Key Packages:** `go_router: ^18.2.1`, `flutter_secure_storage: ^11.2.0`, `google_mlkit_text_recognition: ^1.0.3`, `speech_to_text: ^7.5.0`, `flutter_tts: ^4.2.5`, `image_picker: ^1.2.4`, `flutter_image_compress: ^2.5.1`, `http: ^1.7.0`, `intl: ^0.20.2`
- **Lints:** `flutter_lints: ^6.0.0`

## Run Locally
```powershell
cd flutter_app
flutter pub get
flutter analyze
flutter test
# Android emulator (points to host PC localhost:8000)
flutter run
# Physical phone or deployed Render backend
flutter run --dart-define=API_BASE_URL=https://YOUR-API.onrender.com
```

## Build Installable APK via GitHub Actions
Push changes to GitHub and open **Actions → Build Flutter Android APK → Run workflow** (optionally pass `api_base_url`, e.g. `https://YOUR-API.onrender.com`). Download the `SnapSenseAI-Flutter-debug-apk` artifact and install it on your Android phone.
