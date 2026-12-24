from __future__ import annotations

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.entities import Analysis, ChatMessage


def list_user_analyses(
    db: Session,
    user_id: str,
    limit: int = 20,
    offset: int = 0,
    category: str | None = None,
) -> tuple[list[Analysis], int]:
    """Always filters by user_id to prevent cross-user data access (IDOR)."""
    filters = [Analysis.user_id == user_id]
    if category:
        filters.append(Analysis.category == category.upper())

    total = db.scalar(select(func.count(Analysis.id)).where(*filters)) or 0
    rows = db.scalars(
        select(Analysis)
        .where(*filters)
        .order_by(Analysis.created_at.desc())
        .limit(limit)
        .offset(offset)
    ).all()
    return list(rows), int(total)


def get_user_analysis(db: Session, user_id: str, analysis_id: str) -> Analysis | None:
    return db.scalar(
        select(Analysis).where(Analysis.id == analysis_id, Analysis.user_id == user_id)
    )


def list_analysis_messages(db: Session, user_id: str, analysis_id: str) -> list[ChatMessage]:
    rows = db.scalars(
        select(ChatMessage)
        .where(ChatMessage.analysis_id == analysis_id, ChatMessage.user_id == user_id)
        .order_by(ChatMessage.created_at.asc())
    ).all()
    return list(rows)
