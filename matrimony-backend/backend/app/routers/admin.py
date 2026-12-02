import secrets
from datetime import timedelta
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import ist_today, require_admin
from app.core.security import hash_password
from app.models import (
    AdminActivityLog,
    AppSetting,
    CompanyDetail,
    MatchRequest,
    MatchRequestStatus,
    Payment,
    Profile,
    ProfileStatus,
    Receipt,
    Subscription,
    SubscriptionStatus,
    User,
    UserRole,
)
from app.schemas.schemas import (
    AdminCreateAccountRequest,
    AdminCreateAccountResponse,
    AdminProfileOut,
    AdminProfileUpdate,
    AppSettingsOut,
    AppSettingsUpdate,
    CompanyDetailOut,
    MatchRequestOut,
    OcrExtractRequest,
    OcrExtractResponse,
    PaymentCreate,
    PaymentOut,
    ProfileStatusUpdate,
    SubscriptionOut,
)
from app.services.audit_service import log_admin_action
from app.services.cloudinary_service import get_signed_image_url
from app.services.ocr_service import parse_biodata_text

router = APIRouter(prefix="/api/admin", tags=["Admin"])


def _generate_temp_password(length: int = 10) -> str:
    alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
    return "".join(secrets.choice(alphabet) for _ in range(length))


def _next_profile_code(db: Session, gender: str) -> str:
    prefix = "BRD" if gender == "BRIDE" else "GRM"
    count = db.query(func.count(Profile.id)).filter(Profile.gender == gender).scalar() or 0
    return f"{prefix}{1001 + count}"


@router.get("/dashboard")
def get_dashboard(
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Return summary count cards for the Admin dashboard."""
    today = ist_today()
    return {
        "total_brides": db.query(Profile).filter(Profile.gender == "BRIDE").count(),
        "total_grooms": db.query(Profile).filter(Profile.gender == "GROOM").count(),
        "active_profiles": db.query(Profile).filter(Profile.profile_status == ProfileStatus.ACTIVE).count(),
        "expired_subscriptions": db.query(Subscription).filter(Subscription.expiry_date < today).count(),
        "total_requests": db.query(MatchRequest).count(),
        "pending_requests": db.query(MatchRequest).filter(MatchRequest.status == MatchRequestStatus.PENDING).count(),
        "accepted_requests": db.query(MatchRequest).filter(MatchRequest.status == MatchRequestStatus.ACCEPTED).count(),
        "rejected_requests": db.query(MatchRequest).filter(MatchRequest.status == MatchRequestStatus.REJECTED).count(),
    }


@router.post("/ocr/extract", response_model=OcrExtractResponse)
def extract_ocr_fields(
    payload: OcrExtractRequest,
    current_user: User = Depends(require_admin),
):
    """Map on-device OCR text to structured profile fields for Admin review."""
    extracted, warnings = parse_biodata_text(payload.raw_text)
    return OcrExtractResponse(extracted_fields=extracted, warnings=warnings)


@router.post("/profiles", response_model=AdminCreateAccountResponse, status_code=status.HTTP_201_CREATED)
def create_account_and_profile(
    payload: AdminCreateAccountRequest,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Atomically create User, Profile, Subscription, optional Payment + Receipt, and Audit Log."""
    profile_code = _next_profile_code(db, payload.gender)
    username = profile_code.lower()
    temp_password = _generate_temp_password()
    role = UserRole.BRIDE if payload.gender == "BRIDE" else UserRole.GROOM

    user = User(
        username=username,
        password_hash=hash_password(temp_password),
        role=role,
        mobile_number=payload.mobile_number,
        is_active=True,
        must_change_password=True,
    )
    db.add(user)
    db.flush()

    profile_data = payload.profile.model_dump()
    profile = Profile(
        user_id=user.id,
        profile_code=profile_code,
        gender=payload.gender,
        admin_remarks=payload.admin_remarks,
        created_by=current_user.id,
        **profile_data,
    )
    db.add(profile)
    db.flush()

    app_settings = db.query(AppSetting).first()
    sub_days = payload.subscription_days or (app_settings.default_subscription_days if app_settings else 365)
    start_date = payload.payment_date or ist_today()
    expiry_date = start_date + timedelta(days=sub_days)

    subscription = Subscription(
        user_id=user.id,
        start_date=start_date,
        expiry_date=expiry_date,
        subscription_status=SubscriptionStatus.ACTIVE,
    )
    db.add(subscription)
    db.flush()

    receipt_number = None
    if payload.amount is not None:
        payment = Payment(
            user_id=user.id,
            subscription_id=subscription.id,
            amount=payload.amount,
            payment_date=start_date,
            payment_mode=payload.payment_mode,
            transaction_reference=payload.transaction_reference,
            payment_status=payload.payment_status,
            admin_remarks=payload.admin_remarks,
            created_by=current_user.id,
        )
        db.add(payment)
        db.flush()

        receipt_number = f"RCPT-{start_date.strftime('%Y%m%d')}-{payment.id:05d}"
        db.add(Receipt(payment_id=payment.id, receipt_number=receipt_number))

    log_admin_action(
        db,
        admin_user_id=current_user.id,
        action="CREATE_ACCOUNT",
        target=profile_code,
        details={"user_id": user.id, "role": role.value},
    )

    db.commit()
    return AdminCreateAccountResponse(
        profile_id=profile.id,
        profile_code=profile_code,
        user_id=user.id,
        username=username,
        temporary_password=temp_password,
        subscription_expiry=expiry_date,
        receipt_number=receipt_number,
    )


@router.get("/profiles", response_model=list[AdminProfileOut])
def list_profiles(
    gender: str | None = None,
    search: str | None = None,
    profile_status: ProfileStatus | None = None,
    skip: int = 0,
    limit: int = Query(default=20, le=100),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """List and search Bride/Groom profiles for Admin."""
    query = db.query(Profile)
    if gender:
        query = query.filter(Profile.gender == gender.upper())
    if profile_status:
        query = query.filter(Profile.profile_status == profile_status)
    if search:
        like = f"%{search}%"
        query = query.filter(
            (Profile.full_name.ilike(like))
            | (Profile.profile_code.ilike(like))
            | (Profile.contact_number.ilike(like))
        )
    profiles = query.order_by(Profile.created_at.desc()).offset(skip).limit(limit).all()
    for p in profiles:
        for img in p.images:
            img.image_url = get_signed_image_url(img.cloudinary_public_id)
    return profiles


@router.get("/profiles/{profile_id}", response_model=AdminProfileOut)
def get_profile_detail(
    profile_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Get full profile details including private admin_remarks."""
    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")
    for img in profile.images:
        img.image_url = get_signed_image_url(img.cloudinary_public_id)
    return profile


@router.put("/profiles/{profile_id}", response_model=AdminProfileOut)
def update_profile(
    profile_id: int,
    payload: AdminProfileUpdate,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Update any profile field and record an audit log entry."""
    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    for field, value in payload.model_dump(exclude_unset=True).items():
        setattr(profile, field, value)

    log_admin_action(db, current_user.id, "UPDATE_PROFILE", profile.profile_code)
    db.commit()
    db.refresh(profile)
    return profile


@router.patch("/profiles/{profile_id}/status")
def update_profile_status(
    profile_id: int,
    payload: ProfileStatusUpdate,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Suspend, reactivate, or deactivate a profile and its user account."""
    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    profile.profile_status = payload.profile_status
    if payload.is_active is not None:
        profile.user.is_active = payload.is_active
    else:
        profile.user.is_active = payload.profile_status == ProfileStatus.ACTIVE

    log_admin_action(
        db,
        current_user.id,
        "UPDATE_STATUS",
        profile.profile_code,
        {"profile_status": payload.profile_status.value},
    )
    db.commit()
    return {"message": "Status updated", "profile_status": profile.profile_status.value}


@router.post("/users/{user_id}/reset-password")
def reset_user_password(
    user_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Issue a new temporary password for a user and force change on next login."""
    user = db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    temp_password = _generate_temp_password()
    user.password_hash = hash_password(temp_password)
    user.must_change_password = True
    log_admin_action(db, current_user.id, "RESET_PASSWORD", user.username)
    db.commit()
    return {"username": user.username, "temporary_password": temp_password}


@router.get("/requests", response_model=list[MatchRequestOut])
def monitor_requests(
    status_filter: MatchRequestStatus | None = None,
    skip: int = 0,
    limit: int = Query(default=50, le=100),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Monitor all Bride-to-Groom requests across the platform."""
    query = db.query(MatchRequest)
    if status_filter:
        query = query.filter(MatchRequest.status == status_filter)
    return query.order_by(MatchRequest.request_date.desc()).offset(skip).limit(limit).all()


@router.post("/payments", response_model=PaymentOut, status_code=status.HTTP_201_CREATED)
def record_payment(
    payload: PaymentCreate,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Record a new offline payment/renewal, create subscription + receipt, and audit log."""
    user = db.get(User, payload.user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    app_settings = db.query(AppSetting).first()
    sub_days = payload.subscription_days or (app_settings.default_subscription_days if app_settings else 365)
    expiry_date = payload.payment_date + timedelta(days=sub_days)

    sub = Subscription(
        user_id=user.id,
        start_date=payload.payment_date,
        expiry_date=expiry_date,
        subscription_status=SubscriptionStatus.ACTIVE,
    )
    db.add(sub)
    db.flush()

    payment = Payment(
        user_id=user.id,
        subscription_id=sub.id,
        amount=payload.amount,
        payment_date=payload.payment_date,
        payment_mode=payload.payment_mode,
        transaction_reference=payload.transaction_reference,
        payment_status=payload.payment_status,
        admin_remarks=payload.admin_remarks,
        created_by=current_user.id,
    )
    db.add(payment)
    db.flush()

    receipt_number = f"RCPT-{payload.payment_date.strftime('%Y%m%d')}-{payment.id:05d}"
    db.add(Receipt(payment_id=payment.id, receipt_number=receipt_number))
    log_admin_action(db, current_user.id, "RECORD_PAYMENT", user.username, {"amount": str(payload.amount)})
    db.commit()
    db.refresh(payment)
    return payment


@router.get("/payments", response_model=list[PaymentOut])
def list_payments(
    skip: int = 0,
    limit: int = Query(default=50, le=100),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """List all payment records."""
    return db.query(Payment).order_by(Payment.payment_date.desc()).offset(skip).limit(limit).all()


@router.get("/subscriptions", response_model=list[SubscriptionOut])
def list_subscriptions(
    status_filter: SubscriptionStatus | None = None,
    skip: int = 0,
    limit: int = Query(default=50, le=100),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """List all subscriptions."""
    query = db.query(Subscription)
    if status_filter:
        query = query.filter(Subscription.subscription_status == status_filter)
    return query.order_by(Subscription.expiry_date.asc()).offset(skip).limit(limit).all()


@router.get("/activity-logs")
def list_activity_logs(
    skip: int = 0,
    limit: int = Query(default=50, le=100),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """View Admin audit trail."""
    return db.query(AdminActivityLog).order_by(AdminActivityLog.timestamp.desc()).offset(skip).limit(limit).all()


@router.get("/settings", response_model=AppSettingsOut)
def get_settings_endpoint(current_user: User = Depends(require_admin), db: Session = Depends(get_db)):
    row = db.query(AppSetting).first()
    if not row:
        row = AppSetting()
        db.add(row)
        db.commit()
        db.refresh(row)
    return row


@router.put("/settings", response_model=AppSettingsOut)
def update_settings_endpoint(
    payload: AppSettingsUpdate,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    row = db.query(AppSetting).first()
    if not row:
        row = AppSetting()
        db.add(row)
    for field, value in payload.model_dump(exclude_unset=True).items():
        setattr(row, field, value)
    log_admin_action(db, current_user.id, "UPDATE_SETTINGS", "app_settings")
    db.commit()
    db.refresh(row)
    return row


@router.put("/company-details", response_model=CompanyDetailOut)
def update_company_details(
    payload: CompanyDetailOut,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    row = db.query(CompanyDetail).first()
    if not row:
        row = CompanyDetail()
        db.add(row)
    for field, value in payload.model_dump().items():
        setattr(row, field, value)
    log_admin_action(db, current_user.id, "UPDATE_COMPANY_DETAILS", "company_details")
    db.commit()
    db.refresh(row)
    return row
