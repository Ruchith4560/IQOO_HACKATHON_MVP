# Learning Notes — SnapSense AI

Key concepts built into this codebase that you should read and trace yourself:

1. **Bounds-First Image Decoding (`ImageCompressor.kt`):** Reading `inJustDecodeBounds = true` before decoding prevents `OutOfMemoryError` on 50 MP photos.
2. **EXIF Rotation & Privacy Stripping (`ImageCompressor.kt` & `image_validator.py`):** Smartphone cameras store sideways pixels plus an EXIF orientation tag (and GPS location!). Transposing pixels and re-encoding to clean JPEG fixes orientation *and* removes GPS metadata.
3. **Zero-Permission Gallery (`HomeScreen.kt`):** `ActivityResultContracts.PickVisualMedia` lets users share one chosen photo without granting `READ_MEDIA_IMAGES`.
4. **JWT + Hashed Refresh Token Rotation (`auth.py` & `security.py`):** Short-lived access tokens limit blast radius; opaque refresh tokens stored as SHA-256 hashes are rotated on every refresh so stolen tokens get rejected on reuse.
5. **IDOR Defense Returning `404` (`data_repo.py` & `analyses.py`):** Scoping every DB query with `user_id == current_user.id` and returning `404` instead of `403` prevents probing whether another user's ID exists.
6. **Prompt-Injection Defense (`ai_service.py`):** Wrapping untrusted OCR text in delimiters and escaping closing tags prevents photographed text from overriding system instructions.

## Suggested Independent Exercises
- Add a **"percentage saved"** badge on `PreviewScreen.kt` (guarding `originalBytes <= 0`).
- Add a **rename title** dialog inside `AnalysisResultScreen.kt` calling `SnapSenseRepository.renameAnalysis`.
- Write a `pytest` test asserting `MEDICINE_LABEL` always includes `safety_disclaimer`.
