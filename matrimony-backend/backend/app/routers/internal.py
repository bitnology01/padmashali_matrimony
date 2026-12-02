from datetime import datetime, timedelta, timezone
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import ist_today, verify_cron_secret
from app.models import AppSetting, Subscription, SubscriptionStatus
from app.services.notification_service import create_notification

router = APIRouter(prefix="/api/internal", tags=["Internal / Cron"])


@router.post("/cron/daily-subscriptions", dependencies=[Depends(verify_cron_secret)])
def run_daily_subscription_job(db: Session = Depends(get_db)):
    """Mark expired subscriptions (IST date) and send idempotent expiry-reminder notifications."""
    today = ist_today()
    settings_row = db.query(AppSetting).first()
    reminder_days = settings_row.expiry_reminder_days if settings_row else 7
    reminder_cutoff = today + timedelta(days=reminder_days)

    expired_subs = (
        db.query(Subscription)
        .filter(
            Subscription.subscription_status == SubscriptionStatus.ACTIVE,
            Subscription.expiry_date < today,
        )
        .all()
    )
    for sub in expired_subs:
        sub.subscription_status = SubscriptionStatus.EXPIRED
        create_notification(
            db,
            user_id=sub.user_id,
            title="Subscription Expired",
            message="Your subscription has expired. Please contact Admin to renew.",
            notification_type="SUBSCRIPTION_EXPIRED",
        )

    nearing_subs = (
        db.query(Subscription)
        .filter(
            Subscription.subscription_status == SubscriptionStatus.ACTIVE,
            Subscription.expiry_date >= today,
            Subscription.expiry_date <= reminder_cutoff,
            Subscription.expiry_reminder_sent_at.is_(None),
        )
        .all()
    )
    for sub in nearing_subs:
        sub.expiry_reminder_sent_at = datetime.now(timezone.utc)
        create_notification(
            db,
            user_id=sub.user_id,
            title="Subscription Nearing Expiry",
            message=f"Your subscription expires on {sub.expiry_date}.",
            notification_type="SUBSCRIPTION_EXPIRING",
        )

    db.commit()
    return {"expired_count": len(expired_subs), "reminders_sent": len(nearing_subs)}
