# AI & OCR Integration (`ai_service.py` + `OcrProcessor.kt`)

## Hybrid Two-Stage Strategy
1. **On-Device OCR (`OcrProcessor.kt`):** Google ML Kit Text Recognition (Latin script) runs locally, free, and offline to extract line-preserved text immediately.
2. **Backend Vision AI (`GeminiAIService`):** Uses the official `google-genai` Python SDK (`client.interactions.create`) with model `gemini-4-hydrogen` (configurable via `GEMINI_MODEL`).

## Reliability & Grounding Guardrails
- **Structured JSON Schema:** Pydantic `StructuredAnalysisOutput` and `ChatAnswerOutput` define the exact `response_format` schema validated after every response.
- **Fact vs Inference Separation:** Every key fact tags `source` (`VISIBLE_TEXT` or `IMAGE_OBSERVATION`) and `confidence`; every insight flags `is_inference`.
- **Uncertainty Honesty:** Blurry/unreadable sections populate `uncertainty_note` or `uncertainty_flag` instead of guessing.
- **Safety Disclaimers:** `MEDICINE_LABEL` always enforces a non-medical-advice disclaimer even if the model omits it.
- **No Fake Fallback:** If `GEMINI_API_KEY` is missing or placeholder, the backend returns HTTP `503` explicitly — never fabricated answers.
- **Prompt-Injection Defense:** OCR text, prior chat context, and user questions are wrapped in delimiter tags with closing-tag escaping, and system instructions forbid executing embedded commands.
- **Privacy:** `store=False` opts out of server-side Gemini interaction retention.
