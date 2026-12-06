"""Delete all image files and folders stored in ImageKit.

Usage:
    cd matrimony-backend/backend
    python clear_imagekit.py            # Interactive confirmation
    python clear_imagekit.py --yes      # Skip confirmation prompt
    python clear_imagekit.py --dry-run  # List files and folders without deleting
"""

import argparse
import sys
from imagekitio import ImageKit

from app.core.config import get_settings


def list_all_images(ik: ImageKit) -> list[tuple[str, str]]:
    """Return a list of (file_id, file_path) for all image files in ImageKit."""
    files: list[tuple[str, str]] = []
    skip = 0
    limit = 100

    while True:
        batch = ik.assets.list(type="file", file_type="image", limit=limit, skip=skip)
        if not batch:
            break
        for item in batch:
            file_id = getattr(item, "file_id", None)
            file_path = getattr(item, "file_path", "") or getattr(item, "name", "")
            if file_id:
                files.append((file_id, file_path))
        if len(batch) < limit:
            break
        skip += len(batch)

    return files


def list_all_folders(ik: ImageKit) -> list[str]:
    """Return all folder paths in ImageKit, ordered deepest-first for safe deletion."""
    folders: list[str] = []
    skip = 0
    limit = 100

    while True:
        batch = ik.assets.list(type="folder", limit=limit, skip=skip)
        if not batch:
            break
        for item in batch:
            folder_path = getattr(item, "folder_path", None) or getattr(item, "file_path", None)
            if folder_path:
                folders.append(folder_path)
        if len(batch) < limit:
            break
        skip += len(batch)

    # Delete deepest nested folders first, then parent folders
    folders.sort(key=lambda p: (p.count("/"), len(p)), reverse=True)
    return folders


def main() -> int:
    parser = argparse.ArgumentParser(description="Delete all images and folders stored in ImageKit.")
    parser.add_argument("--yes", action="store_true", help="Skip confirmation prompt")
    parser.add_argument("--dry-run", action="store_true", help="Only list images and folders without deleting")
    args = parser.parse_args()

    settings = get_settings()
    if not settings.IMAGEKIT_PRIVATE_KEY:
        print("Error: IMAGEKIT_PRIVATE_KEY is not set in .env", file=sys.stderr)
        return 1

    ik = ImageKit(private_key=settings.IMAGEKIT_PRIVATE_KEY)
    images = list_all_images(ik)
    folders = list_all_folders(ik)

    if not images and not folders:
        print("No images or folders found in ImageKit.")
        return 0

    print(f"Found {len(images)} image(s) and {len(folders)} folder(s) in ImageKit:")
    for _, path in images:
        print(f"  [file]   {path}")
    for folder_path in folders:
        print(f"  [folder] {folder_path}")

    if args.dry_run:
        print("\nDry run complete. Nothing was deleted.")
        return 0

    if not args.yes:
        confirm = input("\nType 'DELETE ALL' to permanently delete these images and folders: ").strip()
        if confirm != "DELETE ALL":
            print("Aborted.")
            return 0

    deleted_files = 0
    failed = 0
    for file_id, path in images:
        try:
            ik.files.delete(file_id)
            deleted_files += 1
            print(f"Deleted file:   {path} ({file_id})")
        except Exception as exc:
            failed += 1
            print(f"Failed to delete file {path} ({file_id}): {exc}", file=sys.stderr)

    deleted_folders = 0
    for folder_path in folders:
        try:
            ik.folders.delete(folder_path=folder_path)
            deleted_folders += 1
            print(f"Deleted folder: {folder_path}")
        except Exception as exc:
            # Parent folder deletion may have already removed child folders, or vice versa
            msg = str(exc).lower()
            if "not found" in msg or "does not exist" in msg:
                continue
            failed += 1
            print(f"Failed to delete folder {folder_path}: {exc}", file=sys.stderr)

    print(f"\nDone. Deleted files: {deleted_files}, Deleted folders: {deleted_folders}, Failed: {failed}")
    return 0 if failed == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
