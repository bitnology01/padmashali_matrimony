"""Create or update the three Admin users in the database.

Usage:
    python create_three_admins.py
"""
from app.core.database import Base, SessionLocal, engine
from app.core.security import hash_password
from app.models import User, UserRole

ADMINS = [
    ("9028724449", "9028724449"),
    ("7249563300", "7249563300"),
    ("7756887134", "7756887134"),
]


def main() -> None:
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        for username, password in ADMINS:
            user = db.query(User).filter(User.username == username).first()
            if user:
                user.password_hash = hash_password(password)
                user.role = UserRole.ADMIN
                user.mobile_number = username
                user.is_active = True
                user.must_change_password = False
                print(f"Updated existing admin user '{username}'.")
            else:
                user = User(
                    username=username,
                    password_hash=hash_password(password),
                    role=UserRole.ADMIN,
                    mobile_number=username,
                    is_active=True,
                    must_change_password=False,
                )
                db.add(user)
                print(f"Created new admin user '{username}'.")
        db.commit()
    finally:
        db.close()


if __name__ == "__main__":
    main()
