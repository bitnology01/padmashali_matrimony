import json
import logging
import os
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models import Notification, User, UserDevice, UserRole

logger = logging.getLogger(__name__)


def _ensure_firebase_initialized() -> bool:
    """Lazily initialize Firebase Admin SDK if credentials are configured."""
    try:
        import firebase_admin  # type: ignore
        from firebase_admin import credentials  # type: ignore
    except ImportError:
        return False

    if firebase_admin._apps:
        return True

    settings = get_settings()
    if settings.FIREBASE_CREDENTIALS_JSON.strip():
        try:
            cred_dict = json.loads(settings.FIREBASE_CREDENTIALS_JSON)
            firebase_admin.initialize_app(credentials.Certificate(cred_dict))
            return True
        except Exception as exc:
            logger.warning("Failed to init Firebase from FIREBASE_CREDENTIALS_JSON: %s", exc)
            return False

    cred_path = settings.FIREBASE_CREDENTIALS_PATH.strip()
    if cred_path and os.path.isfile(cred_path):
        try:
            firebase_admin.initialize_app(credentials.Certificate(cred_path))
            return True
        except Exception as exc:
            logger.warning("Failed to init Firebase from FIREBASE_CREDENTIALS_PATH: %s", exc)
            return False

    return False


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
        devices = db.query(UserDevice).filter(UserDevice.user_id == user_id).all()
        tokens = [d.fcm_token for d in devices if d.fcm_token]
        if tokens and _ensure_firebase_initialized():
            try:
                from firebase_admin import messaging  # type: ignore

                msg = messaging.MulticastMessage(
                    notification=messaging.Notification(title=title, body=message),
                    data={
                        "type": notification_type,
                        "title": title,
                        "message": message,
                    },
                    android=messaging.AndroidConfig(
                        priority="high",
                        notification=messaging.AndroidNotification(
                            channel_id="padmashali_high_importance",
                        ),
                    ),
                    apns=messaging.APNSConfig(
                        payload=messaging.APNSPayload(
                            aps=messaging.Aps(sound="default"),
                        ),
                    ),
                    tokens=tokens,
                )
                batch_resp = messaging.send_each_for_multicast(msg)
                for idx, resp in enumerate(batch_resp.responses):
                    if not resp.success and resp.exception is not None:
                        err_text = str(resp.exception).lower()
                        if "unregistered" in err_text or "not a valid fcm" in err_text or "requested entity was not found" in err_text:
                            stale_token = tokens[idx]
                            db.query(UserDevice).filter(
                                UserDevice.fcm_token == stale_token
                            ).delete(synchronize_session=False)
            except Exception as exc:
                # Never fail a business transaction because push delivery failed
                logger.warning("FCM push skipped/failed for user %s: %s", user_id, exc)

    return notif


def notify_admins(
    db: Session,
    title: str,
    message: str,
    notification_type: str,
    send_push: bool = False,
) -> None:
    """Create in-app notifications for all active Admin accounts."""
    admins = (
        db.query(User)
        .filter(User.role == UserRole.ADMIN, User.is_active.is_(True))
        .all()
    )
    for admin_user in admins:
        create_notification(
            db,
            user_id=admin_user.id,
            title=title,
            message=message,
            notification_type=notification_type,
            send_push=send_push,
        )
