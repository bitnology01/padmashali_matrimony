import logging
from sqlalchemy.orm import Session

from app.models import Notification, UserDevice

logger = logging.getLogger(__name__)


def create_notification(
    db: Session,
    user_id: int,
    title: str,
    message: str,
    notification_type: str,
    send_push: bool = True,
) -> Notification:
    """Persist notification in PostgreSQL and optionally dispatch FCM push."""
    notif = Notification(
        user_id=user_id,
        title=title,
        message=message,
        notification_type=notification_type,
    )
    db.add(notif)

    if send_push:
        tokens = [
            d.fcm_token
            for d in db.query(UserDevice).filter(UserDevice.user_id == user_id).all()
        ]
        if tokens:
            try:
                from firebase_admin import messaging  # type: ignore

                msg = messaging.MulticastMessage(
                    notification=messaging.Notification(title=title, body=message),
                    tokens=tokens,
                )
                messaging.send_each_for_multicast(msg)
            except Exception as exc:
                # Never fail a business transaction because push delivery failed
                logger.warning("FCM push skipped/failed for user %s: %s", user_id, exc)

    return notif
