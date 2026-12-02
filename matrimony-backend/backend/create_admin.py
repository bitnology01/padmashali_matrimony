"""Create or update an Admin user in the database.

Usage:
    python create_admin.py <username> <password> [mobile_number]
"""
import sys
from app.core.database import Base, SessionLocal, engine
from app.core.security import hash_password
from app.models import User, UserRole


def main() -> None:
    if len(sys.argv) < 3:
        print("Usage: python create_admin.py <username> <password> [mobile_number]")
        sys.exit(1)

    username = sys.argv[1].strip()
    password = sys.argv[2]
    mobile = sys.argv[3].strip() if len(sys.argv) > 3 else "0000000000"

    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        user = db.query(User).filter(User.username == username).first()
        if user:
            user.password_hash = hash_password(password)
            user.role = UserRole.ADMIN
            user.is_active = True
            user.must_change_password = False
            if len(sys.argv) > 3:
                user.mobile_number = mobile
            db.commit()
            print(f"Updated existing admin user '{username}'.")
        else:
            user = User(
                username=username,
                password_hash=hash_password(password),
                role=UserRole.ADMIN,
                mobile_number=mobile,
                is_active=True,
                must_change_password=False,
            )
            db.add(user)
            db.commit()
            print(f"Created new admin user '{username}'.")
    finally:
        db.close()


if __name__ == "__main__":
    main()
