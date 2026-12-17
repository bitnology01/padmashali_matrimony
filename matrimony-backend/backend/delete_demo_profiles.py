"""Delete the Demo Groom (DEMO-GR-0001) and Demo Bride (DEMO-BR-0001) profiles
and their uploaded ImageKit images without affecting any real users.

Usage:
    cd matrimony-backend/backend
    python delete_demo_profiles.py --dry-run   # Preview what will be deleted
    python delete_demo_profiles.py --yes       # Delete immediately without prompt
"""

import argparse

from sqlalchemy import or_

from app.core.database import SessionLocal
from app.models import (
    MatchRequest,
    Notification,
    Payment,
    Profile,
    ProfileImage,
    Receipt,
    SharedProfile,
    Subscription,
    User,
    UserDevice,
)
from app.services.cloudinary_service import delete_profile_image

DEMO_USERNAMES = ["DEMO-GR-0001", "DEMO-BR-0001"]


def main() -> None:
    parser = argparse.ArgumentParser(description="Delete demo groom and bride profiles.")
    parser.add_argument("--dry-run", action="store_true", help="Preview deletions without modifying DB/ImageKit.")
    parser.add_argument("--yes", action="store_true", help="Skip confirmation prompt.")
    args = parser.parse_args()

    db = SessionLocal()
    try:
        users = db.query(User).filter(User.username.in_(DEMO_USERNAMES)).all()
        if not users:
            print("No demo users found (DEMO-GR-0001 / DEMO-BR-0001). Nothing to delete.")
            return

        user_ids = [u.id for u in users]
        profiles = db.query(Profile).filter(Profile.user_id.in_(user_ids)).all()
        profile_ids = [p.id for p in profiles]
        images = (
            db.query(ProfileImage).filter(ProfileImage.profile_id.in_(profile_ids)).all()
            if profile_ids
            else []
        )

        print(f"Found {len(users)} demo user(s), {len(profiles)} profile(s), {len(images)} image(s):")
        for u in users:
            print(f"  - User id={u.id}, username={u.username}, role={u.role.value}")

        if args.dry_run:
            print("[DRY RUN] No changes made.")
            return

        if not args.yes:
            ans = input("Proceed to permanently delete these demo profiles and their images? [y/N]: ").strip().lower()
            if ans not in ("y", "yes"):
                print("Cancelled.")
                return

        # 1. Delete images from ImageKit
        for img in images:
            delete_profile_image(img.cloudinary_public_id)

        # 2. Delete dependent rows respecting RESTRICT foreign keys
        if profile_ids:
            db.query(SharedProfile).filter(
                or_(
                    SharedProfile.shared_profile_id.in_(profile_ids),
                    SharedProfile.recipient_profile_id.in_(profile_ids),
                )
            ).delete(synchronize_session=False)

            db.query(MatchRequest).filter(
                or_(
                    MatchRequest.bride_profile_id.in_(profile_ids),
                    MatchRequest.groom_profile_id.in_(profile_ids),
                )
            ).delete(synchronize_session=False)

            db.query(ProfileImage).filter(ProfileImage.profile_id.in_(profile_ids)).delete(
                synchronize_session=False
            )

        payment_ids = [
            p.id for p in db.query(Payment.id).filter(Payment.user_id.in_(user_ids)).all()
        ]
        if payment_ids:
            db.query(Receipt).filter(Receipt.payment_id.in_(payment_ids)).delete(
                synchronize_session=False
            )
        db.query(Payment).filter(Payment.user_id.in_(user_ids)).delete(synchronize_session=False)
        db.query(Subscription).filter(Subscription.user_id.in_(user_ids)).delete(
            synchronize_session=False
        )
        db.query(Notification).filter(Notification.user_id.in_(user_ids)).delete(
            synchronize_session=False
        )
        db.query(UserDevice).filter(UserDevice.user_id.in_(user_ids)).delete(
            synchronize_session=False
        )

        if profile_ids:
            db.query(Profile).filter(Profile.id.in_(profile_ids)).delete(synchronize_session=False)

        db.query(User).filter(User.id.in_(user_ids)).delete(synchronize_session=False)
        db.commit()
        print("Successfully deleted all demo profiles, related records, and ImageKit images.")
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


if __name__ == "__main__":
    main()
