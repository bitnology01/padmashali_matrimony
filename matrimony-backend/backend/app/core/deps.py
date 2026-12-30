import secrets
from datetime import datetime, timedelta, timezone
from fastapi import Depends, Header, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.database import get_db
from app.core.security import decode_access_token
from app.models import Subscription, SubscriptionStatus, User, UserRole

settings = get_settings()
bearer_scheme = HTTPBearer(auto_error=True)
IST = timezone(timedelta(hours=5, minutes=30))


def ist_today():
    """Return today's date in Indian Standard Time (IST)."""
    return datetime.now(IST).date()


def _decode_active_user(
    credentials: HTTPAuthorizationCredentials,
    db: Session,
) -> User:
    """Decode Bearer JWT and return the active User without session-flag check."""
    try:
        payload = decode_access_token(credentials.credentials)
        user_id = int(payload["sub"])
    except (ValueError, KeyError, TypeError):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired authentication credentials",
        )

    user = db.get(User, user_id)
    if not user or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Account is inactive or not found",
        )
    return user


def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> User:
    """Validate Bearer JWT and return the active User."""
    user = _decode_active_user(credentials, db)
    if user.role != UserRole.ADMIN and not user.is_logged_in:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Session has been logged out. Please login again.",
        )
    return user


def get_user_for_consent(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> User:
    """Validate Bearer JWT for first-login consent before is_logged_in is marked."""
    user = _decode_active_user(credentials, db)
    if user.role != UserRole.ADMIN and user.terms_accepted_at is not None and not user.is_logged_in:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Session has been logged out. Please login again.",
        )
    return user


def get_current_active_user(current_user: User = Depends(get_current_user)) -> User:
    """Block access until temporary password has been changed."""
    if current_user.must_change_password:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Temporary password must be changed before accessing this resource",
        )
    return current_user


def require_admin(current_user: User = Depends(get_current_active_user)) -> User:
    if current_user.role != UserRole.ADMIN:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Admin access required")
    return current_user


def require_bride(current_user: User = Depends(get_current_active_user)) -> User:
    if current_user.role != UserRole.BRIDE:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Bride access required")
    return current_user


def require_groom(current_user: User = Depends(get_current_active_user)) -> User:
    if current_user.role != UserRole.GROOM:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Groom access required")
    return current_user


def require_bride_or_groom(current_user: User = Depends(get_current_active_user)) -> User:
    if current_user.role not in (UserRole.BRIDE, UserRole.GROOM):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="User access required")
    return current_user


def require_visitor(current_user: User = Depends(get_current_active_user)) -> User:
    if current_user.role != UserRole.VISITOR:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Visitor access required")
    return current_user


def has_valid_subscription(db: Session, user_id: int) -> bool:
    """Check whether the user has an active, non-expired subscription (IST date)."""
    today = ist_today()
    sub = (
        db.query(Subscription)
        .filter(
            Subscription.user_id == user_id,
            Subscription.subscription_status == SubscriptionStatus.ACTIVE,
            Subscription.expiry_date >= today,
        )
        .first()
    )
    return sub is not None


def require_active_bride_subscription(
    current_user: User = Depends(require_bride),
    db: Session = Depends(get_db),
) -> User:
    """Enforce that the Bride has a valid, non-expired subscription."""
    if not has_valid_subscription(db, current_user.id):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Active subscription required to browse or send requests",
        )
    return current_user


def verify_cron_secret(x_cron_secret: str = Header(..., alias="X-Cron-Secret")) -> None:
    """Validate internal cron header using constant-time comparison."""
    if not secrets.compare_digest(x_cron_secret, settings.CRON_SECRET):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Invalid cron secret")
