from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field


class ChatMessageResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    analysis_id: str
    role: str
    content: str
    uncertainty_flag: str | None = None
    created_at: datetime


class AnalysisSummaryResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    title: str
    category: str
    summary: str
    is_saved: bool
    image_url: str
    thumbnail_url: str
    created_at: datetime
    updated_at: datetime


class AnalysisDetailResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    title: str
    category: str
    ocr_text: str
    summary: str
    extracted_facts: list[dict]
    insights: list[dict]
    suggested_questions: list[str]
    uncertainty_note: str | None = None
    safety_disclaimer: str | None = None
    model_used: str
    is_saved: bool
    image_url: str
    thumbnail_url: str
    created_at: datetime
    updated_at: datetime
    messages: list[ChatMessageResponse] = Field(default_factory=list)


class AnalysisListResponse(BaseModel):
    items: list[AnalysisSummaryResponse]
    total: int
    limit: int
    offset: int


class UpdateAnalysisRequest(BaseModel):
    title: str | None = Field(default=None, min_length=1, max_length=180)
    is_saved: bool | None = None


class AskQuestionRequest(BaseModel):
    question: str = Field(min_length=2, max_length=1000)


class AskQuestionResponse(BaseModel):
    user_message: ChatMessageResponse
    assistant_message: ChatMessageResponse
    suggested_followups: list[str] = Field(default_factory=list)
