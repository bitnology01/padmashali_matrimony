from fastapi import APIRouter, Depends, File, HTTPException, Query, Response, UploadFile, status
from sqlalchemy.orm import Session, joinedload

from app.core.database import get_db
from app.core.deps import get_current_active_user, require_bride_or_groom
from app.models import (
    Advertisement,
    AppSetting,
    CompanyDetail,
    Notification,
    Payment,
    Profile,
    ProfileImage,
    Receipt,
    SharedProfile,
    Subscription,
    User,
    UserDevice,
    UserRole,
)
from app.schemas.schemas import (
    AdvertisementOut,
    DeviceTokenRequest,
    NotificationOut,
    PaymentOut,
    ProfileImageOut,
    ProfilePublicOut,
    SharedProfileOut,
    SubscriptionOut,
    UserProfileUpdate,
)
from app.services.cloudinary_service import (
    MAX_IMAGE_BYTES,
    attach_signed_urls_to_profile,
    compress_image_to_limit,
    delete_profile_image,
    get_signed_image_url,
    upload_profile_image,
)
from app.services.pdf_service import generate_receipt_pdf

router = APIRouter(tags=["Shared User (Bride & Groom)"])

ALLOWED_IMAGE_TYPES = {"image/jpeg", "image/png", "image/webp"}


def _attach_signed_urls(profile: Profile) -> Profile:
    attach_signed_urls_to_profile(profile)
    return profile


async def _validate_and_read_image(file: UploadFile) -> bytes:
    if file.content_type not in ALLOWED_IMAGE_TYPES:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Only JPEG, PNG, or WEBP images are allowed")
    file_bytes = await file.read()
    if not file_bytes:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Empty image file")
    if len(file_bytes) > MAX_IMAGE_BYTES:
        try:
            file_bytes = compress_image_to_limit(file_bytes, MAX_IMAGE_BYTES)
        except Exception:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Image exceeds 5 MB limit and could not be compressed")
    return file_bytes


def _overwrite_profile_image(
    db: Session,
    profile: Profile,
    img: ProfileImage,
    file_bytes: bytes,
    uploaded_by: int,
) -> ProfileImage:
    """Overwrite an existing ProfileImage asset in Cloudinary and update its DB record."""
    folder = f"{profile.gender.lower()}_profiles/{profile.profile_code}"
    public_id, url = upload_profile_image(
        file_bytes,
        folder,
        public_id=img.cloudinary_public_id,
        overwrite=True,
    )
    img.cloudinary_public_id = public_id
    img.image_url = url
    img.uploaded_by = uploaded_by
    db.commit()
    db.refresh(img)
    img.image_url = get_signed_image_url(img.cloudinary_public_id)
    return img


@router.get("/api/profiles/me", response_model=ProfilePublicOut)
def get_my_profile(
    current_user: User = Depends(require_bride_or_groom),
    db: Session = Depends(get_db),
):
    """Fetch the logged-in Bride or Groom's own profile."""
    profile = db.query(Profile).filter(Profile.user_id == current_user.id).first()
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")
    return _attach_signed_urls(profile)


@router.patch("/api/profiles/me", response_model=ProfilePublicOut)
def update_my_profile(
    payload: UserProfileUpdate,
    current_user: User = Depends(require_bride_or_groom),
    db: Session = Depends(get_db),
):
    """Update only user-editable fields on the logged-in user's own profile."""
    profile = db.query(Profile).filter(Profile.user_id == current_user.id).first()
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    protected_fields = {
        "full_name",
        "date_of_birth",
        "contact_number",
        "contact_number_2",
        "contact_number_3",
        "whatsapp_number",
        "lifestyle_details",
        "weight_kg",
        "native_place",
        "current_location",
        "community_details",
        "institution",
        "education_field",
        "employer_or_business",
        "work_location",
    }
    for field, value in payload.model_dump(exclude_unset=True).items():
        if field in protected_fields:
            continue
        setattr(profile, field, value)

    db.commit()
    db.refresh(profile)
    return _attach_signed_urls(profile)


@router.post("/api/profiles/{profile_id}/images", response_model=ProfileImageOut, status_code=status.HTTP_201_CREATED)
async def upload_photo(
    profile_id: int,
    file: UploadFile = File(...),
    replace_image_id: int | None = None,
    photo_type: str = Query(default="gallery", pattern="^(biodata|gallery|kundli)$"),
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Upload a profile photo (max 4 standard + 1 optional kundli), or overwrite an existing photo."""
    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    if current_user.role != UserRole.ADMIN and profile.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to upload to this profile")

    file_bytes = await _validate_and_read_image(file)

    if replace_image_id is not None:
        existing_img = (
            db.query(ProfileImage)
            .filter(ProfileImage.id == replace_image_id, ProfileImage.profile_id == profile_id)
            .first()
        )
        if not existing_img:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Image to replace not found")
        return _overwrite_profile_image(db, profile, existing_img, file_bytes, current_user.id)

    folder = f"{profile.gender.lower()}_profiles/{profile.profile_code}"

    if photo_type == "kundli":
        existing_kundli = (
            db.query(ProfileImage)
            .filter(ProfileImage.profile_id == profile_id, ProfileImage.display_order == 99)
            .first()
        )
        if existing_kundli:
            return _overwrite_profile_image(db, profile, existing_kundli, file_bytes, current_user.id)
        public_id, url = upload_profile_image(file_bytes, folder)
        img = ProfileImage(
            profile_id=profile.id,
            cloudinary_public_id=public_id,
            image_url=url,
            is_primary=False,
            display_order=99,
            uploaded_by=current_user.id,
        )
        db.add(img)
        db.commit()
        db.refresh(img)
        img.image_url = get_signed_image_url(img.cloudinary_public_id)
        return img

    max_photos = 4

    existing_count = (
        db.query(ProfileImage)
        .filter(ProfileImage.profile_id == profile_id, ProfileImage.display_order != 99)
        .count()
    )
    if existing_count >= max_photos:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=f"Maximum {max_photos} photos allowed per profile")

    public_id, url = upload_profile_image(file_bytes, folder)

    has_primary = (
        db.query(ProfileImage)
        .filter(
            ProfileImage.profile_id == profile_id,
            ProfileImage.display_order != 99,
            ProfileImage.is_primary.is_(True),
        )
        .first()
        is not None
    )
    # First uploaded image (Biodata) is never primary by default;
    # the first personal/profile image (2nd upload) becomes primary.
    make_primary = (existing_count >= 1) and not has_primary

    img = ProfileImage(
        profile_id=profile.id,
        cloudinary_public_id=public_id,
        image_url=url,
        is_primary=make_primary,
        display_order=existing_count + 1,
        uploaded_by=current_user.id,
    )
    db.add(img)
    db.commit()
    db.refresh(img)
    img.image_url = get_signed_image_url(img.cloudinary_public_id)
    return img


@router.put("/api/profiles/{profile_id}/images/{image_id}", response_model=ProfileImageOut)
async def replace_photo(
    profile_id: int,
    image_id: int,
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Overwrite an existing profile photo in place (including the primary/card photo)."""
    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    if current_user.role != UserRole.ADMIN and profile.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to update this photo")

    img = db.query(ProfileImage).filter(ProfileImage.id == image_id, ProfileImage.profile_id == profile_id).first()
    if not img:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Image not found")

    file_bytes = await _validate_and_read_image(file)
    return _overwrite_profile_image(db, profile, img, file_bytes, current_user.id)


@router.delete("/api/profiles/{profile_id}/images/{image_id}")
def delete_photo(
    profile_id: int,
    image_id: int,
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Delete a photo from a profile. Admin can delete any; users only their own."""
    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    if current_user.role != UserRole.ADMIN and profile.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to delete this photo")

    img = db.query(ProfileImage).filter(ProfileImage.id == image_id, ProfileImage.profile_id == profile_id).first()
    if not img:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Image not found")

    total_photos = db.query(ProfileImage).filter(ProfileImage.profile_id == profile_id).count()
    if total_photos <= 1:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="At least one primary photo is compulsory and cannot be deleted.",
        )

    if current_user.role != UserRole.ADMIN:
        protected_ids = {
            row[0]
            for row in db.query(ProfileImage.id)
            .filter(ProfileImage.profile_id == profile_id)
            .order_by(ProfileImage.id.asc())
            .limit(2)
            .all()
        }
        if img.id in protected_ids:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Biodata and Profile Image are compulsory and cannot be deleted.",
            )

    was_primary = img.is_primary
    delete_profile_image(img.cloudinary_public_id)
    db.delete(img)
    db.flush()

    if was_primary:
        replacement = db.query(ProfileImage).filter(ProfileImage.profile_id == profile_id).first()
        if replacement:
            replacement.is_primary = True

    db.commit()
    return {"message": "Photo deleted"}


@router.patch("/api/profiles/{profile_id}/images/{image_id}/primary")
def set_primary_photo(
    profile_id: int,
    image_id: int,
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Mark one photo as the primary profile photo."""
    profile = db.get(Profile, profile_id)
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found")

    if current_user.role != UserRole.ADMIN and profile.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized")

    img = db.query(ProfileImage).filter(ProfileImage.id == image_id, ProfileImage.profile_id == profile_id).first()
    if not img:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Image not found")

    db.query(ProfileImage).filter(ProfileImage.profile_id == profile_id).update({"is_primary": False})
    img.is_primary = True
    db.commit()
    return {"message": "Primary photo updated"}


@router.get("/api/subscriptions/me", response_model=list[SubscriptionOut])
def get_my_subscriptions(
    current_user: User = Depends(require_bride_or_groom),
    db: Session = Depends(get_db),
):
    """Return the logged-in user's subscription history."""
    return db.query(Subscription).filter(Subscription.user_id == current_user.id).order_by(Subscription.id.desc()).all()


@router.get("/api/payments/my-payments", response_model=list[PaymentOut])
def get_my_payments(
    current_user: User = Depends(require_bride_or_groom),
    db: Session = Depends(get_db),
):
    """Payments are deprecated; return empty list."""
    return []


def _build_receipt_pdf_response(receipt: Receipt, current_user: User, db: Session) -> Response:
    payment = receipt.payment
    if current_user.role != UserRole.ADMIN and payment.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to access this receipt")
    if current_user.role != UserRole.ADMIN and (payment.payment_status.value or "").upper() != "PAID":
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Bill can only be downloaded once payment status is PAID.")
    if current_user.role != UserRole.ADMIN and not payment.bill_generated:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Digital bill has not been generated by Admin yet.",
        )

    profile = db.query(Profile).filter(Profile.user_id == payment.user_id).first()
    company = db.query(CompanyDetail).first()
    sub = payment.subscription

    created_time = payment.created_at.strftime("%I:%M %p") if payment.created_at else ""
    pdf_bytes = generate_receipt_pdf(
        company_name=company.company_name if company else "Padmashali Matrimony",
        receipt_number=receipt.receipt_number,
        payment_date=str(payment.payment_date),
        payment_time=created_time,
        customer_name=profile.full_name if profile else f"User #{payment.user_id}",
        profile_code=profile.profile_code if profile else "N/A",
        amount=str(payment.amount),
        payment_mode=payment.payment_mode.value,
        transaction_reference=payment.transaction_reference,
        subscription_period=f"{sub.start_date} to {sub.expiry_date}" if sub else "N/A",
        payment_status=payment.payment_status.value,
        contact_phone=(company.contact_phone or "9028724449") if company else "9028724449",
        company_address=(company.address or "Solapur") if company else "Solapur",
        member_name=profile.full_name if profile else f"User #{payment.user_id}",
        member_address=((profile.address or {}).get("city") or profile.current_location or profile.native_place or "") if profile else "",
        subscription_start=str(sub.start_date) if sub else "",
        subscription_expiry=str(sub.expiry_date) if sub else "",
        digital_signature_url=company.digital_signature_url if company else None,
        admin_remarks=payment.admin_remarks or "",
    )

    return Response(
        content=pdf_bytes,
        media_type="application/pdf",
        headers={"Content-Disposition": f'attachment; filename="{receipt.receipt_number}.pdf"'},
    )


@router.get("/api/receipts/{receipt_id}")
def download_receipt(
    receipt_id: int,
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Generate and stream the PDF receipt. Users can download only their own; Admin can download any."""
    receipt = db.get(Receipt, receipt_id)
    if not receipt:
        receipt = db.query(Receipt).filter(Receipt.payment_id == receipt_id).first()
    if not receipt:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Receipt not found")
    return _build_receipt_pdf_response(receipt, current_user, db)


@router.get("/api/payments/{payment_id}/receipt")
def download_receipt_by_payment(
    payment_id: int,
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Generate and stream the PDF receipt by payment ID."""
    payment = db.get(Payment, payment_id)
    if not payment:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Payment not found")
    if current_user.role != UserRole.ADMIN and payment.user_id != current_user.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to access this receipt")
    if current_user.role != UserRole.ADMIN and not payment.bill_generated:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Digital bill has not been generated by Admin yet.",
        )

    receipt = db.query(Receipt).filter(Receipt.payment_id == payment_id).first()
    if not receipt:
        receipt_number = f"RCPT-{payment.payment_date.strftime('%Y%m%d')}-{payment.id:05d}"
        receipt = Receipt(payment_id=payment.id, receipt_number=receipt_number)
        db.add(receipt)
        db.commit()
        db.refresh(receipt)
    return _build_receipt_pdf_response(receipt, current_user, db)


@router.get("/api/notifications", response_model=list[NotificationOut])
def get_notifications(
    skip: int = 0,
    limit: int = 50,
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Return paginated in-app notifications for the current user."""
    return (
        db.query(Notification)
        .filter(Notification.user_id == current_user.id)
        .order_by(Notification.created_at.desc())
        .offset(skip)
        .limit(min(limit, 100))
        .all()
    )


@router.patch("/api/notifications/{notification_id}/read")
def mark_notification_read(
    notification_id: int,
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Mark a notification as read."""
    notif = db.query(Notification).filter(Notification.id == notification_id, Notification.user_id == current_user.id).first()
    if not notif:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Notification not found")
    notif.is_read = True
    db.commit()
    return {"message": "Notification marked as read"}


@router.post("/api/notifications/device-token")
def register_device_token(
    payload: DeviceTokenRequest,
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Register or update the user's FCM device token."""
    existing = db.query(UserDevice).filter(UserDevice.fcm_token == payload.fcm_token).first()
    if existing:
        existing.user_id = current_user.id
        existing.platform = payload.platform
    else:
        db.add(UserDevice(user_id=current_user.id, fcm_token=payload.fcm_token, platform=payload.platform))
    db.commit()
    return {"message": "Device token registered"}


@router.get("/api/shared-profiles/me", response_model=list[SharedProfileOut])
def get_my_shared_profiles(
    current_user: User = Depends(require_bride_or_groom),
    db: Session = Depends(get_db),
):
    """Return profiles explicitly shared by Admin with the logged-in Bride or Groom."""
    my_profile = db.query(Profile).filter(Profile.user_id == current_user.id).first()
    if not my_profile:
        return []

    shares = (
        db.query(SharedProfile)
        .filter(SharedProfile.recipient_profile_id == my_profile.id)
        .order_by(SharedProfile.shared_at.desc())
        .all()
    )
    if not shares:
        return []

    shared_ids = [s.shared_profile_id for s in shares]
    profiles_by_id = {
        p.id: _attach_signed_urls(p)
        for p in db.query(Profile)
        .options(joinedload(Profile.images))
        .filter(Profile.id.in_(shared_ids))
        .all()
    }

    out: list[SharedProfileOut] = []
    for s in shares:
        target = profiles_by_id.get(s.shared_profile_id)
        if not target:
            continue
        out.append(
            SharedProfileOut(
                id=s.id,
                shared_profile_id=s.shared_profile_id,
                recipient_profile_id=s.recipient_profile_id,
                shared_at=s.shared_at,
                shared_profile=ProfilePublicOut.model_validate(target),
                recipient_profile=None,
            )
        )
    return out


@router.get("/api/advertisements", response_model=list[AdvertisementOut])
def get_public_advertisements(
    current_user: User = Depends(get_current_active_user),
    db: Session = Depends(get_db),
):
    """Return active advertisement images (up to 10) for logged-in users."""
    ads = (
        db.query(Advertisement)
        .order_by(Advertisement.display_order.asc(), Advertisement.id.asc())
        .limit(10)
        .all()
    )
    out: list[AdvertisementOut] = []
    for ad in ads:
        url = ad.image_url
        if ad.cloudinary_public_id:
            try:
                url = get_signed_image_url(ad.cloudinary_public_id)
            except Exception:
                url = ad.image_url
        out.append(
            AdvertisementOut(
                id=ad.id,
                title=ad.title,
                image_url=url,
                display_order=ad.display_order,
                created_at=ad.created_at,
            )
        )
    return out
