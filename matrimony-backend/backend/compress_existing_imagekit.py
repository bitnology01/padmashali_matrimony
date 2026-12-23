"""Safely compress existing oversized images in ImageKit in-place.

Reuses the app's `compress_image_to_limit` helper so images uploaded before
compression was enabled are resized/compressed without breaking existing
`file_path` references or `ik:<file_id>|<file_path>` database records.

Usage:
    cd matrimony-backend/backend
    python compress_existing_imagekit.py --dry-run   # Preview only (default)
    python compress_existing_imagekit.py --apply     # Compress & overwrite in ImageKit
"""

import argparse
import os
import sys
import urllib.request
from pathlib import Path
from imagekitio import ImageKit


def _load_dotenv_if_present() -> None:
    env_path = Path(".env")
    if not env_path.exists():
        return
    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, _, v = line.partition("=")
        os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))


def list_all_image_assets(ik: ImageKit) -> list[object]:
    """Return all image file objects currently stored in ImageKit."""
    assets: list[object] = []
    skip = 0
    limit = 100

    while True:
        batch = ik.assets.list(type="file", file_type="image", limit=limit, skip=skip)
        if not batch:
            break
        assets.extend(batch)
        if len(batch) < limit:
            break
        skip += len(batch)

    return assets


def split_folder_and_name(file_path: str) -> tuple[str, str]:
    clean = "/" + file_path.lstrip("/")
    folder, _, name = clean.rpartition("/")
    return (folder if folder else "/"), name


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Compress existing oversized ImageKit images in-place."
    )
    group = parser.add_mutually_exclusive_group()
    group.add_argument(
        "--dry-run",
        action="store_true",
        help="Inspect and report candidates without modifying ImageKit or DB (default).",
    )
    group.add_argument(
        "--apply",
        action="store_true",
        help="Download, compress, overwrite in ImageKit, and sync DB file_ids.",
    )
    parser.add_argument(
        "--private-key",
        help="ImageKit private key (defaults to IMAGEKIT_PRIVATE_KEY env/.env)",
    )
    parser.add_argument(
        "--url-endpoint",
        help="ImageKit URL endpoint (defaults to IMAGEKIT_URL_ENDPOINT env/.env)",
    )
    parser.add_argument(
        "--skip-db",
        action="store_true",
        help="Do not connect to PostgreSQL to sync file_id changes.",
    )
    args = parser.parse_args()
    apply_changes = bool(args.apply)

    _load_dotenv_if_present()
    private_key = (args.private_key or os.environ.get("IMAGEKIT_PRIVATE_KEY", "")).strip()
    url_endpoint = (args.url_endpoint or os.environ.get("IMAGEKIT_URL_ENDPOINT", "")).strip()
    if not private_key or not url_endpoint:
        print(
            "Error: IMAGEKIT_PRIVATE_KEY and IMAGEKIT_URL_ENDPOINT are required "
            "(set in .env, environment, or pass --private-key and --url-endpoint).",
            file=sys.stderr,
        )
        return 1

    ad_max_bytes = 200 * 1024
    ad_max_dim = 1200
    profile_max_bytes = 450 * 1024
    profile_max_dim = 1400

    ik = ImageKit(private_key=private_key)
    assets = list_all_image_assets(ik)
    print(f"Found {len(assets)} image(s) in ImageKit.")

    candidates: list[tuple[object, int, int]] = []
    for item in assets:
        file_path = getattr(item, "file_path", "") or ""
        size = int(getattr(item, "size", 0) or 0)
        width = int(getattr(item, "width", 0) or 0)
        height = int(getattr(item, "height", 0) or 0)
        if not file_path:
            continue

        is_ad = file_path.lstrip("/").startswith("advertisements/")
        max_bytes = ad_max_bytes if is_ad else profile_max_bytes
        max_dim = ad_max_dim if is_ad else profile_max_dim

        if size > max_bytes or max(width, height) > max_dim:
            candidates.append((item, max_bytes, max_dim))

    total_candidate_bytes = sum(int(getattr(c[0], "size", 0) or 0) for c in candidates)
    print(
        f"Candidates needing compression: {len(candidates)} "
        f"({total_candidate_bytes / (1024 * 1024):.2f} MB total)."
    )

    if not apply_changes:
        for item, max_bytes, max_dim in candidates[:25]:
            fp = getattr(item, "file_path", "")
            sz = int(getattr(item, "size", 0) or 0)
            w = int(getattr(item, "width", 0) or 0)
            h = int(getattr(item, "height", 0) or 0)
            print(f"  - {fp} ({sz // 1024} KB, {w}x{h}) -> target <= {max_bytes // 1024} KB, max {max_dim}px")
        if len(candidates) > 25:
            print(f"  ... and {len(candidates) - 25} more.")
        print("\nDry run complete. Re-run with --apply to compress and overwrite in ImageKit.")
        return 0

    # Lazy-import compressor only when applying
    os.environ.setdefault("DATABASE_URL", "sqlite:///./_unused.db")
    os.environ.setdefault("JWT_SECRET_KEY", "unused")
    os.environ.setdefault("JWT_REFRESH_SECRET_KEY", "unused")
    os.environ.setdefault("CRON_SECRET", "unused")
    from app.services.cloudinary_service import compress_image_to_limit

    db = None
    if not args.skip_db and os.environ.get("DATABASE_URL", "") != "sqlite:///./_unused.db":
        from app.core.database import SessionLocal
        from app.models import Advertisement, ProfileImage

        db = SessionLocal()
    elif not args.skip_db:
        print("Note: DATABASE_URL not set; compressing ImageKit files without DB file_id sync.")

    compressed_count = 0
    skipped_count = 0
    failed_count = 0
    saved_bytes = 0

    try:
        for idx, (item, max_bytes, max_dim) in enumerate(candidates, start=1):
            old_file_id = str(getattr(item, "file_id", "") or "")
            file_path = str(getattr(item, "file_path", "") or "")
            is_private = bool(getattr(item, "is_private_file", True))

            try:
                clean_path = file_path if file_path.startswith("/") else f"/{file_path}"
                raw_url = ik.helper.build_url(
                    src=clean_path,
                    url_endpoint=url_endpoint,
                    signed=True,
                    expires_in=300,
                )
                if not raw_url:
                    print(f"[{idx}/{len(candidates)}] SKIP (no URL): {file_path}")
                    skipped_count += 1
                    continue

                req = urllib.request.Request(raw_url, method="GET")
                with urllib.request.urlopen(req, timeout=30) as resp:
                    original_bytes = resp.read()
                if not original_bytes:
                    skipped_count += 1
                    continue

                new_bytes = compress_image_to_limit(
                    original_bytes,
                    max_bytes=max_bytes,
                    max_dimension=max_dim,
                )

                if len(new_bytes) >= len(original_bytes):
                    print(f"[{idx}/{len(candidates)}] SKIP (already optimal): {file_path}")
                    skipped_count += 1
                    continue

                folder, name = split_folder_and_name(file_path)
                result = ik.files.upload(
                    file=new_bytes,
                    file_name=name,
                    folder=folder,
                    is_private_file=is_private,
                    use_unique_file_name=False,
                    overwrite_file=True,
                )

                new_file_id = str(getattr(result, "file_id", "") or "")
                new_file_path = str(getattr(result, "file_path", "") or file_path)
                if db is not None and new_file_id and old_file_id and new_file_id != old_file_id:
                    old_stored = f"ik:{old_file_id}|{file_path}"
                    new_stored = f"ik:{new_file_id}|{new_file_path}"
                    db.query(ProfileImage).filter(
                        ProfileImage.cloudinary_public_id == old_stored
                    ).update({"cloudinary_public_id": new_stored})
                    db.query(Advertisement).filter(
                        Advertisement.cloudinary_public_id == old_stored
                    ).update({"cloudinary_public_id": new_stored})
                    db.commit()

                diff = len(original_bytes) - len(new_bytes)
                saved_bytes += diff
                compressed_count += 1
                print(
                    f"[{idx}/{len(candidates)}] OK {file_path}: "
                    f"{len(original_bytes) // 1024} KB -> {len(new_bytes) // 1024} KB "
                    f"(saved {diff // 1024} KB)"
                )
            except Exception as exc:
                if db is not None:
                    db.rollback()
                failed_count += 1
                print(f"[{idx}/{len(candidates)}] FAIL {file_path}: {exc}", file=sys.stderr)
    finally:
        if db is not None:
            db.close()

    print(
        f"\nDone! Compressed: {compressed_count}, Skipped: {skipped_count}, "
        f"Failed: {failed_count}, Total Saved: {saved_bytes / (1024 * 1024):.2f} MB"
    )
    return 0 if failed_count == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
