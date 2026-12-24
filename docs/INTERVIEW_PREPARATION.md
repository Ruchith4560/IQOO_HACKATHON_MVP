# Interview Preparation Guide — SnapSense AI

Practice answering these questions using the *actual code* in this repository (do not memorize scripts):

1. **What problem does SnapSense AI solve?** Everyday users struggle with dense notices, bills, medicine labels, and textbooks; SnapSense turns a photo into extracted text, grounded summaries, and follow-up Q&A.
2. **Why isn't the Gemini API key inside the Android app?** APKs are trivially decompiled. Backend-only keys protect billing, enable rate limits, and enforce upload validation.
3. **Why combine ML Kit OCR with a multimodal vision model?** ML Kit runs free/offline for fast printed text copying; Gemini handles visual layout, handwriting, products, and reasoning.
4. **How do you prevent IDOR vulnerabilities?** Every repository query filters by `current_user.id`, and unauthorized lookups return `404`.
5. **How do you defend against malicious uploads?** Backend ignores filename extensions, verifies pixels with Pillow, limits size (5 MB) and pixel count, re-encodes to JPEG, and saves keys safely inside `uploads/` via `is_relative_to`.
6. **How do you mitigate prompt injection from scanned documents?** OCR text is escaped and delimited as `<UNTRUSTED_EXTRACTED_TEXT>` with system instructions forbidding obedience to embedded text.
7. **How is refresh token security handled?** Refresh tokens are random opaque strings stored only as SHA-256 hashes and rotated/revoked on refresh or logout.
8. **What are the current limitations & next upgrades?** In-memory rate limiter → Redis; local disk storage → S3/R2; Android `AppPrefs` tokens → Android Keystore wrapper; add Room offline cache and live device QA.
