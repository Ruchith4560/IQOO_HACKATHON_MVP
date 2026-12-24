from __future__ import annotations

import shutil
import uuid
from pathlib import Path
from typing import Protocol


class StorageService(Protocol):
    def save_image_pair(
        self, user_id: str, image_bytes: bytes, thumbnail_bytes: bytes
    ) -> tuple[str, str]: ...

    def read_bytes(self, storage_key: str) -> bytes | None: ...

    def delete_keys(self, storage_keys: list[str]) -> None: ...

    def delete_user_folder(self, user_id: str) -> None: ...


class LocalPrivateStorageService:
    """Stores images in a private server directory (NOT publicly served).

    Every path is validated to stay inside `base_dir` to prevent path traversal.
    Swap this class with an S3 / Cloudflare R2 implementation for horizontal scaling.
    """

    def __init__(self, base_dir: Path) -> None:
        self.base_dir = base_dir.resolve()
        self.base_dir.mkdir(parents=True, exist_ok=True)

    def _safe_resolve(self, storage_key: str) -> Path:
        candidate = (self.base_dir / storage_key).resolve()
        if not candidate.is_relative_to(self.base_dir):
            raise ValueError("Invalid storage key path.")
        return candidate

    def save_image_pair(
        self, user_id: str, image_bytes: bytes, thumbnail_bytes: bytes
    ) -> tuple[str, str]:
        item_id = str(uuid.uuid4())
        image_key = f"users/{user_id}/{item_id}.jpg"
        thumb_key = f"users/{user_id}/{item_id}_thumb.jpg"

        image_path = self._safe_resolve(image_key)
        thumb_path = self._safe_resolve(thumb_key)
        image_path.parent.mkdir(parents=True, exist_ok=True)

        image_path.write_bytes(image_bytes)
        thumb_path.write_bytes(thumbnail_bytes)
        return image_key, thumb_key

    def read_bytes(self, storage_key: str) -> bytes | None:
        path = self._safe_resolve(storage_key)
        if not path.is_file():
            return None
        return path.read_bytes()

    def delete_keys(self, storage_keys: list[str]) -> None:
        for key in storage_keys:
            try:
                path = self._safe_resolve(key)
                if path.is_file():
                    path.unlink()
            except ValueError:
                continue

    def delete_user_folder(self, user_id: str) -> None:
        try:
            user_dir = self._safe_resolve(f"users/{user_id}")
            if user_dir.is_dir():
                shutil.rmtree(user_dir, ignore_errors=True)
        except ValueError:
            return
