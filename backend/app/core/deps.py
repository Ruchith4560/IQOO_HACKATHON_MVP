from __future__ import annotations

import jwt
from fastapi import Depends, HTTPException, Request, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.core.security import decode_access_token
from app.db.session import get_db
from app.models.entities import User
from app.services.ai_service import AIServiceProtocol, GeminiAIService
from app.services.storage_service import LocalPrivateStorageService, StorageService

bearer_scheme = HTTPBearer(auto_error=False)


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> User:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Authentication required.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    try:
        payload = decode_access_token(
            credentials.credentials, settings.jwt_secret_key, settings.jwt_algorithm
        )
        user_id = str(payload["sub"])
    except jwt.PyJWTError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired access token.",
            headers={"WWW-Authenticate": "Bearer"},
        )

    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Account not found.",
        )
    return user


def get_storage_service(settings: Settings = Depends(get_settings)) -> StorageService:
    return LocalPrivateStorageService(settings.storage_path)


def get_ai_service(settings: Settings = Depends(get_settings)) -> AIServiceProtocol:
    return GeminiAIService(settings)


def client_ip(request: Request) -> str:
    return request.client.host if request.client else "unknown"
