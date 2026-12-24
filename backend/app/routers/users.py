from fastapi import APIRouter, Depends, Response, status
from sqlalchemy.orm import Session

from app.core.deps import get_current_user, get_storage_service
from app.db.session import get_db
from app.models.entities import User
from app.schemas.auth import UpdateProfileRequest, UserProfileResponse
from app.services.storage_service import StorageService

router = APIRouter(prefix="/users", tags=["users"])


@router.get("/me", response_model=UserProfileResponse)
def get_me(current_user: User = Depends(get_current_user)):
    return current_user


@router.patch("/me", response_model=UserProfileResponse)
def update_me(
    payload: UpdateProfileRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if payload.full_name is not None:
        current_user.full_name = payload.full_name.strip()
    if payload.voice_responses_enabled is not None:
        current_user.voice_responses_enabled = payload.voice_responses_enabled
    if payload.theme_preference is not None:
        current_user.theme_preference = payload.theme_preference
    db.commit()
    db.refresh(current_user)
    return current_user


@router.delete("/me", status_code=status.HTTP_204_NO_CONTENT)
def delete_me(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    storage: StorageService = Depends(get_storage_service),
):
    user_id = current_user.id
    # Cascades delete refresh_tokens, analyses, and chat_messages automatically.
    db.delete(current_user)
    db.commit()
    storage.delete_user_folder(user_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
