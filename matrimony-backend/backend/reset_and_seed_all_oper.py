"""Merged maintenance script:
1. Clear all image files and folders in ImageKit.
2. Clear all non-admin database data (keeping ADMIN users, app_settings, company_details).
3. Create/update the three default Admin users (admin1, admin2, admin3).
4. Reset terms & conditions consent (terms_accepted_at = NULL) for non-admin users.

Usage:
    cd matrimony-backend/backend
    python reset_and_seed.py            # Interactive confirmation
    python reset_and_seed.py --yes      # Skip confirmation prompt
    python reset_and_seed.py --dry-run  # Preview changes without modifying anything
"""

import argparse
import sys

from imagekitio import ImageKit

from app.core.config import get_settings
from app.core.database import Base, SessionLocal, engine
from app.core.security import hash_password
from app.models import (
    AdminActivityLog,
    MatchRequest,
    Notification,
    Payment,
    Profile,
    ProfileImage,
    Receipt,
    Subscription,
    User,
    UserDevice,
    UserRole,
)

ADMINS = [
    ("admin1", "admin123"),
    ("admin2", "admin456"),
    ("admin3", "admin789"),
]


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
            folder_path = getattr(item, "folder_path", None) or getattr(
                item, "file_path", None
            )
            if folder_path:
                folders.append(folder_path)
        if len(batch) < limit:
            break
        skip += len(batch)

    folders.sort(key=lambda p: (p.count("/"), len(p)), reverse=True)
    return folders


def clear_imagekit(*, dry_run: bool) -> int:
    """Delete all image files and folders stored in ImageKit."""
    settings = get_settings()
    if not settings.IMAGEKIT_PRIVATE_KEY:
        print(
            "[ImageKit] Warning: IMAGEKIT_PRIVATE_KEY is not set; skipping ImageKit cleanup.",
            file=sys.stderr,
        )
        return 0

    ik = ImageKit(private_key=settings.IMAGEKIT_PRIVATE_KEY)
    images = list_all_images(ik)
    folders = list_all_folders(ik)

    print(f"[ImageKit] Found {len(images)} image(s) and {len(folders)} folder(s).")
    if dry_run:
        return 0

    failed = 0
    deleted_files = 0
    for file_id, path in images:
        try:
            ik.files.delete(file_id)
            deleted_files += 1
        except Exception as exc:
            failed += 1
            print(
                f"[ImageKit] Failed to delete file {path} ({file_id}): {exc}",
                file=sys.stderr,
            )

    deleted_folders = 0
    for folder_path in folders:
        try:
            ik.folders.delete(folder_path=folder_path)
            deleted_folders += 1
        except Exception as exc:
            msg = str(exc).lower()
            if "not found" in msg or "does not exist" in msg:
                continue
            failed += 1
            print(
                f"[ImageKit] Failed to delete folder {folder_path}: {exc}",
                file=sys.stderr,
            )

    print(
        f"[ImageKit] Deleted {deleted_files} file(s) and {deleted_folders} folder(s)."
    )
    return 1 if failed else 0


def clear_data_keep_admin(db, *, dry_run: bool) -> None:
    """Delete all non-admin user/profile/match/payment data while keeping ADMIN accounts."""
    models_in_delete_order = [
        ("receipts", Receipt),
        ("payments", Payment),
        ("subscriptions", Subscription),
        ("match_requests", MatchRequest),
        ("profile_images", ProfileImage),
        ("profiles", Profile),
        ("notifications", Notification),
        ("user_devices", UserDevice),
        ("admin_activity_logs", AdminActivityLog),
    ]

    if dry_run:
        for label, model in models_in_delete_order:
            print(f"[DB DRY RUN] Would delete {db.query(model).count()} row(s) from {label}.")
        non_admin_count = db.query(User).filter(User.role != UserRole.ADMIN).count()
        admin_count = db.query(User).filter(User.role == UserRole.ADMIN).count()
        print(
            f"[DB DRY RUN] Would delete {non_admin_count} non-admin user(s) and keep {admin_count} admin user(s)."
        )
        return

    for label, model in models_in_delete_order:
        deleted = db.query(model).delete(synchronize_session=False)
        print(f"[DB] Deleted {deleted} row(s) from {label}.")

    deleted_users = (
        db.query(User)
        .filter(User.role != UserRole.ADMIN)
        .delete(synchronize_session=False)
    )
    print(f"[DB] Deleted {deleted_users} non-admin user(s) (kept ADMIN users).")


def create_three_admins(db, *, dry_run: bool) -> None:
    """Create or update the three default Admin accounts."""
    if dry_run:
        print(
            f"[Admins DRY RUN] Would ensure {len(ADMINS)} admin account(s): "
            + ", ".join(u for u, _ in ADMINS)
        )
        return

    for username, password in ADMINS:
        user = db.query(User).filter(User.username == username).first()
        if user:
            user.password_hash = hash_password(password)
            user.role = UserRole.ADMIN
            user.is_active = True
            user.must_change_password = False
            print(f"[Admins] Updated existing admin user '{username}'.")
        else:
            user = User(
                username=username,
                password_hash=hash_password(password),
                role=UserRole.ADMIN,
                mobile_number="0000000000",
                is_active=True,
                must_change_password=False,
            )
            db.add(user)
            print(f"[Admins] Created new admin user '{username}'.")


def reset_terms_consent(db, *, dry_run: bool) -> None:
    """Reset terms_accepted_at to NULL for all non-admin users."""
    query = db.query(User).filter(
        User.role != UserRole.ADMIN,
        User.terms_accepted_at.isnot(None),
    )
    count = query.count()
    if dry_run:
        print(
            f"[Consent DRY RUN] {count} non-admin user(s) would have terms_accepted_at reset to NULL."
        )
        return

    updated = query.update({User.terms_accepted_at: None}, synchronize_session=False)
    print(f"[Consent] Reset terms_accepted_at to NULL for {updated} user(s).")


def main() -> int:
    parser = argparse.ArgumentParser(
        description=(
            "Clear ImageKit, clear all non-admin DB data, ensure 3 admins exist, "
            "and reset non-admin terms consent."
        )
    )
    parser.add_argument("--yes", action="store_true", help="Skip confirmation prompt")
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Preview what would be changed without deleting or writing anything",
    )
    parser.add_argument(
        "--skip-imagekit",
        action="store_true",
        help="Skip clearing ImageKit files and folders",
    )
    args = parser.parse_args()

    if not args.dry_run and not args.yes:
        confirm = input(
            "This will permanently clear ImageKit and ALL non-admin database data.\n"
            "Type 'RESET ALL' to continue: "
        ).strip()
        if confirm != "RESET ALL":
            print("Aborted.")
            return 0

    exit_code = 0
    if not args.skip_imagekit:
        exit_code |= clear_imagekit(dry_run=args.dry_run)

    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        clear_data_keep_admin(db, dry_run=args.dry_run)
        create_three_admins(db, dry_run=args.dry_run)
        reset_terms_consent(db, dry_run=args.dry_run)
        if not args.dry_run:
            db.commit()
            print("All operations completed successfully.")
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()

    return exit_code


if __name__ == "__main__":
    raise SystemExit(main())
