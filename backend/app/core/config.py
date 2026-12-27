from functools import lru_cache
from pathlib import Path
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: str = "development"
    app_name: str = "SnapSense AI API"

    # SQLite default makes local zero-Docker development easy; use PostgreSQL in production.
    database_url: str = "sqlite:///./snapsense_dev.db"

    jwt_secret_key: str = "dev-only-change-this-secret-before-deployment-min-32-chars"
    jwt_algorithm: str = "HS256"
    jwt_access_token_expire_minutes: int = 15
    jwt_refresh_token_expire_days: int = 7

    cors_origins: str = "http://localhost:3000"

    gemini_api_key: str = ""
    gemini_model: str = "gemini-4-hydrogen"
    gemini_thinking_level: str = "low"
    gemini_timeout_seconds: int = 35
    gemini_max_retries: int = 1

    local_storage_dir: str = "uploads"
    max_upload_bytes: int = 5 * 1024 * 1024  # 5 MB

    rate_limit_auth_per_minute: int = 15
    rate_limit_ai_per_minute: int = 20

    @property
    def normalized_database_url(self) -> str:
        url = (self.database_url or "").strip()
        if not url:
            return "sqlite:///./snapsense_dev.db"
        if url.startswith("postgres://"):
            return "postgresql+psycopg://" + url[len("postgres://"):]
        if url.startswith("postgresql://"):
            return "postgresql+psycopg://" + url[len("postgresql://"):]
        return url

    @property
    def storage_path(self) -> Path:
        return Path(self.local_storage_dir).resolve()

    @property
    def cors_origin_list(self) -> list[str]:
        return [item.strip() for item in self.cors_origins.split(",") if item.strip()]


@lru_cache
def get_settings() -> Settings:
    return Settings()
