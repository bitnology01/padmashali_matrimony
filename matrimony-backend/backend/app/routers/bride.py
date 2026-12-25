from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import String, case, cast, func, or_
from sqlalchemy.orm import Session, selectinload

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
from app.services.cloudinary_service import attach_signed_urls_to_profile
from app.services.notification_service import create_notification, notify_admins

router = APIRouter(tags=["Bride"])


def _sign_images(profile: Profile) -> Profile:
    attach_signed_urls_to_profile(profile)
    return profile


@router.get("/api/bride/grooms", response_model=list[ProfilePublicOut])
def browse_grooms(
    response: Response,
    education: str | None = None,
    occupation: str | None = None,
    location: str | None = None,
    marital_status: str | None = None,
    min_height_cm: int | None = None,
    max_height_cm: int | None = None,
    search: str | None = None,
    skip: int = 0,
    limit: int = Query(default=20, le=500),
    current_user: User = Depends(require_active_bride_subscription),
    db: Session = Depends(get_db),
):
    """Browse eligible, active Groom profiles with optional filters. Requires active Bride subscription."""
    query = (
        db.query(Profile)
        .options(selectinload(Profile.images))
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
        query = query.filter(cast(Profile.address, String).ilike(f"%{location}%"))
    if marital_status:
        query = query.filter(Profile.marital_status == marital_status)
    if min_height_cm is not None:
        query = query.filter(Profile.height_cm >= min_height_cm)
    if max_height_cm is not None:
        query = query.filter(Profile.height_cm <= max_height_cm)
    if search and search.strip():
        q = f"%{search.strip()}%"
        query = query.filter(
            or_(
                Profile.full_name.ilike(q),
                Profile.unique_id.ilike(q),
                Profile.profile_code.ilike(q),
                Profile.occupation.ilike(q),
                Profile.education.ilike(q),
                cast(Profile.address, String).ilike(q),
            )
        )

    rows = (
        query.with_entities(Profile, func.count(Profile.id).over().label("total_count"))
        .order_by(
            case(
                (or_(Profile.unique_id.is_(None), func.trim(Profile.unique_id) == ""), 1),
                else_=0,
            ).asc(),
            func.length(func.trim(func.coalesce(Profile.unique_id, ""))).asc(),
            func.lower(func.trim(func.coalesce(Profile.unique_id, ""))).asc(),
            Profile.id.asc(),
        )
        .offset(skip)
        .limit(limit)
        .all()
    )
    total = int(rows[0][1]) if rows else (0 if skip == 0 else query.count())
    response.headers["X-Total-Count"] = str(total)
    return [_sign_images(r[0]) for r in rows]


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
        status=MatchRequestStatus.ADMIN_PENDING,
    )
    db.add(req)
    notify_admins(
        db,
        title="New Request for Admin Review",
        message=f"{bride_profile.full_name} ({bride_profile.profile_code}) requested {groom.full_name} ({groom.profile_code}). Open Connections to process or reject.",
        notification_type="ADMIN_REVIEW_REQUEST",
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
    """Match requests are deprecated; return empty list."""
    return []
