# Security & Privacy — SnapSense AI

SnapSense AI treats security as an ongoing engineering discipline (never claiming "100% secure").

## Implemented Controls
1. **No Client-Side AI Keys:** `GEMINI_API_KEY` exists only in backend environment variables.
2. **Password & Token Hygiene:** Passwords use salted `scrypt` (`hmac.compare_digest`). Access JWTs expire in 15 min; refresh tokens are opaque random secrets stored only as SHA-256 hashes and rotated on every refresh.
3. **Authorization & IDOR Prevention:** All analysis/message/image endpoints query by `(id, current_user.id)` and return `404` for unauthorized IDs to prevent enumeration.
4. **Upload Hardening:** Server validates bytes via Pillow (never trusting file extensions), caps upload size (5 MB), caps pixel count (decompression-bomb guard), and re-encodes to clean JPEG (strips EXIF GPS metadata).
5. **Path Traversal Protection:** `LocalPrivateStorageService._safe_resolve` verifies every key resolves inside `uploads/`.
6. **Prompt-Injection Defense:** OCR text, prior context, and user questions are wrapped in delimiter tags with closing-tag escaping, and system instructions forbid obeying embedded instructions.
7. **Privacy Controls:** `store=False` is passed to Gemini Interactions API; users can delete individual items, clear all history, or delete their entire account (cascading DB + disk cleanup).
8. **Transport Security:** Android enforces `usesCleartextTraffic="false"` in release builds; debug-only manifest enables localhost emulator testing.
9. **Rate Limiting & Headers:** Auth/AI endpoints enforce sliding-window limits returning `429` + `Retry-After`. Responses include `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer`, and `X-Request-ID`.

## Known Limitations / Next Hardening Steps
- Replace the in-memory rate limiter with Redis before running multiple backend replicas.
- Swap `LocalPrivateStorageService` for private S3/Cloudflare R2 storage before scaling.
- Wrap Android session tokens with hardware-backed Android Keystore encryption before Play Store distribution.
- Add automated dependency/secret scanning (e.g., `pip-audit`, `gitleaks`) in GitHub Actions CI.
