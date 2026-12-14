import io
import time
from imagekitio import ImageKit
from PIL import Image, ImageOps

from app.core.config import get_settings

MAX_IMAGE_BYTES = 5 * 1024 * 1024  # 5 MB

settings = get_settings()

_imagekit_client: ImageKit | None = None
if settings.IMAGEKIT_PRIVATE_KEY and settings.IMAGEKIT_URL_ENDPOINT:
    _imagekit_client = ImageKit(private_key=settings.IMAGEKIT_PRIVATE_KEY)

_IK_PREFIX = "ik:"


def _has_transparency(img: Image.Image) -> bool:
    if img.mode in ("RGBA", "LA"):
        alpha = img.getchannel("A")
        extrema = alpha.getextrema()
        return extrema is not None and extrema[0] < 255
    if img.mode == "P" and "transparency" in img.info:
        return True
    return False


def compress_image_to_limit(
    file_bytes: bytes,
    max_bytes: int = MAX_IMAGE_BYTES,
) -> bytes:
    """Compress an image so it fits within ``max_bytes`` while preserving quality.

    Returns ``file_bytes`` unchanged when already within the limit.
    """
    if len(file_bytes) <= max_bytes:
        return file_bytes

    with Image.open(io.BytesIO(file_bytes)) as opened:
        img = ImageOps.exif_transpose(opened)
        has_alpha = _has_transparency(img)

        if has_alpha:
            if img.mode != "RGBA":
                img = img.convert("RGBA")
            target_format = "WEBP"
            save_kwargs: dict = {"method": 4}
        else:
            if img.mode != "RGB":
                img = img.convert("RGB")
            target_format = "JPEG"
            save_kwargs = {"optimize": True, "progressive": True}

        # First try reducing quality without resizing to preserve full resolution.
        for quality in (92, 88, 84, 80, 75, 70):
            buf = io.BytesIO()
            img.save(buf, format=target_format, quality=quality, **save_kwargs)
            data = buf.getvalue()
            if len(data) <= max_bytes:
                return data

        # If still above limit (e.g. very high pixel dimensions), downscale gradually.
        cur = img
        for _ in range(8):
            new_w = max(1, int(cur.width * 0.85))
            new_h = max(1, int(cur.height * 0.85))
            if new_w == cur.width and new_h == cur.height:
                break
            cur = cur.resize((new_w, new_h), Image.Resampling.LANCZOS)
            for quality in (86, 80, 74, 68):
                buf = io.BytesIO()
                cur.save(buf, format=target_format, quality=quality, **save_kwargs)
                data = buf.getvalue()
                if len(data) <= max_bytes:
                    return data

    raise ValueError("Unable to compress image below the 5 MB limit")


def _parse_ik_id(stored_id: str) -> tuple[str, str]:
    """Parse 'ik:<file_id>|<file_path>' into (file_id, file_path)."""
    raw = stored_id[len(_IK_PREFIX):]
    file_id, _, file_path = raw.partition("|")
    return file_id, file_path


def upload_profile_image(
    file_bytes: bytes,
    folder: str,
    public_id: str | None = None,
    overwrite: bool = False,
    is_private: bool = True,
) -> tuple[str, str]:
    """Upload an image to ImageKit and return (stored_id, url).

    ``stored_id`` is formatted as ``ik:<file_id>|<file_path>`` so both
    deletion (by ``file_id``) and signed URLs / overwriting (by ``file_path``)
    work without schema changes.
    """
    if _imagekit_client is None:
        raise RuntimeError("ImageKit is not configured. Set IMAGEKIT_PRIVATE_KEY and IMAGEKIT_URL_ENDPOINT.")

    file_bytes = compress_image_to_limit(file_bytes)

    norm_folder = "/" + folder.strip("/")
    target_folder = norm_folder
    file_name = f"img_{int(time.time() * 1000)}"
    use_unique = True
    overwrite_file = False

    if public_id:
        if public_id.startswith(_IK_PREFIX):
            _, old_path = _parse_ik_id(public_id)
            if "/" in old_path.lstrip("/"):
                parent, _, name = old_path.rpartition("/")
                target_folder = parent if parent.startswith("/") else f"/{parent}"
                file_name = name
            else:
                file_name = old_path.lstrip("/")
            use_unique = False
            overwrite_file = overwrite
        elif "/" not in public_id:
            file_name = public_id
            use_unique = False
            overwrite_file = overwrite

    result = _imagekit_client.files.upload(
        file=file_bytes,
        file_name=file_name,
        folder=target_folder,
        is_private_file=is_private,
        use_unique_file_name=use_unique,
        overwrite_file=overwrite_file,
    )

    stored_id = f"{_IK_PREFIX}{result.file_id}|{result.file_path}"
    return stored_id, result.url


def delete_profile_image(public_id: str) -> None:
    """Delete an image from ImageKit (best-effort)."""
    if not public_id or not public_id.startswith(_IK_PREFIX) or _imagekit_client is None:
        return
    file_id, _ = _parse_ik_id(public_id)
    if file_id:
        try:
            _imagekit_client.files.delete(file_id)
        except Exception:
            pass


def get_signed_image_url(public_id: str, expires_in_seconds: int = 900) -> str:
    """Generate a short-lived signed ImageKit URL for restricted photo delivery."""
    if not public_id or not public_id.startswith(_IK_PREFIX) or _imagekit_client is None:
        return ""
    _, file_path = _parse_ik_id(public_id)
    return _imagekit_client.helper.build_url(
        src=file_path,
        url_endpoint=settings.IMAGEKIT_URL_ENDPOINT,
        signed=True,
        expires_in=expires_in_seconds,
    )


def get_signed_url_from_path(file_path: str, expires_in_seconds: int = 900) -> str:
    """Generate a short-lived signed ImageKit URL directly from a file path."""
    if not file_path or _imagekit_client is None:
        return ""
    clean_path = file_path if file_path.startswith("/") else f"/{file_path}"
    return _imagekit_client.helper.build_url(
        src=clean_path,
        url_endpoint=settings.IMAGEKIT_URL_ENDPOINT,
        signed=True,
        expires_in=expires_in_seconds,
    )


def attach_signed_urls_to_profile(profile) -> None:
    """Refresh signed URLs for all profile images on a profile."""
    for img in getattr(profile, "images", []) or []:
        img.image_url = get_signed_image_url(img.cloudinary_public_id)
