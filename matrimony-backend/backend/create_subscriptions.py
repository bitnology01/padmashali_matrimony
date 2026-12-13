"""Create 3-month subscription records (13 Dec -> 13 Mar) for all existing Bride/Groom users.

Usage:
    python create_subscriptions.py [--dry-run] [--start-date 2026-12-13] [--expiry-date 2027-03-13]
"""

import argparse
from datetime import date


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Create subscription records for all currently present non-admin users."
    )
    parser.add_argument(
        "--start-date",
        default="2026-12-13",
        help="Subscription start date in YYYY-MM-DD format (default: 2026-12-13).",
    )
    parser.add_argument(
        "--expiry-date",
        default="2027-03-13",
        help="Subscription expiry date in YYYY-MM-DD format (default: 2027-03-13).",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Preview how many subscription records would be created without committing.",
    )
    args = parser.parse_args()

    start_date = date.fromisoformat(args.start_date)
    expiry_date = date.fromisoformat(args.expiry_date)
    if expiry_date <= start_date:
        raise ValueError("expiry-date must be after start-date")

    from app.core.database import SessionLocal
    from app.models import Subscription, SubscriptionStatus, User, UserRole

    db = SessionLocal()
    try:
        users = db.query(User).filter(User.role != UserRole.ADMIN).order_by(User.id.asc()).all()
        created = 0
        skipped = 0

        for user in users:
            existing = (
                db.query(Subscription)
                .filter(
                    Subscription.user_id == user.id,
                    Subscription.start_date == start_date,
                    Subscription.expiry_date == expiry_date,
                    Subscription.subscription_status == SubscriptionStatus.ACTIVE,
                )
                .first()
            )
            if existing:
                skipped += 1
                continue

            if not args.dry_run:
                db.add(
                    Subscription(
                        user_id=user.id,
                        start_date=start_date,
                        expiry_date=expiry_date,
                        subscription_status=SubscriptionStatus.ACTIVE,
                    )
                )
            created += 1

        if args.dry_run:
            print(
                f"[DRY RUN] Would create {created} subscription(s) "
                f"({start_date} to {expiry_date}); {skipped} already present."
            )
            return

        db.commit()
        print(
            f"Created {created} subscription(s) ({start_date} to {expiry_date}); "
            f"skipped {skipped} already present."
        )
    finally:
        db.close()


if __name__ == "__main__":
    main()
