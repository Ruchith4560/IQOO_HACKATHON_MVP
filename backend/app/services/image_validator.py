from __future__ import annotations

import io
from dataclasses import dataclass

from fastapi import HTTPException, status
from PIL import Image, ImageOps, UnidentifiedImageError

# Guard against decompression-bomb images exhausting server RAM.
Image.MAX_IMAGE_PIXELS = 25_000_000

_ALLOWED_FORMATS = {"JPEG", "PNG", "WEBP"}
_MAX_LONG_EDGE = 1280
_THUMB_LONG_EDGE = 320


@dataclass(frozen=True)
class ValidatedImage:
    jpeg_bytes: bytes
    thumbnail_bytes: bytes
    width: int
    height: int
    mime_type: str = "image/jpeg"


def validate_and_sanitize_image(raw_bytes: bytes, max_bytes: int) -> ValidatedImage:
    """Validate uploaded bytes strictly via Pillow (never trusting filename/extension).

    Re-encoding to clean RGB JPEG strips EXIF/GPS metadata and neutralizes
    trailing payloads disguised inside image files.
    """
    if not raw_bytes:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Uploaded image is empty.")

    if len(raw_bytes) > max_bytes:
        max_mb = round(max_bytes / (1024 * 1024), 1)
        raise HTTPException(
            status_code=status.HTTP_413_CONTENT_TOO_LARGE,
            detail=f"Image exceeds the maximum allowed size of {max_mb} MB.",
        )

    try:
        with Image.open(io.BytesIO(raw_bytes)) as img:
            detected_format = (img.format or "").upper()
            if detected_format not in _ALLOWED_FORMATS:
                raise HTTPException(
                    status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
                    detail="Unsupported image type. Upload JPEG, PNG, or WebP.",
                )
            img.load()
            clean = ImageOps.exif_transpose(img).convert("RGB")
    except HTTPException:
        raise
    except (UnidentifiedImageError, OSError, Image.DecompressionBombError, ValueError):
        raise HTTPException(
            status_code=status.HTTP_415_UNSUPPORTED_MEDIA_TYPE,
            detail="Invalid or corrupted image file.",
        )

    # Resize main image if larger than 1280px on its longest side.
    main_img = clean.copy()
    main_img.thumbnail((_MAX_LONG_EDGE, _MAX_LONG_EDGE), Image.Resampling.LANCZOS)
    main_buf = io.BytesIO()
    main_img.save(main_buf, format="JPEG", quality=85, optimize=True)

    # Generate compact thumbnail for fast history lists.
    thumb_img = clean.copy()
    thumb_img.thumbnail((_THUMB_LONG_EDGE, _THUMB_LONG_EDGE), Image.Resampling.LANCZOS)
    thumb_buf = io.BytesIO()
    thumb_img.save(thumb_buf, format="JPEG", quality=75, optimize=True)

    return ValidatedImage(
        jpeg_bytes=main_buf.getvalue(),
        thumbnail_bytes=thumb_buf.getvalue(),
        width=main_img.width,
        height=main_img.height,
    )
