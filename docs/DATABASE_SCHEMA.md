# Database Schema (`backend/app/models/entities.py`)

Works identically on **PostgreSQL** (production) and **SQLite** (local dev with `PRAGMA foreign_keys=ON`).

## Tables
- **`users`**: `id` (UUID PK), `email` (unique indexed), `full_name`, `password_hash`, `voice_responses_enabled`, `theme_preference`, `created_at`
- **`refresh_tokens`**: `id` (UUID PK), `user_id` (FK → `users.id` CASCADE), `token_hash` (unique SHA-256), `expires_at`, `revoked_at`, `created_at`
- **`analyses`**: `id` (UUID PK), `user_id` (FK → `users.id` CASCADE), `title`, `category`, `image_storage_key`, `thumbnail_storage_key`, `ocr_text`, `summary`, `extracted_facts` (JSON), `insights` (JSON), `suggested_questions` (JSON), `uncertainty_note`, `safety_disclaimer`, `model_used`, `is_saved`, `created_at`, `updated_at`
- **`chat_messages`**: `id` (UUID PK), `analysis_id` (FK → `analyses.id` CASCADE), `user_id` (FK → `users.id` CASCADE), `role`, `content`, `uncertainty_flag`, `created_at`

Raw image bytes are **never** stored inside database rows — only storage keys pointing to private object/file storage.
