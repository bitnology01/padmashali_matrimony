import time
import cloudinary
import cloudinary.uploader
import cloudinary.utils
from imagekitio import ImageKit

from app.core.config import get_settings

settings = get_settings()

if settings.CLOUDINARY_CLOUD_NAME and settings.CLOUDINARY_API_KEY and settings.CLOUDINARY_API_SECRET:
    cloudinary.config(
        cloud_name=settings.CLOUDINARY_CLOUD_NAME,
        api_key=settings.CLOUDINARY_API_KEY,
        api_secret=settings.CLOUDINARY_API_SECRET,
        secure=True,
    )

_imagekit_client: ImageKit | None = None
if settings.IMAGEKIT_PRIVATE_KEY and settings.IMAGEKIT_URL_ENDPOINT:
    _imagekit_client = ImageKit(private_key=settings.IMAGEKIT_PRIVATE_KEY)

_IK_PREFIX = "ik:"


def _parse_ik_id(stored_id: str) -> tuple[str, str]:
    """Parse 'ik:<file_id>|<file_path>' into (file_id, file_path)."""
    raw = stored_id[len(_IK_PREFIX):]
    file_id, _, file_path = raw.partition("|")
    return file_id, file_path


def _delete_cloudinary_asset(public_id: str) -> None:
    if not (settings.CLOUDINARY_CLOUD_NAME and public_id):
        return
    try:
        cloudinary.uploader.destroy(public_id, type="authenticated", resource_type="image")
    except Exception:
        pass


def upload_profile_image(
    file_bytes: bytes,
    folder: str,
    public_id: str | None = None,
    overwrite: bool = False,
    is_private: bool = True,
) -> tuple[str, str]:
    """Upload an image to ImageKit (or Cloudinary fallback) and return (stored_id, url).

    For ImageKit, ``stored_id`` is formatted as ``ik:<file_id>|<file_path>`` so both
    deletion (by ``file_id``) and signed URLs / overwriting (by ``file_path``) work
    without schema changes.
    """
    if _imagekit_client is not None:
        norm_folder = "/" + folder.strip("/")
        target_folder = norm_folder
        file_name = f"img_{int(time.time() * 1000)}"
        use_unique = True
        overwrite_file = False
        legacy_cloudinary_id: str | None = None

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
            elif "/" in public_id:
                # Overwriting a legacy Cloudinary asset: upload to ImageKit & clean up old Cloudinary file
                legacy_cloudinary_id = public_id
            else:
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
        if legacy_cloudinary_id:
            _delete_cloudinary_asset(legacy_cloudinary_id)

        stored_id = f"{_IK_PREFIX}{result.file_id}|{result.file_path}"
        return stored_id, result.url

    if not settings.CLOUDINARY_CLOUD_NAME:
        # Local dev fallback when neither ImageKit nor Cloudinary is configured
        if public_id:
            fake_id = public_id if "/" in public_id else f"{folder}/{public_id}"
        else:
            fake_id = f"{folder}/dev_{int(time.time() * 1000)}"
        return fake_id, f"https://res.cloudinary.com/demo/image/upload/{fake_id}.jpg"

    upload_kwargs: dict = {
        "type": "authenticated" if is_private else "upload",
        "resource_type": "image",
    }
    if public_id:
        upload_kwargs["public_id"] = public_id
        if "/" not in public_id:
            upload_kwargs["folder"] = folder
        if overwrite:
            upload_kwargs["overwrite"] = True
            upload_kwargs["invalidate"] = True
    else:
        upload_kwargs["folder"] = folder

    result = cloudinary.uploader.upload(file_bytes, **upload_kwargs)
    return result["public_id"], result["secure_url"]


def delete_profile_image(public_id: str) -> None:
    """Delete an image from ImageKit or Cloudinary (best-effort)."""
    if not public_id:
        return
    if public_id.startswith(_IK_PREFIX):
        if _imagekit_client is None:
            return
        file_id, _ = _parse_ik_id(public_id)
        if file_id:
            try:
                _imagekit_client.files.delete(file_id)
            except Exception:
                pass
        return

    _delete_cloudinary_asset(public_id)


def get_signed_image_url(public_id: str, expires_in_seconds: int = 900) -> str:
    """Generate a short-lived signed URL for restricted photo delivery."""
    if not public_id:
        return ""
    if public_id.startswith(_IK_PREFIX):
        if _imagekit_client is None:
            return ""
        _, file_path = _parse_ik_id(public_id)
        return _imagekit_client.helper.build_url(
            src=file_path,
            url_endpoint=settings.IMAGEKIT_URL_ENDPOINT,
            signed=True,
            expires_in=expires_in_seconds,
        )

    if not settings.CLOUDINARY_CLOUD_NAME:
        return f"https://res.cloudinary.com/demo/image/upload/{public_id}.jpg"

    url, _ = cloudinary.utils.cloudinary_url(
        public_id,
        type="authenticated",
        sign_url=True,
        expires_at=int(time.time()) + expires_in_seconds,
        secure=True,
    )
    return url
