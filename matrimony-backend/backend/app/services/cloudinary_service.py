import io
import time
from imagekitio import ImageKit
from PIL import Image, ImageOps

from app.core.config import get_settings

MAX_IMAGE_BYTES = 450 * 1024  # 450 KB
MAX_IMAGE_DIMENSION = 1400  # Max width/height in px
AD_MAX_IMAGE_BYTES = 200 * 1024  # 200 KB for advertisement banners
AD_MAX_DIMENSION = 1200  # Max width/height in px for ads
AD_BANNER_WIDTH = 640
AD_BANNER_QUALITY = 75
SIGNED_URL_WINDOW_SECONDS = 86400  # 24-hour fixed window for cacheable signed URLs
DETAIL_IMAGE_WIDTH = 1080
DETAIL_IMAGE_QUALITY = 85
THUMBNAIL_IMAGE_WIDTH = 400
THUMBNAIL_IMAGE_QUALITY = 80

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
    max_dimension: int = MAX_IMAGE_DIMENSION,
) -> bytes:
    """Resize to ``max_dimension`` and compress so it fits within ``max_bytes``.

    Returns ``file_bytes`` unchanged when already within both limits.
    """
    with Image.open(io.BytesIO(file_bytes)) as opened:
        img = ImageOps.exif_transpose(opened)
        needs_resize = max(img.width, img.height) > max_dimension
        if len(file_bytes) <= max_bytes and not needs_resize:
            return file_bytes

        if needs_resize:
            img.thumbnail((max_dimension, max_dimension), Image.Resampling.LANCZOS)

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

        # Try reducing quality at the capped dimension.
        for quality in (85, 80, 75, 70, 65):
            buf = io.BytesIO()
            img.save(buf, format=target_format, quality=quality, **save_kwargs)
            data = buf.getvalue()
            if len(data) <= max_bytes:
                return data

        # If still above limit, downscale gradually.
        cur = img
        for _ in range(8):
            new_w = max(1, int(cur.width * 0.85))
            new_h = max(1, int(cur.height * 0.85))
            if new_w == cur.width and new_h == cur.height:
                break
            cur = cur.resize((new_w, new_h), Image.Resampling.LANCZOS)
            for quality in (80, 74, 68, 60):
                buf = io.BytesIO()
                cur.save(buf, format=target_format, quality=quality, **save_kwargs)
                data = buf.getvalue()
                if len(data) <= max_bytes:
                    return data

    raise ValueError("Unable to compress image below the upload size limit")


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
    max_bytes: int = MAX_IMAGE_BYTES,
    max_dimension: int = MAX_IMAGE_DIMENSION,
) -> tuple[str, str]:
    """Upload an image to ImageKit and return (stored_id, url).

    ``stored_id`` is formatted as ``ik:<file_id>|<file_path>`` so both
    deletion (by ``file_id``) and signed URLs / overwriting (by ``file_path``)
    work without schema changes.
    """
    if _imagekit_client is None:
        raise RuntimeError("ImageKit is not configured. Set IMAGEKIT_PRIVATE_KEY and IMAGEKIT_URL_ENDPOINT.")

    file_bytes = compress_image_to_limit(
        file_bytes,
        max_bytes=max_bytes,
        max_dimension=max_dimension,
    )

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


def _aligned_expires_in(
    window_seconds: int = SIGNED_URL_WINDOW_SECONDS,
    min_remaining_seconds: int = 3600,
) -> int:
    """Return seconds until the next fixed UTC window boundary.

    Aligning expiry to a fixed boundary ensures signed URLs stay identical
    across requests within the same window so browser/PWA/mobile caches hit.
    """
    now = int(time.time())
    next_boundary = ((now // window_seconds) + 1) * window_seconds
    remaining = next_boundary - now
    if remaining < min_remaining_seconds:
        remaining += window_seconds
    return remaining


def _build_signed_url(
    file_path: str,
    expires_in_seconds: int | None = None,
    width: int | None = DETAIL_IMAGE_WIDTH,
    quality: int | None = DETAIL_IMAGE_QUALITY,
) -> str:
    if _imagekit_client is None:
        return ""
    ttl = (
        expires_in_seconds
        if expires_in_seconds is not None
        else _aligned_expires_in()
    )
    transform: dict[str, object] = {"format": "auto"}
    if width is not None:
        transform["width"] = width
    if quality is not None:
        transform["quality"] = quality
    return _imagekit_client.helper.build_url(
        src=file_path,
        url_endpoint=settings.IMAGEKIT_URL_ENDPOINT,
        transformation=[transform],
        signed=True,
        expires_in=ttl,
    )


def get_signed_image_url(
    public_id: str,
    expires_in_seconds: int | None = None,
    width: int | None = DETAIL_IMAGE_WIDTH,
    quality: int | None = DETAIL_IMAGE_QUALITY,
) -> str:
    """Generate a cache-friendly signed ImageKit URL with optimization transforms."""
    if not public_id or not public_id.startswith(_IK_PREFIX) or _imagekit_client is None:
        return ""
    _, file_path = _parse_ik_id(public_id)
    return _build_signed_url(
        file_path=file_path,
        expires_in_seconds=expires_in_seconds,
        width=width,
        quality=quality,
    )


def get_signed_thumbnail_url(
    public_id: str,
    expires_in_seconds: int | None = None,
) -> str:
    """Generate a small (~25 KB) signed ImageKit thumbnail URL for lists/cards."""
    return get_signed_image_url(
        public_id,
        expires_in_seconds=expires_in_seconds,
        width=THUMBNAIL_IMAGE_WIDTH,
        quality=THUMBNAIL_IMAGE_QUALITY,
    )


def get_signed_ad_banner_url(
    public_id: str,
    expires_in_seconds: int | None = None,
) -> str:
    """Generate a compressed signed ImageKit URL for rotating advertisement banners."""
    return get_signed_image_url(
        public_id,
        expires_in_seconds=expires_in_seconds,
        width=AD_BANNER_WIDTH,
        quality=AD_BANNER_QUALITY,
    )


def get_signed_url_from_path(
    file_path: str,
    expires_in_seconds: int | None = None,
    width: int | None = DETAIL_IMAGE_WIDTH,
    quality: int | None = DETAIL_IMAGE_QUALITY,
) -> str:
    """Generate a cache-friendly signed ImageKit URL directly from a file path."""
    if not file_path or _imagekit_client is None:
        return ""
    clean_path = file_path if file_path.startswith("/") else f"/{file_path}"
    return _build_signed_url(
        file_path=clean_path,
        expires_in_seconds=expires_in_seconds,
        width=width,
        quality=quality,
    )


def attach_signed_urls_to_image(img) -> None:
    """Attach both detail (`image_url`) and thumbnail (`thumbnail_url`) signed URLs."""
    img.image_url = get_signed_image_url(img.cloudinary_public_id)
    img.thumbnail_url = get_signed_thumbnail_url(img.cloudinary_public_id)


def attach_signed_urls_to_profile(profile) -> None:
    """Refresh signed detail and thumbnail URLs for all images on a profile."""
    for img in getattr(profile, "images", []) or []:
        attach_signed_urls_to_image(img)
