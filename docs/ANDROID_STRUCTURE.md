# Android Structure (`android/app/src/main/java/com/snapsense/ai/`)

> **Build Status:** Complete MVP screens & networking layers written. Not yet compiled with Gradle because Android Studio / SDK was not found at the default Windows path on this machine.

| File | Responsibility |
|---|---|
| `MainActivity.kt` | Hosts `SnapSenseTheme` (light/dark/system) and `SnapSenseNavHost` |
| `ui/MainViewModel.kt` | Coordinates auth, onboarding, OCR + upload + AI analysis, chat, history, settings |
| `ui/navigation/SnapSenseNavHost.kt` | Navigation across `onboarding`, `auth`, `home`, `camera`, `preview`, `result`, `chat`, `history`, `settings` |
| `ui/theme/` | Material 3 palette, typography, and theme wrapper |
| `ui/screens/onboarding/OnboardingScreen.kt` | 3-point product intro shown on first launch |
| `ui/screens/auth/AuthScreen.kt` | Login / register form with client-side validation |
| `ui/screens/home/HomeScreen.kt` | Scan Now, zero-permission Photo Picker, use cases, recent analyses |
| `ui/screens/camera/CameraScreen.kt` | CameraX preview, capture, flash/torch guard, permission rationale & fallback |
| `ui/screens/preview/PreviewScreen.kt` | Image preview, compression stats, OCR+AI progress indicator, Retake/Retry |
| `ui/screens/analysis/AnalysisResultScreen.kt` | Image, category, safety disclaimer, uncertainty note, facts vs insights, copyable OCR, TTS |
| `ui/screens/chat/ChatScreen.kt` | Grounded follow-up Q&A, chips, editable STT mic input, TTS playback |
| `ui/screens/history/HistoryScreen.kt` | Category filters, authenticated thumbnails, open/delete/clear all |
| `ui/screens/settings/SettingsScreen.kt` | Profile, theme, voice toggle, privacy summary, logout, delete account |
| `ui/screens/capture/CaptureViewModel.kt` | Shared capture/compression `StateFlow` and temp file cleanup |
| `data/local/AppPrefs.kt` | Private `MODE_PRIVATE` session token & UI preference storage |
| `data/remote/` | `ApiModels.kt`, `SnapSenseApi.kt`, `ApiClient.kt` (auth interceptor + Coil ImageLoader) |
| `data/repository/SnapSenseRepository.kt` | API calls, error extraction, single refresh-token rotation retry |
| `platform/camera/ImageCompressor.kt` | MIME check, bounds-first decode, EXIF rotate, max `1280px` resize, JPEG `<= 600 KB` |
| `platform/ocr/OcrProcessor.kt` | On-device Google ML Kit text recognition preserving blocks & lines |
| `platform/voice/VoiceManager.kt` | Optional Android `SpeechRecognizer` (STT) + `TextToSpeech` (TTS) |
