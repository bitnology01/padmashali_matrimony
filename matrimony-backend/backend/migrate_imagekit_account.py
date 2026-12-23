"""Losslessly copy all images from an old ImageKit account to a new ImageKit account.

- Downloads the raw original image bytes (no resizing, no re-compression, no quality loss).
- Uploads each image to the exact same `folder` and `file_name` (`file_path`) in the new
  ImageKit account, preserving `is_private_file`.
- Never deletes or modifies anything in the old ImageKit account.
- Saves a JSON mapping (`imagekit_migration_map.json`) of old -> new `ik:<file_id>|<file_path>`
  so you can either copy files first without affecting the live app, and then sync DB
  `file_id`s right when you switch Render's `IMAGEKIT_*` environment variables.

Usage:
    cd matrimony-backend/backend

    # 1. Dry-run preview on current (old) ImageKit account
    python migrate_imagekit_account.py --dry-run

    # 2. Copy all images to new ImageKit account (live app on old account stays untouched)
    python migrate_imagekit_account.py --apply ^
        --new-private-key "private_xxx" ^
        --new-url-endpoint "https://ik.imagekit.io/your_new_id"

    # 3. Right when you update Render env vars to the new account, sync DB file_ids:
    python migrate_imagekit_account.py --sync-db-from-map imagekit_migration_map.json
"""

import argparse
import json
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
    """Return all image file objects from an ImageKit account."""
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


def build_raw_signed_url(ik: ImageKit, url_endpoint: str, file_path: str) -> str:
    clean_path = file_path if file_path.startswith("/") else f"/{file_path}"
    return ik.helper.build_url(
        src=clean_path,
        url_endpoint=url_endpoint,
        signed=True,
        expires_in=600,
    )


def sync_db_from_mappings(mappings: list[dict[str, str]]) -> tuple[int, int]:
    """Update `cloudinary_public_id` in ProfileImage and Advertisement from mapping list."""
    if not mappings:
        return 0, 0

    os.environ.setdefault("JWT_SECRET_KEY", "unused")
    os.environ.setdefault("JWT_REFRESH_SECRET_KEY", "unused")
    os.environ.setdefault("CRON_SECRET", "unused")
    from app.core.database import SessionLocal
    from app.models import Advertisement, ProfileImage

    db = SessionLocal()
    updated_profile_imgs = 0
    updated_ads = 0
    try:
        for entry in mappings:
            old_stored = entry["old_stored_id"]
            new_stored = entry["new_stored_id"]
            if old_stored == new_stored:
                continue
            updated_profile_imgs += (
                db.query(ProfileImage)
                .filter(ProfileImage.cloudinary_public_id == old_stored)
                .update({"cloudinary_public_id": new_stored})
            )
            updated_ads += (
                db.query(Advertisement)
                .filter(Advertisement.cloudinary_public_id == old_stored)
                .update({"cloudinary_public_id": new_stored})
            )
        db.commit()
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()

    return updated_profile_imgs, updated_ads


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Losslessly migrate all images from old ImageKit account to a new ImageKit account."
    )
    parser.add_argument("--old-private-key", help="Old ImageKit private key (defaults to .env IMAGEKIT_PRIVATE_KEY)")
    parser.add_argument("--old-url-endpoint", help="Old ImageKit URL endpoint (defaults to .env IMAGEKIT_URL_ENDPOINT)")
    parser.add_argument("--new-private-key", help="New ImageKit private key")
    parser.add_argument("--new-url-endpoint", help="New ImageKit URL endpoint")
    parser.add_argument(
        "--map-file",
        default="imagekit_migration_map.json",
        help="Path to save/read old->new ID mapping JSON (default: imagekit_migration_map.json)",
    )
    parser.add_argument("--dry-run", action="store_true", help="List files to transfer without uploading")
    parser.add_argument("--apply", action="store_true", help="Copy all files to new ImageKit account")
    parser.add_argument(
        "--update-db",
        action="store_true",
        help="Also update DB cloudinary_public_id values immediately after --apply",
    )
    parser.add_argument(
        "--sync-db-from-map",
        metavar="MAP_JSON",
        help="Sync DB cloudinary_public_id values from a previously generated mapping JSON file",
    )

    args = parser.parse_args()
    _load_dotenv_if_present()

    if args.sync_db_from_map:
        map_path = Path(args.sync_db_from_map)
        if not map_path.exists():
            print(f"Error: Mapping file not found: {map_path}", file=sys.stderr)
            return 1
        mappings = json.loads(map_path.read_text(encoding="utf-8"))
        p_cnt, ad_cnt = sync_db_from_mappings(mappings)
        print(f"Database synced! Updated {p_cnt} ProfileImage row(s) and {ad_cnt} Advertisement row(s).")
        return 0

    old_key = (args.old_private_key or os.environ.get("IMAGEKIT_PRIVATE_KEY", "")).strip()
    old_endpoint = (args.old_url_endpoint or os.environ.get("IMAGEKIT_URL_ENDPOINT", "")).strip()

    if not old_key or not old_endpoint:
        print("Error: Old ImageKit private key and URL endpoint are required.", file=sys.stderr)
        return 1

    old_ik = ImageKit(private_key=old_key)
    assets = list_all_image_assets(old_ik)
    total_bytes = sum(int(getattr(a, "size", 0) or 0) for a in assets)
    print(f"Old ImageKit has {len(assets)} image(s) ({total_bytes / (1024 * 1024):.2f} MB total).")

    if args.dry_run or not args.apply:
        for item in assets[:25]:
            fp = getattr(item, "file_path", "")
            sz = int(getattr(item, "size", 0) or 0)
            print(f"  - {fp} ({sz // 1024} KB)")
        if len(assets) > 25:
            print(f"  ... and {len(assets) - 25} more.")
        print("\nDry run complete. Use --apply with --new-private-key and --new-url-endpoint to transfer.")
        return 0

    new_key = (args.new_private_key or "").strip()
    new_endpoint = (args.new_url_endpoint or "").strip()
    if not new_key or not new_endpoint:
        print("Error: --new-private-key and --new-url-endpoint are required with --apply.", file=sys.stderr)
        return 1
    if new_key == old_key or new_endpoint.rstrip("/") == old_endpoint.rstrip("/"):
        print("Error: New ImageKit credentials must be different from the old account.", file=sys.stderr)
        return 1

    new_ik = ImageKit(private_key=new_key)

    # Index existing paths in new account so re-runs can skip already-transferred files if desired
    existing_new = {
        str(getattr(a, "file_path", "") or ""): str(getattr(a, "file_id", "") or "")
        for a in list_all_image_assets(new_ik)
    }

    mappings: list[dict[str, str]] = []
    copied = 0
    skipped = 0
    failed = 0
    copied_bytes = 0

    for idx, item in enumerate(assets, start=1):
        old_file_id = str(getattr(item, "file_id", "") or "")
        file_path = str(getattr(item, "file_path", "") or "")
        is_private = bool(getattr(item, "is_private_file", True))
        if not file_path or not old_file_id:
            skipped += 1
            continue

        try:
            if file_path in existing_new and existing_new[file_path]:
                new_file_id = existing_new[file_path]
                mappings.append({
                    "file_path": file_path,
                    "old_stored_id": f"ik:{old_file_id}|{file_path}",
                    "new_stored_id": f"ik:{new_file_id}|{file_path}",
                })
                skipped += 1
                print(f"[{idx}/{len(assets)}] EXISTS in new account, skipped: {file_path}")
                continue

            raw_url = build_raw_signed_url(old_ik, old_endpoint, file_path)
            req = urllib.request.Request(raw_url, method="GET")
            with urllib.request.urlopen(req, timeout=45) as resp:
                raw_bytes = resp.read()
            if not raw_bytes:
                skipped += 1
                continue

            folder, name = split_folder_and_name(file_path)
            result = new_ik.files.upload(
                file=raw_bytes,
                file_name=name,
                folder=folder,
                is_private_file=is_private,
                use_unique_file_name=False,
                overwrite_file=True,
            )
            new_file_id = str(getattr(result, "file_id", "") or "")
            new_file_path = str(getattr(result, "file_path", "") or file_path)

            mappings.append({
                "file_path": file_path,
                "old_stored_id": f"ik:{old_file_id}|{file_path}",
                "new_stored_id": f"ik:{new_file_id}|{new_file_path}",
            })
            copied += 1
            copied_bytes += len(raw_bytes)
            print(f"[{idx}/{len(assets)}] COPIED {file_path} ({len(raw_bytes) // 1024} KB)")
        except Exception as exc:
            failed += 1
            print(f"[{idx}/{len(assets)}] FAIL {file_path}: {exc}", file=sys.stderr)

    map_path = Path(args.map_file)
    map_path.write_text(json.dumps(mappings, indent=2), encoding="utf-8")
    print(
        f"\nTransfer complete! Copied: {copied} ({copied_bytes / (1024 * 1024):.2f} MB), "
        f"Skipped (already present): {skipped}, Failed: {failed}."
    )
    print(f"Saved ID mapping to {map_path}")

    if args.update_db:
        p_cnt, ad_cnt = sync_db_from_mappings(mappings)
        print(f"Database updated! ProfileImage: {p_cnt}, Advertisement: {ad_cnt}.")
    else:
        print(
            "Old ImageKit and live DB are untouched. When you switch Render's IMAGEKIT_* env vars "
            f"to the new account, run:\n  python migrate_imagekit_account.py --sync-db-from-map {map_path}"
        )

    return 0 if failed == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
