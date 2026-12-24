from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.core.deps import get_ai_service, get_current_user, get_storage_service
from app.core.rate_limit import rate_limiter
from app.db.session import get_db
from app.models.entities import ChatMessage, User
from app.repositories.data_repo import get_user_analysis, list_analysis_messages
from app.schemas.analysis import AskQuestionRequest, AskQuestionResponse, ChatMessageResponse
from app.services.ai_service import AIConfigurationError, AIServiceError, AIServiceProtocol
from app.services.storage_service import StorageService

router = APIRouter(prefix="/analyses/{analysis_id}/messages", tags=["chat"])


@router.get("", response_model=list[ChatMessageResponse])
def get_messages(
    analysis_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    analysis = get_user_analysis(db, current_user.id, analysis_id)
    if analysis is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Analysis not found.")
    return list_analysis_messages(db, current_user.id, analysis.id)


@router.post("", response_model=AskQuestionResponse, status_code=status.HTTP_201_CREATED)
def ask_followup(
    analysis_id: str,
    payload: AskQuestionRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
    storage: StorageService = Depends(get_storage_service),
    ai_service: AIServiceProtocol = Depends(get_ai_service),
):
    allowed, retry_after = rate_limiter.allow(
        f"ai:{current_user.id}", settings.rate_limit_ai_per_minute
    )
    if not allowed:
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Rate limit reached. Please wait before asking another question.",
            headers={"Retry-After": str(retry_after)},
        )

    analysis = get_user_analysis(db, current_user.id, analysis_id)
    if analysis is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Analysis not found.")

    image_bytes = storage.read_bytes(analysis.image_storage_key)
    if image_bytes is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Original image is no longer available for this analysis.",
        )

    prior_rows = list_analysis_messages(db, current_user.id, analysis.id)
    history = [{"role": row.role, "content": row.content} for row in prior_rows]
    question = payload.question.strip()

    try:
        ai_answer = ai_service.answer_followup(
            image_bytes=image_bytes,
            mime_type="image/jpeg",
            ocr_text=analysis.ocr_text,
            summary=analysis.summary,
            history=history,
            question=question,
        )
    except AIConfigurationError as exc:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail=str(exc))
    except AIServiceError as exc:
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail=str(exc))

    user_msg = ChatMessage(
        analysis_id=analysis.id,
        user_id=current_user.id,
        role="user",
        content=question,
    )
    assistant_msg = ChatMessage(
        analysis_id=analysis.id,
        user_id=current_user.id,
        role="assistant",
        content=ai_answer.answer.strip(),
        uncertainty_flag=ai_answer.uncertainty_flag,
    )
    db.add_all([user_msg, assistant_msg])
    db.commit()
    db.refresh(user_msg)
    db.refresh(assistant_msg)

    return AskQuestionResponse(
        user_message=ChatMessageResponse.model_validate(user_msg),
        assistant_message=ChatMessageResponse.model_validate(assistant_msg),
        suggested_followups=[q.strip() for q in ai_answer.suggested_followups[:3] if q.strip()],
    )
