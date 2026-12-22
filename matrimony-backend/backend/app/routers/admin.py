import base64
import secrets
from datetime import datetime, timedelta, timezone
from fastapi import APIRouter, Depends, File, HTTPException, Query, UploadFile, status
from sqlalchemy import func
from sqlalchemy.orm import Session, joinedload, selectinload

from app.core.database import get_db
from app.core.deps import ist_today, require_admin
from app.core.security import encrypt_admin_password, hash_password
from app.models import (
    AdminActivityLog,
    Advertisement,
    AppSetting,
    CompanyDetail,
    MatchRequest,
    MatchRequestStatus,
    Notification,
    Payment,
    PaymentStatus,
    Profile,
    ProfileImage,
    ProfileStatus,
    Receipt,
    SharedProfile,
    Subscription,
    SubscriptionStatus,
    User,
    UserDevice,
    UserRole,
)
from app.schemas.schemas import (
    AdminCreateAccountRequest,
    AdminCreateAccountResponse,
    AdminProfileOut,
    AdminProfileUpdate,
    AdminResetPasswordRequest,
    AdminSubscriptionDatesUpdate,
    AdvertisementOut,
    AppSettingsOut,
    AppSettingsUpdate,
    CompanyDetailOut,
    MatchRequestOut,
    PaymentCreate,
    PaymentOut,
    PaymentStatusUpdate,
    ProfileStatusUpdate,
    SharedProfileCreate,
    SharedProfileOut,
    SubscriptionOut,
)
from app.services.audit_service import log_admin_action
from app.services.cloudinary_service import (
    MAX_IMAGE_BYTES,
    attach_signed_urls_to_profile,
    compress_image_to_limit,
    delete_profile_image,
    get_signed_image_url,
    upload_profile_image,
)
from app.services.notification_service import create_notification

router = APIRouter(prefix="/api/admin", tags=["Admin"])


def _generate_temp_password(length: int = 10) -> str:
    alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
    return "".join(secrets.choice(alphabet) for _ in range(length))


def _attach_signed_urls(profile: Profile) -> Profile:
    attach_signed_urls_to_profile(profile)
    return profile


def _attach_admin_fields(profile: Profile) -> Profile:
    attach_signed_urls_to_profile(profile)
    if profile.user:
        profile.username = profile.user.username
        profile.current_password = ""
        profile.is_logged_in = bool(profile.user.is_logged_in)
    return profile


def _next_profile_code(db: Session, gender: str) -> str:
    prefix = "BRD" if gender == "BRIDE" else "GRM"
    existing_codes = [
        code
        for (code,) in db.query(Profile.profile_code)
        .filter(Profile.profile_code.like(f"{prefix}%"))
        .all()
        if code
    ]
    max_num = 1000
    for code in existing_codes:
        suffix = code[len(prefix):]
        if suffix.isdigit():
            max_num = max(max_num, int(suffix))
    candidate_num = max_num + 1
    while True:
        candidate = f"{prefix}{candidate_num}"
        taken_profile = db.query(Profile.id).filter(Profile.profile_code == candidate).first()
        taken_user = db.query(User.id).filter(User.username == candidate.lower()).first()
        if not taken_profile and not taken_user:
            return candidate
        candidate_num += 1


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
        "total_requests": 0,
        "pending_requests": 0,
        "accepted_requests": 0,
        "rejected_requests": 0,
    }


def _normalize_phone_key(raw: str | None) -> str:
    digits = "".join(ch for ch in (raw or "") if ch.isdigit())
    digits = digits.lstrip("0")
    if len(digits) > 10 and digits.startswith("91"):
        digits = digits[-10:]
    return digits


@router.post("/profiles", response_model=AdminCreateAccountResponse, status_code=status.HTTP_201_CREATED)
def create_account_and_profile(
    payload: AdminCreateAccountRequest,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Atomically create User, Profile, Subscription, optional Payment + Receipt, and Audit Log."""
    import logging

    try:
        profile_code = _next_profile_code(db, payload.gender)
        unique_id_val = (payload.profile.unique_id or "").strip() or None
        if unique_id_val:
            dup_uid = (
                db.query(Profile.id)
                .filter(func.lower(Profile.unique_id) == unique_id_val.lower())
                .first()
            )
            if dup_uid:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="A user with this Unique ID already exists.",
                )

        username = profile_code.lower()
        temp_password = (
            payload.profile.date_of_birth.strftime("%d-%m-%Y")
            if payload.profile.date_of_birth
            else _generate_temp_password()
        )
        role = UserRole.BRIDE if payload.gender == "BRIDE" else UserRole.GROOM

        user = User(
            username=username,
            password_hash=hash_password(temp_password),
            admin_encrypted_password=encrypt_admin_password(temp_password),
            role=role,
            mobile_number=(
                payload.mobile_number
                or payload.profile.contact_number
                or payload.profile.contact_number_2
                or payload.profile.contact_number_3
                or ""
            ).strip(),
            is_active=True,
            must_change_password=False,
        )
        db.add(user)
        db.flush()

        profile_data = payload.profile.model_dump()
        profile_data["unique_id"] = unique_id_val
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
        start_date = payload.subscription_start_date or payload.payment_date or ist_today()
        if payload.subscription_expiry_date is not None:
            expiry_date = payload.subscription_expiry_date
        else:
            sub_days = payload.subscription_days or (app_settings.default_subscription_days if app_settings else 365)
            expiry_date = start_date + timedelta(days=sub_days)

        initial_sub_status = (
            SubscriptionStatus.CANCELLED
            if payload.payment_status in (PaymentStatus.UNPAID, PaymentStatus.REFUNDED)
            else SubscriptionStatus.ACTIVE
        )
        subscription = Subscription(
            user_id=user.id,
            start_date=start_date,
            expiry_date=expiry_date,
            subscription_status=initial_sub_status,
        )
        db.add(subscription)
        db.flush()

        receipt_number = None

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
    except HTTPException:
        raise
    except Exception as exc:
        db.rollback()
        logging.getLogger(__name__).exception("Create account failed: %s", exc)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to create account. Please check input details and try again.",
        )


@router.get("/profiles", response_model=list[AdminProfileOut])
def list_profiles(
    gender: str | None = None,
    search: str | None = None,
    profile_status: ProfileStatus | None = None,
    skip: int = 0,
    limit: int = Query(default=20, le=1000),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """List and search Bride/Groom profiles for Admin."""
    query = db.query(Profile).options(
        selectinload(Profile.images),
        selectinload(Profile.user),
    )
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
            | (Profile.contact_number_2.ilike(like))
            | (Profile.contact_number_3.ilike(like))
        )
    profiles = (
        query.order_by(Profile.profile_code.asc(), Profile.id.asc())
        .offset(skip)
        .limit(limit)
        .all()
    )
    for p in profiles:
        _attach_admin_fields(p)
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
    return _attach_admin_fields(profile)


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

    updates = payload.model_dump(exclude_unset=True)
    if "unique_id" in updates:
        uid_val = (updates["unique_id"] or "").strip() or None
        if uid_val:
            dup_uid = (
                db.query(Profile.id)
                .filter(
                    func.lower(Profile.unique_id) == uid_val.lower(),
                    Profile.id != profile_id,
                )
                .first()
            )
            if dup_uid:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="A user with this Unique ID already exists.",
                )
        updates["unique_id"] = uid_val

    for field, value in updates.items():
        setattr(profile, field, value)

    if "date_of_birth" in updates and updates["date_of_birth"] is not None:
        linked_user = db.get(User, profile.user_id)
        if linked_user and linked_user.role != UserRole.ADMIN:
            dob_pass = updates["date_of_birth"].strftime("%d-%m-%Y")
            linked_user.password_hash = hash_password(dob_pass)
            linked_user.admin_encrypted_password = encrypt_admin_password(dob_pass)

    log_admin_action(db, current_user.id, "UPDATE_PROFILE", profile.profile_code)
    db.commit()
    db.refresh(profile)
    return _attach_admin_fields(profile)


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
    create_notification(
        db,
        user_id=profile.user_id,
        title="Profile Status Updated",
        message=f"Your profile status has been updated to {payload.profile_status.value}.",
        notification_type="PROFILE_STATUS_UPDATED",
    )
    db.commit()
    return {"message": "Status updated", "profile_status": profile.profile_status.value}


@router.delete("/profiles/{profile_id}")
def delete_profile_completely(
    profile_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Permanently delete a profile, its user account, images, payments, receipts, subscriptions, and match requests."""
    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    user = db.get(User, profile.user_id)
    if user and user.role == UserRole.ADMIN:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Cannot delete an Admin user")

    profile_code = profile.profile_code
    full_name = profile.full_name
    user_id = profile.user_id

    # 1. Remove images from Cloudinary (best-effort) and DB
    for img in list(profile.images):
        try:
            delete_profile_image(img.cloudinary_public_id)
        except Exception:
            pass
        db.delete(img)

    kundli_public_id = (profile.horoscope_details or {}).get("kundli_public_id")
    if kundli_public_id:
        try:
            delete_profile_image(str(kundli_public_id))
        except Exception:
            pass

    # 2. Remove shared profiles referencing this profile
    db.query(SharedProfile).filter(
        (SharedProfile.shared_profile_id == profile_id)
        | (SharedProfile.recipient_profile_id == profile_id)
    ).delete(synchronize_session=False)

    # 3. Remove subscriptions, notifications, and devices for this user
    db.query(Subscription).filter(Subscription.user_id == user_id).delete(synchronize_session=False)
    db.query(Notification).filter(Notification.user_id == user_id).delete(synchronize_session=False)
    db.query(UserDevice).filter(UserDevice.user_id == user_id).delete(synchronize_session=False)

    # 4. Delete profile and user
    db.delete(profile)
    db.flush()
    if user:
        db.delete(user)

    log_admin_action(
        db,
        current_user.id,
        "DELETE_PROFILE",
        profile_code,
        {"full_name": full_name, "user_id": user_id},
    )
    db.commit()
    return {"message": f"Profile {profile_code} deleted completely"}


@router.post("/users/{user_id}/reset-password")
def reset_user_password(
    user_id: int,
    payload: AdminResetPasswordRequest | None = None,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Set a new password for a user (or generate a temporary password if none provided)."""
    user = db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    if payload and payload.new_password:
        new_password = payload.new_password
        user.must_change_password = False
    else:
        new_password = _generate_temp_password()
        user.must_change_password = True

    user.password_hash = hash_password(new_password)
    user.admin_encrypted_password = encrypt_admin_password(new_password)
    log_admin_action(db, current_user.id, "RESET_PASSWORD", user.username)
    create_notification(
        db,
        user_id=user.id,
        title="Password Reset",
        message="Your password has been reset by Admin. Please use your new password to sign in.",
        notification_type="PASSWORD_RESET",
    )
    db.commit()
    return {"username": user.username, "temporary_password": new_password}


@router.post("/users/{user_id}/force-logout")
def force_logout_user(
    user_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Force-clear a user's active login flag so they can log in on another device."""
    user = db.get(User, user_id)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
    if user.role == UserRole.ADMIN:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Cannot force-logout an Admin user")

    user.is_logged_in = False
    db.query(UserDevice).filter(UserDevice.user_id == user.id).delete(
        synchronize_session=False
    )
    log_admin_action(db, current_user.id, "FORCE_LOGOUT", user.username)
    db.commit()
    return {"message": f"{user.username} logged out", "user_id": user.id, "is_logged_in": False}


@router.get("/requests", response_model=list[MatchRequestOut])
def monitor_requests(
    status_filter: MatchRequestStatus | None = None,
    skip: int = 0,
    limit: int = Query(default=50, le=500),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Match requests are deprecated; return empty list."""
    return []
    if status_filter:
        query = query.filter(MatchRequest.status == status_filter)
    requests = (
        query.order_by(MatchRequest.request_date.desc())
        .offset(skip)
        .limit(limit)
        .all()
    )

    logs = (
        db.query(AdminActivityLog)
        .filter(
            AdminActivityLog.target == "match_request",
            AdminActivityLog.action.in_(
                ["PROCESS_MATCH_REQUEST", "REJECT_MATCH_REQUEST"]
            ),
        )
        .order_by(AdminActivityLog.timestamp.asc())
        .all()
    )
    admin_action_by_req: dict[int, tuple[str, datetime]] = {}
    for log in logs:
        if isinstance(log.details, dict) and log.details.get("request_id") is not None:
            try:
                req_id = int(log.details["request_id"])
            except (TypeError, ValueError):
                continue
            action = "ACCEPTED" if log.action == "PROCESS_MATCH_REQUEST" else "REJECTED"
            admin_action_by_req[req_id] = (action, log.timestamp)

    admin_user_ids = {
        uid for (uid,) in db.query(User.id).filter(User.role == UserRole.ADMIN).all()
    }

    out: list[MatchRequestOut] = []
    for req in requests:
        item = MatchRequestOut.model_validate(req)
        if req.id in admin_action_by_req:
            item.admin_action, item.admin_action_date = admin_action_by_req[req.id]
        elif req.status in (MatchRequestStatus.PENDING, MatchRequestStatus.ACCEPTED):
            item.admin_action = "ACCEPTED"
        elif (
            req.status == MatchRequestStatus.REJECTED
            and req.responded_by in admin_user_ids
        ):
            item.admin_action = "REJECTED"
            item.admin_action_date = req.response_date
        out.append(item)
    return out


@router.post("/requests/{request_id}/process", response_model=MatchRequestOut)
def process_match_request(
    request_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Admin mediator forwards an ADMIN_PENDING request to the target Groom."""
    req = db.get(MatchRequest, request_id)
    if not req:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Request not found")
    if req.status != MatchRequestStatus.ADMIN_PENDING:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Request is not awaiting admin review")

    req.status = MatchRequestStatus.PENDING
    bride = db.get(Profile, req.bride_profile_id)
    groom = db.get(Profile, req.groom_profile_id)

    from app.services.notification_service import create_notification

    if groom and bride:
        create_notification(
            db,
            user_id=groom.user_id,
            title="New Match Request",
            message=f"You received a new match request from {bride.full_name} ({bride.profile_code}).",
            notification_type="NEW_REQUEST",
        )
        create_notification(
            db,
            user_id=bride.user_id,
            title="Request Forwarded to Groom",
            message=f"Admin forwarded your match request to {groom.full_name} ({groom.profile_code}).",
            notification_type="REQUEST_FORWARDED",
        )

    log_admin_action(
        db,
        current_user.id,
        "PROCESS_MATCH_REQUEST",
        "match_request",
        {"request_id": req.id},
    )
    db.commit()
    db.refresh(req)
    return req


@router.post("/requests/{request_id}/reject", response_model=MatchRequestOut)
def reject_match_request_by_admin(
    request_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Admin mediator rejects an ADMIN_PENDING request before it reaches the Groom."""
    req = db.get(MatchRequest, request_id)
    if not req:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Request not found")
    if req.status != MatchRequestStatus.ADMIN_PENDING:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Request is not awaiting admin review")

    req.status = MatchRequestStatus.REJECTED
    req.response_date = datetime.now(timezone.utc)
    req.responded_by = current_user.id

    bride = db.get(Profile, req.bride_profile_id)
    groom = db.get(Profile, req.groom_profile_id)

    from app.services.notification_service import create_notification

    if bride and groom:
        create_notification(
            db,
            user_id=bride.user_id,
            title="Request Declined",
            message=f"Your match request for {groom.full_name} ({groom.profile_code}) was declined by Admin.",
            notification_type="REQUEST_REJECTED",
        )

    log_admin_action(
        db,
        current_user.id,
        "REJECT_MATCH_REQUEST",
        "match_request",
        {"request_id": req.id},
    )
    db.commit()
    db.refresh(req)
    return req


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

    sub_status = (
        SubscriptionStatus.CANCELLED
        if payload.payment_status in (PaymentStatus.UNPAID, PaymentStatus.REFUNDED)
        else SubscriptionStatus.ACTIVE
    )
    sub = Subscription(
        user_id=user.id,
        start_date=payload.payment_date,
        expiry_date=expiry_date,
        subscription_status=sub_status,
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
    create_notification(
        db,
        user_id=user.id,
        title="Payment Recorded",
        message=(
            f"Payment of ₹{payload.amount} ({payload.payment_status.value}) recorded. "
            f"Receipt: {receipt_number}. Subscription valid until {expiry_date.strftime('%d %b %Y')}."
        ),
        notification_type="PAYMENT_RECORDED",
    )
    db.commit()
    db.refresh(payment)
    return payment


@router.get("/payments", response_model=list[PaymentOut])
def list_payments(
    skip: int = 0,
    limit: int = Query(default=50, le=500),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Payments are deprecated; return empty list."""
    return []


@router.patch("/payments/{payment_id}/status", response_model=PaymentOut)
def update_payment_status(
    payment_id: int,
    payload: PaymentStatusUpdate,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Toggle/update payment status (Paid / Unpaid) and sync linked subscription."""
    payment = db.get(Payment, payment_id)
    if not payment:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment not found")

    payment.payment_status = payload.payment_status

    if payment.subscription_id:
        sub = db.get(Subscription, payment.subscription_id)
        if sub:
            if payload.payment_status == PaymentStatus.PAID:
                sub.subscription_status = SubscriptionStatus.ACTIVE
            elif payload.payment_status in (PaymentStatus.UNPAID, PaymentStatus.REFUNDED):
                sub.subscription_status = SubscriptionStatus.CANCELLED

    user = db.get(User, payment.user_id)
    if user:
        create_notification(
            db,
            user_id=user.id,
            title="Payment Status Updated",
            message=f"Your payment status has been updated to {payload.payment_status.value}.",
            notification_type="PAYMENT_STATUS_UPDATED",
        )
        log_admin_action(
            db,
            current_user.id,
            "UPDATE_PAYMENT_STATUS",
            user.username,
            {"payment_id": payment.id, "payment_status": payload.payment_status.value},
        )

    db.commit()
    db.refresh(payment)
    return payment


@router.post("/payments/{payment_id}/generate-bill", response_model=PaymentOut)
def generate_bill(
    payment_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Mark a payment's digital bill as generated after verifying admin digital signature is uploaded."""
    payment = db.get(Payment, payment_id)
    if not payment:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment not found")

    company = db.query(CompanyDetail).first()
    if not company or not (company.digital_signature_url or "").strip():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Digital signature is not uploaded. Please upload admin signature in Settings before generating the bill.",
        )

    payment.bill_generated = True
    log_admin_action(
        db,
        current_user.id,
        "GENERATE_BILL",
        f"payment:{payment.id}",
        {"payment_id": payment.id},
    )
    create_notification(
        db,
        payment.user_id,
        title="Digital Bill Ready",
        message="Your digital payment bill has been generated by Admin. You can now download it in the Payment section.",
        notification_type="BILL_GENERATED",
    )
    db.commit()
    db.refresh(payment)
    return payment


@router.delete("/payments/{payment_id}")
def delete_payment(
    payment_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Permanently delete a payment record, its receipt, and its unreferenced subscription."""
    payment = db.get(Payment, payment_id)
    if not payment:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment not found")

    sub_id = payment.subscription_id
    db.query(Receipt).filter(Receipt.payment_id == payment_id).delete(
        synchronize_session=False
    )
    log_admin_action(
        db,
        current_user.id,
        "DELETE_PAYMENT",
        f"payment:{payment_id}",
        {
            "payment_id": payment_id,
            "user_id": payment.user_id,
            "subscription_id": sub_id,
            "amount": str(payment.amount),
        },
    )
    db.delete(payment)
    db.flush()

    if sub_id is not None:
        remaining = (
            db.query(Payment)
            .filter(Payment.subscription_id == sub_id)
            .count()
        )
        if remaining == 0:
            sub = db.get(Subscription, sub_id)
            if sub:
                db.delete(sub)

    db.commit()
    return {"detail": "Payment deleted"}


@router.get("/subscriptions", response_model=list[SubscriptionOut])
def list_subscriptions(
    status_filter: SubscriptionStatus | None = None,
    skip: int = 0,
    limit: int = Query(default=50, le=500),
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
    limit: int = Query(default=50, le=500),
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
    for field, value in payload.model_dump(exclude={"bitnology_website_url"}).items():
        setattr(row, field, value)
    log_admin_action(db, current_user.id, "UPDATE_COMPANY_DETAILS", "company_details")
    db.commit()
    db.refresh(row)
    return row


@router.post("/company-details/signature", response_model=CompanyDetailOut)
async def upload_company_signature(
    file: UploadFile = File(...),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Upload the Admin digital signature image to Cloudinary and save URL in DB."""
    if file.content_type and file.content_type not in {"image/jpeg", "image/png", "image/webp"}:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Only JPEG, PNG, or WEBP signature images are allowed",
        )
    raw = await file.read()
    if not raw:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Signature image must be non-empty",
        )
    if len(raw) > MAX_IMAGE_BYTES:
        try:
            raw = compress_image_to_limit(raw, MAX_IMAGE_BYTES)
        except Exception:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Signature image exceeds 5 MB and could not be compressed",
            )

    from app.core.config import get_settings

    settings = get_settings()
    if settings.IMAGEKIT_PRIVATE_KEY and settings.IMAGEKIT_URL_ENDPOINT:
        _, sig_url = upload_profile_image(
            raw,
            folder="company/signature",
            public_id="admin_signature",
            overwrite=True,
            is_private=False,
        )
    else:
        content_type = (file.content_type or "image/png").lower()
        if not content_type.startswith("image/"):
            content_type = "image/png"
        b64 = base64.b64encode(raw).decode("ascii")
        sig_url = f"data:{content_type};base64,{b64}"

    row = db.query(CompanyDetail).first()
    if not row:
        row = CompanyDetail()
        db.add(row)
    row.digital_signature_url = sig_url
    log_admin_action(db, current_user.id, "UPLOAD_DIGITAL_SIGNATURE", "company_details")
    db.commit()
    db.refresh(row)
    return row


_ocr_key_lock = __import__("threading").Lock()
_ocr_key_index = 0


def _get_ordered_gemini_keys(settings) -> list[str]:
    """Return configured Gemini API keys rotated round-robin per scan (scan1->k1, scan2->k2, scan3->k3, scan4->k1)."""
    global _ocr_key_index
    keys = [
        k.strip()
        for k in (
            getattr(settings, "GEMINI_API_KEY", ""),
            getattr(settings, "GEMINI_API_KEY_2", ""),
            getattr(settings, "GEMINI_API_KEY_3", ""),
        )
        if k and k.strip()
    ]
    if not keys:
        return []
    with _ocr_key_lock:
        start = _ocr_key_index % len(keys)
        _ocr_key_index = (_ocr_key_index + 1) % len(keys)
    return keys[start:] + keys[:start]


@router.post("/ocr-biodata")
async def ocr_biodata(
    file: UploadFile = File(...),
    current_user: User = Depends(require_admin),
):
    """Extract structured biodata fields from a card image using Gemini API."""
    import json
    import logging
    import urllib.error
    import urllib.request
    from app.core.config import get_settings

    settings = get_settings()
    api_keys = _get_ordered_gemini_keys(settings)
    if not api_keys:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Please proceed with manual entry, currently OCR extraction is not working.",
        )

    raw = await file.read()
    if not raw:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Empty image file.",
        )
    if len(raw) > MAX_IMAGE_BYTES:
        try:
            raw = compress_image_to_limit(raw, MAX_IMAGE_BYTES)
        except Exception:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="OCR image exceeds 5 MB limit and could not be compressed.",
            )

    mime_type = (file.content_type or "image/jpeg").lower()
    if not mime_type.startswith("image/"):
        mime_type = "image/jpeg"

    b64_img = base64.b64encode(raw).decode("ascii")
    prompt = (
        "You are an expert OCR and biodata parser for Indian matrimony cards. "
        "The card may be in English, Marathi, Telugu, Hindi, or any other Indian language. "
        "Extract all available details from this biodata card image and return ONLY a valid JSON object "
        "with these exact keys (use empty string \"\" if a field is not present, and translate/transliterate values to clean English where appropriate):\n"
        "{\n"
        '  "full_name": "",\n'
        '  "gender": "GROOM or BRIDE (infer from context/photo/title, or empty string)",\n'
        '  "date_of_birth": "YYYY-MM-DD format if found, else empty string",\n'
        '  "birth_time": "",\n'
        '  "birth_place": "",\n'
        '  "height": "",\n'
        '  "complexion": "",\n'
        '  "religion": "",\n'
        '  "caste": "",\n'
        '  "gotra": "",\n'
        '  "rashi": "One of: Mesha (Aries), Vrishabha (Taurus), Mithuna (Gemini), Karka (Cancer), Simha (Leo), Kanya (Virgo), Tula (Libra), Vrishchika (Scorpio), Dhanu (Sagittarius), Makara (Capricorn), Kumbha (Aquarius), Meena (Pisces), or Unknown if not mentioned",\n'
        '  "education": "",\n'
        '  "occupation": "",\n'
        '  "annual_income": "",\n'
        '  "marital_status": "",\n'
        '  "father_name": "",\n'
        '  "father_occupation": "",\n'
        '  "mother_name": "",\n'
        '  "mother_occupation": "",\n'
        '  "brothers": "number of brothers as digits if mentioned, else empty string",\n'
        '  "brother_details": "names/marital/occupation details of brothers if mentioned",\n'
        '  "sisters": "number of sisters as digits if mentioned, else empty string",\n'
        '  "sister_details": "names/marital/occupation details of sisters if mentioned",\n'
        '  "siblings": "summary of brothers and sisters if unsplit",\n'
        '  "native_place": "",\n'
        '  "city": "city or town extracted/inferred from address or native place, else empty string",\n'
        '  "state": "state or province extracted/inferred from city or address, else empty string",\n'
        '  "country": "country extracted/inferred from city/state/address (e.g. India), else empty string",\n'
        '  "family_type_and_location": "",\n'
        '  "family_notes": "maternal uncle (mama), grandfather, or other family details if mentioned",\n'
        '  "address_line": "",\n'
        '  "contact_phones": ["list of all distinct phone/mobile numbers found in the image (up to 3, 10-digit numbers where possible)"],\n'
        '  "contact_phone": "first phone number if found, else empty string",\n'
        '  "about_me": "",\n'
        '  "partner_preferences": ""\n'
        "}"
    )

    payload = {
        "contents": [
            {
                "parts": [
                    {"text": prompt},
                    {"inline_data": {"mime_type": mime_type, "data": b64_img}},
                ]
            }
        ],
        "generationConfig": {"responseMimeType": "application/json"},
    }

    url = "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent"
    body_bytes = json.dumps(payload).encode("utf-8")
    last_exc: Exception | None = None

    for key_idx, api_key in enumerate(api_keys, start=1):
        req = urllib.request.Request(
            url,
            data=body_bytes,
            headers={
                "Content-Type": "application/json",
                "x-goog-api-key": api_key,
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                resp_data = json.loads(resp.read().decode("utf-8"))
            text = resp_data["candidates"][0]["content"]["parts"][0]["text"]
            parsed = json.loads(text)
            if not isinstance(parsed, dict):
                raise ValueError("Invalid JSON structure")
            raw_rashi = str(parsed.get("rashi") or "").strip()
            if not raw_rashi:
                parsed["rashi"] = "Unknown"
            raw_phones: list[str] = []
            if isinstance(parsed.get("contact_phones"), list):
                raw_phones.extend(str(x or "").strip() for x in parsed["contact_phones"])
            if parsed.get("contact_phone"):
                raw_phones.append(str(parsed.get("contact_phone") or "").strip())
            deduped_phones: list[str] = []
            for ph in raw_phones:
                cleaned = "".join(ch for ch in ph if ch.isdigit())
                if len(cleaned) > 10 and cleaned.startswith("91"):
                    cleaned = cleaned[-10:]
                val = cleaned or ph.strip()
                if val and val not in deduped_phones:
                    deduped_phones.append(val)
                if len(deduped_phones) >= 3:
                    break
            parsed["contact_phone"] = deduped_phones[0] if len(deduped_phones) > 0 else ""
            parsed["contact_phone_2"] = deduped_phones[1] if len(deduped_phones) > 1 else ""
            parsed["contact_phone_3"] = deduped_phones[2] if len(deduped_phones) > 2 else ""
            return parsed
        except urllib.error.HTTPError as exc:
            err_body = exc.read().decode("utf-8", errors="ignore")
            logging.getLogger(__name__).warning("OCR Gemini key #%d HTTP %s: %s", key_idx, exc.code, err_body)
            last_exc = exc
        except Exception as exc:
            logging.getLogger(__name__).warning("OCR Gemini key #%d failed: %s", key_idx, exc)
            last_exc = exc

    logging.getLogger(__name__).error("All Gemini OCR keys failed. Last error: %s", last_exc)
    raise HTTPException(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        detail="Please proceed with manual entry, currently OCR extraction is not working.",
    )


@router.get("/shared-profiles", response_model=list[SharedProfileOut])
def list_shared_profiles(
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """List all profiles shared by Admin (sender/shared -> recipient)."""
    shares = db.query(SharedProfile).order_by(SharedProfile.shared_at.desc()).all()
    if not shares:
        return []

    profile_ids = {s.shared_profile_id for s in shares} | {s.recipient_profile_id for s in shares}
    profiles_by_id = {
        p.id: _attach_signed_urls(p)
        for p in db.query(Profile)
        .options(joinedload(Profile.images))
        .filter(Profile.id.in_(profile_ids))
        .all()
    }

    out: list[SharedProfileOut] = []
    for s in shares:
        sp = profiles_by_id.get(s.shared_profile_id)
        rp = profiles_by_id.get(s.recipient_profile_id)
        if not sp or not rp:
            continue
        out.append(
            SharedProfileOut(
                id=s.id,
                shared_profile_id=s.shared_profile_id,
                recipient_profile_id=s.recipient_profile_id,
                shared_at=s.shared_at,
                shared_profile=sp,
                recipient_profile=rp,
            )
        )
    return out


@router.post("/shared-profiles", response_model=SharedProfileOut, status_code=status.HTTP_201_CREATED)
def share_profile_with_user(
    payload: SharedProfileCreate,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Unidirectionally share `shared_profile_id` (A) with `recipient_profile_id` (B)."""
    if payload.shared_profile_id == payload.recipient_profile_id:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Cannot share a profile with itself")

    shared_profile = (
        db.query(Profile)
        .options(joinedload(Profile.images))
        .filter(Profile.id == payload.shared_profile_id)
        .first()
    )
    recipient_profile = (
        db.query(Profile)
        .options(joinedload(Profile.images))
        .filter(Profile.id == payload.recipient_profile_id)
        .first()
    )
    if not shared_profile or not recipient_profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    if shared_profile.gender == recipient_profile.gender:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Shared profile and recipient must be opposite genders",
        )

    existing = (
        db.query(SharedProfile)
        .filter(
            SharedProfile.shared_profile_id == payload.shared_profile_id,
            SharedProfile.recipient_profile_id == payload.recipient_profile_id,
        )
        .first()
    )
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="This profile has already been shared with this user",
        )

    share = SharedProfile(
        shared_profile_id=payload.shared_profile_id,
        recipient_profile_id=payload.recipient_profile_id,
        shared_by=current_user.id,
    )
    db.add(share)
    create_notification(
        db,
        user_id=recipient_profile.user_id,
        title="Profile Shared by Admin",
        message=f"Admin shared {shared_profile.full_name}'s profile with you. Open Admin Shared to view full details.",
        notification_type="ADMIN_SHARED_PROFILE",
    )
    log_admin_action(
        db,
        current_user.id,
        "SHARE_PROFILE",
        f"{shared_profile.profile_code} -> {recipient_profile.profile_code}",
    )
    db.commit()
    db.refresh(share)

    return SharedProfileOut(
        id=share.id,
        shared_profile_id=share.shared_profile_id,
        recipient_profile_id=share.recipient_profile_id,
        shared_at=share.shared_at,
        shared_profile=_attach_signed_urls(shared_profile),
        recipient_profile=_attach_signed_urls(recipient_profile),
    )


@router.delete("/shared-profiles/{share_id}")
def delete_shared_profile(
    share_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    share = db.get(SharedProfile, share_id)
    if not share:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Share record not found")
    db.delete(share)
    db.commit()
    return {"message": "Share record removed"}


MAX_ADVERTISEMENTS = 10


def _serialize_advertisement(ad: Advertisement) -> AdvertisementOut:
    url = ad.image_url
    if ad.cloudinary_public_id:
        try:
            url = get_signed_image_url(ad.cloudinary_public_id)
        except Exception:
            url = ad.image_url
    return AdvertisementOut(
        id=ad.id,
        title=ad.title,
        image_url=url,
        display_order=ad.display_order,
        created_at=ad.created_at,
    )


async def _upload_ad_bytes(file: UploadFile) -> tuple[str, str]:
    allowed = {"image/jpeg", "image/png", "image/webp"}
    if (file.content_type or "").lower() not in allowed:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Only JPEG, PNG, or WEBP advertisement images are allowed",
        )
    raw = await file.read()
    if not raw:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Advertisement image must be non-empty",
        )
    if len(raw) > MAX_IMAGE_BYTES:
        try:
            raw = compress_image_to_limit(raw, MAX_IMAGE_BYTES)
        except Exception:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Advertisement image exceeds 5 MB and could not be compressed",
            )

    from app.core.config import get_settings

    settings = get_settings()
    if settings.IMAGEKIT_PRIVATE_KEY and settings.IMAGEKIT_URL_ENDPOINT:
        public_id, url = upload_profile_image(
            raw,
            folder="advertisements",
            is_private=True,
        )
        return public_id, url

    content_type = (file.content_type or "image/png").lower()
    b64 = base64.b64encode(raw).decode("ascii")
    return "", f"data:{content_type};base64,{b64}"


@router.get("/advertisements", response_model=list[AdvertisementOut])
def list_advertisements(
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    ads = (
        db.query(Advertisement)
        .order_by(Advertisement.display_order.asc(), Advertisement.id.asc())
        .all()
    )
    return [_serialize_advertisement(ad) for ad in ads]


@router.post("/advertisements", response_model=AdvertisementOut, status_code=status.HTTP_201_CREATED)
async def upload_advertisement(
    file: UploadFile = File(...),
    title: str | None = Query(default=None, max_length=120),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    count = db.query(func.count(Advertisement.id)).scalar() or 0
    if count >= MAX_ADVERTISEMENTS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Maximum {MAX_ADVERTISEMENTS} advertisement images are allowed",
        )
    public_id, url = await _upload_ad_bytes(file)
    ad = Advertisement(
        title=(title or "").strip() or None,
        cloudinary_public_id=public_id,
        image_url=url,
        display_order=int(count),
    )
    db.add(ad)
    log_admin_action(db, current_user.id, "UPLOAD_ADVERTISEMENT", file.filename or "ad_image")
    db.commit()
    db.refresh(ad)
    return _serialize_advertisement(ad)


@router.put("/advertisements/{ad_id}", response_model=AdvertisementOut)
async def replace_advertisement(
    ad_id: int,
    file: UploadFile = File(...),
    title: str | None = Query(default=None, max_length=120),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    ad = db.get(Advertisement, ad_id)
    if not ad:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Advertisement not found")
    old_public_id = ad.cloudinary_public_id
    public_id, url = await _upload_ad_bytes(file)
    ad.cloudinary_public_id = public_id
    ad.image_url = url
    if title is not None:
        ad.title = title.strip() or None
    log_admin_action(db, current_user.id, "REPLACE_ADVERTISEMENT", f"ad:{ad_id}")
    db.commit()
    db.refresh(ad)
    if old_public_id and old_public_id != public_id:
        delete_profile_image(old_public_id)
    return _serialize_advertisement(ad)


@router.delete("/advertisements/{ad_id}")
def delete_advertisement(
    ad_id: int,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    ad = db.get(Advertisement, ad_id)
    if not ad:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Advertisement not found")
    old_public_id = ad.cloudinary_public_id
    db.delete(ad)
    log_admin_action(db, current_user.id, "DELETE_ADVERTISEMENT", f"ad:{ad_id}")
    db.commit()
    if old_public_id:
        delete_profile_image(old_public_id)
    return {"message": "Advertisement deleted"}


@router.patch("/profiles/{profile_id}/subscription", response_model=SubscriptionOut)
def update_profile_subscription_dates(
    profile_id: int,
    payload: AdminSubscriptionDatesUpdate,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Update or create the latest subscription start and expiry dates for a profile."""
    if payload.expiry_date <= payload.start_date:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="End date must be after start date",
        )

    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    sub = (
        db.query(Subscription)
        .filter(Subscription.user_id == profile.user_id)
        .order_by(Subscription.id.desc())
        .first()
    )
    new_status = (
        SubscriptionStatus.ACTIVE
        if payload.expiry_date >= ist_today()
        else SubscriptionStatus.EXPIRED
    )
    if sub:
        sub.start_date = payload.start_date
        sub.expiry_date = payload.expiry_date
        sub.subscription_status = new_status
        sub.expiry_reminder_sent_at = None
    else:
        sub = Subscription(
            user_id=profile.user_id,
            start_date=payload.start_date,
            expiry_date=payload.expiry_date,
            subscription_status=new_status,
        )
        db.add(sub)

    log_admin_action(
        db,
        current_user.id,
        "UPDATE_SUBSCRIPTION_DATES",
        f"{profile.profile_code}: {payload.start_date} -> {payload.expiry_date}",
    )
    db.commit()
    db.refresh(sub)
    return sub


def _get_or_create_company_detail(db: Session) -> CompanyDetail:
    details = db.query(CompanyDetail).first()
    if not details:
        details = CompanyDetail(
            company_name="Padmashali Matrimony",
            contact_email="support@padmashalimatrimony.in",
            contact_phone="9028724449",
            address="Solapur, Maharashtra, India",
        )
        db.add(details)
        db.flush()
    return details


@router.post("/legal/privacy-policy")
async def upload_privacy_policy_file(
    file: UploadFile = File(...),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Upload a .txt file to update the Privacy Policy content."""
    raw_bytes = await file.read()
    try:
        text = raw_bytes.decode("utf-8").strip()
    except UnicodeDecodeError:
        text = raw_bytes.decode("latin-1").strip()
    if not text:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Uploaded privacy policy file is empty.",
        )

    details = _get_or_create_company_detail(db)
    details.privacy_policy = text
    log_admin_action(
        db,
        current_user.id,
        "UPDATE_PRIVACY_POLICY",
        file.filename or "privacy_policy.txt",
    )
    db.commit()
    return {"message": "Privacy policy updated", "privacy_policy": text}


@router.post("/legal/terms")
async def upload_terms_and_conditions_file(
    file: UploadFile = File(...),
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Upload a .txt file to update the Terms & Conditions content."""
    raw_bytes = await file.read()
    try:
        text = raw_bytes.decode("utf-8").strip()
    except UnicodeDecodeError:
        text = raw_bytes.decode("latin-1").strip()
    if not text:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Uploaded Terms & Conditions file is empty.",
        )

    details = _get_or_create_company_detail(db)
    details.terms_and_conditions = text
    log_admin_action(
        db,
        current_user.id,
        "UPDATE_TERMS_AND_CONDITIONS",
        file.filename or "terms_and_conditions.txt",
    )
    db.commit()
    return {"message": "Terms & Conditions updated", "terms_and_conditions": text}


@router.put("/legal/terms")
def update_terms_and_conditions(
    payload: dict,
    current_user: User = Depends(require_admin),
    db: Session = Depends(get_db),
):
    """Update Terms & Conditions content from the admin app."""
    text = str(payload.get("terms_and_conditions") or "").strip()
    if not text:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Terms & Conditions content cannot be empty.",
        )

    details = _get_or_create_company_detail(db)
    details.terms_and_conditions = text
    log_admin_action(
        db,
        current_user.id,
        "UPDATE_TERMS_AND_CONDITIONS",
        f"length={len(text)}",
    )
    db.commit()
    return {"message": "Terms & Conditions updated", "terms_and_conditions": text}
