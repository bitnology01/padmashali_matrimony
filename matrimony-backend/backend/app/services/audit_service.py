from typing import Any
from sqlalchemy.orm import Session

from app.models import AdminActivityLog


def log_admin_action(
    db: Session,
    admin_user_id: int,
    action: str,
    target: str,
    details: dict[str, Any] | None = None,
) -> None:
    """Record an auditable Admin action inside the current transaction."""
    entry = AdminActivityLog(
        admin_user_id=admin_user_id,
        action=action,
        target=target,
        details=details,
    )
    db.add(entry)
