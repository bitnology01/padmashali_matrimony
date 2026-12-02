import time
import cloudinary
import cloudinary.uploader
import cloudinary.utils

from app.core.config import get_settings

settings = get_settings()

if settings.CLOUDINARY_CLOUD_NAME and settings.CLOUDINARY_API_KEY and settings.CLOUDINARY_API_SECRET:
    cloudinary.config(
        cloud_name=settings.CLOUDINARY_CLOUD_NAME,
        api_key=settings.CLOUDINARY_API_KEY,
        api_secret=settings.CLOUDINARY_API_SECRET,
        secure=True,
    )


def upload_profile_image(file_bytes: bytes, folder: str) -> tuple[str, str]:
    """Upload an image to Cloudinary as authenticated/private and return (public_id, url)."""
    if not settings.CLOUDINARY_CLOUD_NAME:
        # Local dev fallback when Cloudinary is not configured
        fake_id = f"{folder}/dev_{int(time.time() * 1000)}"
        return fake_id, f"https://res.cloudinary.com/demo/image/upload/{fake_id}.jpg"

    result = cloudinary.uploader.upload(
        file_bytes,
        folder=folder,
        type="authenticated",
        resource_type="image",
    )
    return result["public_id"], result["secure_url"]


def delete_profile_image(public_id: str) -> None:
    """Delete an image from Cloudinary."""
    if not settings.CLOUDINARY_CLOUD_NAME:
        return
    cloudinary.uploader.destroy(public_id, type="authenticated", resource_type="image")


def get_signed_image_url(public_id: str, expires_in_seconds: int = 900) -> str:
    """Generate a short-lived signed URL for restricted photo delivery."""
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
