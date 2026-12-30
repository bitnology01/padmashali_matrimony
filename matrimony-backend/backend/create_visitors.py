"""Create or update the four Visitor users in the database.

Usage:
    python create_visitors.py
"""
from sqlalchemy import text

from app.core.database import Base, SessionLocal, engine
from app.core.security import hash_password
from app.models import User, UserRole

VISITORS = [
    ("9325626960", "9325626960"),
    ("8857976714", "8857976714"),
    ("9822356766", "9822356766"),
    ("9075566789", "9075566789"),
]


def _ensure_visitor_enum() -> None:
    if engine.dialect.name == "postgresql":
        with engine.connect().execution_options(isolation_level="AUTOCOMMIT") as conn:
            conn.execute(text("ALTER TYPE userrole ADD VALUE IF NOT EXISTS 'VISITOR'"))


def main() -> None:
    Base.metadata.create_all(bind=engine)
    _ensure_visitor_enum()
    db = SessionLocal()
    try:
        for username, password in VISITORS:
            user = db.query(User).filter(User.username == username).first()
            if user:
                user.password_hash = hash_password(password)
                user.role = UserRole.VISITOR
                user.mobile_number = username
                user.is_active = True
                user.must_change_password = False
                print(f"Updated existing visitor user '{username}'.")
            else:
                user = User(
                    username=username,
                    password_hash=hash_password(password),
                    role=UserRole.VISITOR,
                    mobile_number=username,
                    is_active=True,
                    must_change_password=False,
                )
                db.add(user)
                print(f"Created new visitor user '{username}'.")
        db.commit()
    finally:
        db.close()


if __name__ == "__main__":
    main()
