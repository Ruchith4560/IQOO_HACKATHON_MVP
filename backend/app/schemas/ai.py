from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field

AnalysisCategory = Literal[
    "DOCUMENT",
    "NOTICE",
    "RECEIPT",
    "PRODUCT",
    "EDUCATIONAL",
    "MEDICINE_LABEL",
    "TIMETABLE",
    "EVERYDAY_OBJECT",
    "OTHER",
]


class ExtractedFact(BaseModel):
    label: str = Field(description="Short field name, e.g., Registration Deadline or Total Amount.")
    value: str = Field(description="Exact visible value from the image/OCR, or 'Not readable' if unclear.")
    source: Literal["VISIBLE_TEXT", "IMAGE_OBSERVATION"] = Field(
        description="VISIBLE_TEXT when directly printed/read; IMAGE_OBSERVATION for visual cues."
    )
    confidence: Literal["HIGH", "MEDIUM", "LOW"] = Field(
        description="Confidence based on sharpness and legibility."
    )


class SmartInsight(BaseModel):
    title: str = Field(description="Concise heading for the insight.")
    detail: str = Field(description="Clear plain-English explanation grounded in the image.")
    is_inference: bool = Field(
        description="True if derived/interpreted rather than directly printed in the image."
    )


class StructuredAnalysisOutput(BaseModel):
    """Exact JSON schema requested from Gemini for every image analysis."""

    title: str = Field(min_length=2, max_length=120, description="Short descriptive title for the image.")
    category: AnalysisCategory = Field(description="Best matching everyday category.")
    summary: str = Field(
        description="Clear 2-4 sentence plain-English summary strictly grounded in what is visible."
    )
    extracted_facts: list[ExtractedFact] = Field(
        default_factory=list,
        description="Important dates, amounts, names, headings, dosage text, or specs. Never invent values.",
    )
    insights: list[SmartInsight] = Field(
        default_factory=list,
        description="Actionable takeaways, simplified explanations, or study questions.",
    )
    suggested_questions: list[str] = Field(
        default_factory=list,
        description="Up to 4 short follow-up questions the user could ask about this image.",
    )
    uncertainty_note: str | None = Field(
        default=None,
        description="Explain any blurry, cropped, handwritten, or unreadable parts; null if clearly readable.",
    )
    safety_disclaimer: str | None = Field(
        default=None,
        description="Required for medicine labels, legal notices, or financial/tax documents; otherwise null.",
    )


class ChatAnswerOutput(BaseModel):
    answer: str = Field(description="Grounded answer referring only to visible facts and image context.")
    uncertainty_flag: Literal["NONE", "PARTIAL", "NOT_READABLE", "NOT_IN_IMAGE"] = Field(
        description="Indicate clearly when information is missing or unreadable."
    )
    suggested_followups: list[str] = Field(default_factory=list)
