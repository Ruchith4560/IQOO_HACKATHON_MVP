import os
import tempfile
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.core.config import Settings, get_settings
from app.core.deps import get_ai_service, get_storage_service
from app.core.rate_limit import rate_limiter
from app.db.session import Base
from app.main import create_app
from app.schemas.ai import ChatAnswerOutput, ExtractedFact, SmartInsight, StructuredAnalysisOutput
from app.services.ai_service import AIConfigurationError
from app.services.storage_service import LocalPrivateStorageService
from sqlalchemy import create_engine, event
from sqlalchemy.orm import sessionmaker


class StubAIService:
    """Deterministic test double used ONLY in pytest (never imported in production)."""

    model_name = "gemini-4-hydrogen-test-stub"

    def __init__(self, fail_unconfigured: bool = False) -> None:
        self.fail_unconfigured = fail_unconfigured
        self.last_ocr_text: str = ""
        self.last_question: str = ""
        self.last_history: list[dict[str, str]] = []

    def analyze_image(self, image_bytes: bytes, mime_type: str, ocr_text: str) -> StructuredAnalysisOutput:
        if self.fail_unconfigured:
            raise AIConfigurationError("GEMINI_API_KEY is not configured on the backend.")
        self.last_ocr_text = ocr_text
        return StructuredAnalysisOutput(
            title="Campus Hackathon Notice",
            category="NOTICE",
            summary="A campus hackathon notice announcing registration details.",
            extracted_facts=[
                ExtractedFact(
                    label="Registration Deadline",
                    value="15 Jan 2027",
                    source="VISIBLE_TEXT",
                    confidence="HIGH",
                )
            ],
            insights=[
                SmartInsight(
                    title="Action Required",
                    detail="Register your team before the deadline.",
                    is_inference=False,
                )
            ],
            suggested_questions=["Is there a fee?", "Who can participate?"],
            uncertainty_note=None,
            safety_disclaimer=None,
        )

    def answer_followup(
        self,
        image_bytes: bytes,
        mime_type: str,
        ocr_text: str,
        summary: str,
        history: list[dict[str, str]],
        question: str,
    ) -> ChatAnswerOutput:
        if self.fail_unconfigured:
            raise AIConfigurationError("GEMINI_API_KEY is not configured on the backend.")
        self.last_question = question
        self.last_history = history
        return ChatAnswerOutput(
            answer="The deadline listed on the notice is 15 Jan 2027.",
            uncertainty_flag="NONE",
            suggested_followups=["Where is the venue?"],
        )


@pytest.fixture()
def test_env(tmp_path: Path):
    rate_limiter.reset()
    db_file = tmp_path / "test_snapsense.db"
    upload_dir = tmp_path / "uploads"

    test_settings = Settings(
        app_env="test",
        database_url=f"sqlite:///{db_file}",
        jwt_secret_key="test-secret-key-that-is-longer-than-32-characters",
        local_storage_dir=str(upload_dir),
        rate_limit_auth_per_minute=20,
        rate_limit_ai_per_minute=20,
    )
    engine = create_engine(test_settings.database_url, connect_args={"check_same_thread": False})

    @event.listens_for(engine, "connect")
    def _fk(conn, _rec):
        cur = conn.cursor()
        cur.execute("PRAGMA foreign_keys=ON")
        cur.close()

    Base.metadata.create_all(bind=engine)
    TestingSession = sessionmaker(bind=engine, autocommit=False, autoflush=False)

    stub_ai = StubAIService()
    storage = LocalPrivateStorageService(upload_dir)

    from app.db.session import get_db

    app = create_app()

    def _override_db():
        db = TestingSession()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = _override_db
    app.dependency_overrides[get_settings] = lambda: test_settings
    app.dependency_overrides[get_ai_service] = lambda: stub_ai
    app.dependency_overrides[get_storage_service] = lambda: storage

    with TestClient(app) as client:
        yield client, stub_ai, storage, test_settings, app

    Base.metadata.drop_all(bind=engine)
    engine.dispose()
