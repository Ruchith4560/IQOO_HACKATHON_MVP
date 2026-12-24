from fastapi import APIRouter, Depends

from app.core.config import Settings, get_settings

router = APIRouter(tags=["health"])


@router.get("/health")
def health_check(settings: Settings = Depends(get_settings)):
    raw_key = (settings.gemini_api_key or "").strip()
    ai_configured = bool(raw_key and not raw_key.startswith("REPLACE_WITH"))
    return {
        "status": "ok",
        "service": "snapsense-ai-api",
        "ai_configured": ai_configured,
        "model": settings.gemini_model,
    }
