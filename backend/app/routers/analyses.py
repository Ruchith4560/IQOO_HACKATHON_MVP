from __future__ import annotations

from fastapi import APIRouter, Depends, File, Form, HTTPException, Query, Response, UploadFile, status
from sqlalchemy import delete
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.core.deps import get_ai_service, get_current_user, get_storage_service
from app.core.rate_limit import rate_limiter
from app.db.session import get_db
from app.models.entities import Analysis, User
from app.repositories.data_repo import get_user_analysis, list_analysis_messages, list_user_analyses
from app.schemas.analysis import (
    AnalysisDetailResponse,
    AnalysisListResponse,
    AnalysisSummaryResponse,
    ChatMessageResponse,
    UpdateAnalysisRequest,
)
from app.services.ai_service import AIConfigurationError, AIServiceError, AIServiceProtocol
from app.services.image_validator import validate_and_sanitize_image
from app.services.storage_service import StorageService

router = APIRouter(prefix="/analyses", tags=["analyses"])


def _summary_from_model(item: Analysis) -> AnalysisSummaryResponse:
    return AnalysisSummaryResponse(
        id=item.id,
        title=item.title,
        category=item.category,
        summary=item.summary,
        is_saved=item.is_saved,
        image_url=f"/api/v1/analyses/{item.id}/image?variant=full",
        thumbnail_url=f"/api/v1/analyses/{item.id}/image?variant=thumb",
        created_at=item.created_at,
        updated_at=item.updated_at,
    )


def _detail_from_model(item: Analysis, messages: list) -> AnalysisDetailResponse:
    return AnalysisDetailResponse(
        id=item.id,
        title=item.title,
        category=item.category,
        ocr_text=item.ocr_text,
        summary=item.summary,
        extracted_facts=item.extracted_facts or [],
        insights=item.insights or [],
        suggested_questions=item.suggested_questions or [],
        uncertainty_note=item.uncertainty_note,
        safety_disclaimer=item.safety_disclaimer,
        model_used=item.model_used,
        is_saved=item.is_saved,
        image_url=f"/api/v1/analyses/{item.id}/image?variant=full",
        thumbnail_url=f"/api/v1/analyses/{item.id}/image?variant=thumb",
        created_at=item.created_at,
        updated_at=item.updated_at,
        messages=[ChatMessageResponse.model_validate(m) for m in messages],
    )


@router.post("", response_model=AnalysisDetailResponse, status_code=status.HTTP_201_CREATED)
def create_analysis(
    image: UploadFile = File(...),
    ocr_text: str = Form(default=""),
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
            detail="Rate limit reached for AI analysis. Please wait before scanning again.",
            headers={"Retry-After": str(retry_after)},
        )

    raw_bytes = image.file.read(settings.max_upload_bytes + 1)
    validated = validate_and_sanitize_image(raw_bytes, settings.max_upload_bytes)
    clean_ocr = (ocr_text or "").strip()[:20_000]

    # Call AI before persisting files so failed AI calls never leave orphan files on disk.
    try:
        ai_result = ai_service.analyze_image(
            image_bytes=validated.jpeg_bytes,
            mime_type=validated.mime_type,
            ocr_text=clean_ocr,
        )
    except AIConfigurationError as exc:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail=str(exc))
    except AIServiceError as exc:
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail=str(exc))

    image_key, thumb_key = storage.save_image_pair(
        user_id=current_user.id,
        image_bytes=validated.jpeg_bytes,
        thumbnail_bytes=validated.thumbnail_bytes,
    )

    try:
        analysis = Analysis(
            user_id=current_user.id,
            title=ai_result.title.strip()[:180],
            category=ai_result.category,
            image_storage_key=image_key,
            thumbnail_storage_key=thumb_key,
            ocr_text=clean_ocr,
            summary=ai_result.summary.strip(),
            extracted_facts=[fact.model_dump() for fact in ai_result.extracted_facts],
            insights=[insight.model_dump() for insight in ai_result.insights],
            suggested_questions=[q.strip() for q in ai_result.suggested_questions[:4] if q.strip()],
            uncertainty_note=ai_result.uncertainty_note,
            safety_disclaimer=ai_result.safety_disclaimer,
            model_used=ai_service.model_name,
            is_saved=True,
        )
        db.add(analysis)
        db.commit()
        db.refresh(analysis)
    except Exception:
        db.rollback()
        storage.delete_keys([image_key, thumb_key])
        raise

    return _detail_from_model(analysis, [])


@router.get("", response_model=AnalysisListResponse)
def list_analyses(
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
    category: str | None = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    rows, total = list_user_analyses(db, current_user.id, limit=limit, offset=offset, category=category)
    return AnalysisListResponse(
        items=[_summary_from_model(row) for row in rows],
        total=total,
        limit=limit,
        offset=offset,
    )


@router.get("/{analysis_id}", response_model=AnalysisDetailResponse)
def get_analysis(
    analysis_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    analysis = get_user_analysis(db, current_user.id, analysis_id)
    if analysis is None:
        # Always return 404 (not 403) so IDs belonging to other users cannot be probed.
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Analysis not found.")
    messages = list_analysis_messages(db, current_user.id, analysis.id)
    return _detail_from_model(analysis, messages)


@router.get("/{analysis_id}/image")
def get_analysis_image(
    analysis_id: str,
    variant: str = Query(default="full", pattern="^(full|thumb)$"),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    storage: StorageService = Depends(get_storage_service),
):
    analysis = get_user_analysis(db, current_user.id, analysis_id)
    if analysis is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Image not found.")

    key = analysis.thumbnail_storage_key if variant == "thumb" else analysis.image_storage_key
    data = storage.read_bytes(key)
    if data is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Stored image missing.")

    return Response(
        content=data,
        media_type="image/jpeg",
        headers={"Cache-Control": "private, max-age=3600"},
    )


@router.patch("/{analysis_id}", response_model=AnalysisDetailResponse)
def update_analysis(
    analysis_id: str,
    payload: UpdateAnalysisRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    analysis = get_user_analysis(db, current_user.id, analysis_id)
    if analysis is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Analysis not found.")

    if payload.title is not None:
        analysis.title = payload.title.strip()
    if payload.is_saved is not None:
        analysis.is_saved = payload.is_saved
    db.commit()
    db.refresh(analysis)
    messages = list_analysis_messages(db, current_user.id, analysis.id)
    return _detail_from_model(analysis, messages)


@router.delete("/{analysis_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_analysis(
    analysis_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    storage: StorageService = Depends(get_storage_service),
):
    analysis = get_user_analysis(db, current_user.id, analysis_id)
    if analysis is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Analysis not found.")

    keys = [analysis.image_storage_key, analysis.thumbnail_storage_key]
    db.delete(analysis)
    db.commit()
    storage.delete_keys(keys)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.delete("", status_code=status.HTTP_204_NO_CONTENT)
def clear_all_analyses(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    storage: StorageService = Depends(get_storage_service),
):
    db.execute(delete(Analysis).where(Analysis.user_id == current_user.id))
    db.commit()
    storage.delete_user_folder(current_user.id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
