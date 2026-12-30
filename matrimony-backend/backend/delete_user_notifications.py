"""Delete all notifications sent to a user identified by Profile.unique_id.

Usage:
    cd matrimony-backend/backend
    python delete_user_notifications.py --dry-run                 # Preview for unique_id '78'
    python delete_user_notifications.py --yes                     # Delete without prompt for '78'
    python delete_user_notifications.py --unique-id 78 --yes      # Specify a different unique_id
"""

import argparse

from app.core.database import SessionLocal
from app.models import Notification, Profile


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Delete notifications sent to the user with the given Profile unique_id."
    )
    parser.add_argument(
        "--unique-id",
        default="78",
        help="Profile.unique_id of the target user (default: '78').",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Preview notifications to be deleted without modifying the database.",
    )
    parser.add_argument(
        "--yes",
        action="store_true",
        help="Skip confirmation prompt.",
    )
    args = parser.parse_args()

    db = SessionLocal()
    try:
        profile = db.query(Profile).filter(Profile.unique_id == args.unique_id).first()
        if not profile:
            print(f"No profile found with unique_id='{args.unique_id}'. Nothing to delete.")
            return

        notifications = (
            db.query(Notification)
            .filter(Notification.user_id == profile.user_id)
            .order_by(Notification.created_at.desc())
            .all()
        )

        print(
            f"Found profile: id={profile.id}, unique_id='{profile.unique_id}', "
            f"profile_code='{profile.profile_code}', full_name='{profile.full_name}', "
            f"user_id={profile.user_id}"
        )

        if not notifications:
            print("No notifications found for this user. Nothing to delete.")
            return

        print(f"Found {len(notifications)} notification(s):")
        for n in notifications:
            print(
                f"  - id={n.id}, type='{n.notification_type}', "
                f"title='{n.title}', is_read={n.is_read}, created_at={n.created_at}"
            )

        if args.dry_run:
            print("[DRY RUN] No changes made.")
            return

        if not args.yes:
            ans = (
                input(
                    f"Proceed to permanently delete {len(notifications)} notification(s) "
                    f"for unique_id='{args.unique_id}' (user_id={profile.user_id})? [y/N]: "
                )
                .strip()
                .lower()
            )
            if ans not in ("y", "yes"):
                print("Cancelled.")
                return

        deleted_count = (
            db.query(Notification)
            .filter(Notification.user_id == profile.user_id)
            .delete(synchronize_session=False)
        )
        db.commit()
        print(f"Successfully deleted {deleted_count} notification(s) for unique_id='{args.unique_id}'.")
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


if __name__ == "__main__":
    main()
