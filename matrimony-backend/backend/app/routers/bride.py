from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import has_valid_subscription, require_active_bride_subscription, require_bride
from app.models import (
    AppSetting,
    MatchRequest,
    MatchRequestStatus,
    Profile,
    ProfileStatus,
    User,
)
from app.schemas.schemas import MatchRequestCreate, MatchRequestOut, ProfilePublicOut
from app.services.cloudinary_service import get_signed_image_url
from app.services.notification_service import create_notification, notify_admins

router = APIRouter(tags=["Bride"])


def _sign_images(profile: Profile) -> Profile:
    for img in profile.images:
        img.image_url = get_signed_image_url(img.cloudinary_public_id)
    return profile


@router.get("/api/bride/grooms", response_model=list[ProfilePublicOut])
def browse_grooms(
    education: str | None = None,
    occupation: str | None = None,
    location: str | None = None,
    marital_status: str | None = None,
    min_height_cm: int | None = None,
    max_height_cm: int | None = None,
    skip: int = 0,
    limit: int = Query(default=20, le=50),
    current_user: User = Depends(require_active_bride_subscription),
    db: Session = Depends(get_db),
):
    """Browse eligible, active Groom profiles with optional filters. Requires active Bride subscription."""
    query = (
        db.query(Profile)
        .join(User, Profile.user_id == User.id)
        .filter(
            Profile.gender == "GROOM",
            Profile.profile_status == ProfileStatus.ACTIVE,
            User.is_active.is_(True),
        )
    )

    if education:
        query = query.filter(Profile.education.ilike(f"%{education}%"))
    if occupation:
        query = query.filter(Profile.occupation.ilike(f"%{occupation}%"))
    if location:
        query = query.filter(Profile.current_location.ilike(f"%{location}%"))
    if marital_status:
        query = query.filter(Profile.marital_status == marital_status)
    if min_height_cm is not None:
        query = query.filter(Profile.height_cm >= min_height_cm)
    if max_height_cm is not None:
        query = query.filter(Profile.height_cm <= max_height_cm)

    grooms = query.order_by(Profile.created_at.desc()).offset(skip).limit(limit).all()
    return [_sign_images(g) for g in grooms]


@router.get("/api/bride/grooms/{groom_profile_id}", response_model=ProfilePublicOut)
def get_groom_detail(
    groom_profile_id: int,
    current_user: User = Depends(require_active_bride_subscription),
    db: Session = Depends(get_db),
):
    """View full profile of an eligible Groom. Never returns Bride profiles."""
    groom = (
        db.query(Profile)
        .join(User, Profile.user_id == User.id)
        .filter(
            Profile.id == groom_profile_id,
            Profile.gender == "GROOM",
            Profile.profile_status == ProfileStatus.ACTIVE,
            User.is_active.is_(True),
        )
        .first()
    )
    if not groom:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Groom profile not found or unavailable")
    return _sign_images(groom)


@router.post("/api/requests", response_model=MatchRequestOut, status_code=status.HTTP_201_CREATED)
def send_match_request(
    payload: MatchRequestCreate,
    current_user: User = Depends(require_active_bride_subscription),
    db: Session = Depends(get_db),
):
    """Send a matchmaking request from the logged-in Bride to a selected Groom."""
    bride_profile = db.query(Profile).filter(Profile.user_id == current_user.id).first()
    if not bride_profile or bride_profile.profile_status != ProfileStatus.ACTIVE:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Bride profile is not active")

    groom = (
        db.query(Profile)
        .join(User, Profile.user_id == User.id)
        .filter(
            Profile.id == payload.groom_profile_id,
            Profile.gender == "GROOM",
            Profile.profile_status == ProfileStatus.ACTIVE,
            User.is_active.is_(True),
        )
        .first()
    )
    if not groom:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Target Groom profile not eligible")

    app_settings = db.query(AppSetting).first()
    if app_settings and app_settings.require_groom_subscription:
        if not has_valid_subscription(db, groom.user_id):
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Groom subscription is not active")

    existing = (
        db.query(MatchRequest)
        .filter(
            MatchRequest.bride_profile_id == bride_profile.id,
            MatchRequest.groom_profile_id == groom.id,
        )
        .first()
    )
    if existing:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Request already sent to this Groom")

    req = MatchRequest(
        bride_profile_id=bride_profile.id,
        groom_profile_id=groom.id,
        status=MatchRequestStatus.PENDING,
    )
    db.add(req)
    create_notification(
        db,
        user_id=groom.user_id,
        title="New Match Request",
        message=f"You received a new match request from {bride_profile.full_name} ({bride_profile.profile_code}).",
        notification_type="NEW_REQUEST",
    )
    notify_admins(
        db,
        title="New Match Request",
        message=f"{bride_profile.full_name} ({bride_profile.profile_code}) sent a match request to {groom.full_name} ({groom.profile_code}).",
        notification_type="NEW_REQUEST",
    )
    db.commit()
    db.refresh(req)
    return req


@router.get("/api/requests/my-requests", response_model=list[MatchRequestOut])
def get_my_sent_requests(
    status_filter: MatchRequestStatus | None = None,
    current_user: User = Depends(require_bride),
    db: Session = Depends(get_db),
):
    """Return the logged-in Bride's own sent requests."""
    bride_profile = db.query(Profile).filter(Profile.user_id == current_user.id).first()
    if not bride_profile:
        return []

    query = db.query(MatchRequest).filter(MatchRequest.bride_profile_id == bride_profile.id)
    if status_filter:
        query = query.filter(MatchRequest.status == status_filter)
    return query.order_by(MatchRequest.request_date.desc()).all()
