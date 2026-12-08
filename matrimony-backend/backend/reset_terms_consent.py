"""Reset terms & conditions acceptance for all non-admin users.

Setting ``terms_accepted_at`` to ``NULL`` causes ``requires_consent`` to be
returned as ``True`` on the user's next login or token refresh, prompting them
to accept the terms & conditions once before entering the app.

Usage:
    python reset_terms_consent.py [--dry-run]
"""

import argparse


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Reset terms_accepted_at to NULL for all Bride/Groom users."
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Show how many users would be updated without committing changes.",
    )
    args = parser.parse_args()

    from app.core.database import SessionLocal
    from app.models import User, UserRole

    db = SessionLocal()
    try:
        query = db.query(User).filter(
            User.role != UserRole.ADMIN,
            User.terms_accepted_at.isnot(None),
        )
        count = query.count()
        if args.dry_run:
            print(f"[DRY RUN] {count} user(s) would have terms_accepted_at reset to NULL.")
            return

        updated = query.update({User.terms_accepted_at: None}, synchronize_session=False)
        db.commit()
        print(f"Reset terms_accepted_at to NULL for {updated} user(s).")
    finally:
        db.close()


if __name__ == "__main__":
    main()
