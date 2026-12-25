from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import String, case, cast, func, or_
from sqlalchemy.orm import Session, selectinload

from app.core.database import get_db
from app.core.deps import has_valid_subscription, require_groom
from app.models import (
    AppSetting,
    MatchRequest,
    MatchRequestStatus,
    Profile,
    ProfileStatus,
    User,
)
from app.schemas.schemas import MatchRequestOut, MatchRequestRespond, ProfilePublicOut
from app.services.cloudinary_service import attach_signed_urls_to_profile
from app.services.notification_service import create_notification, notify_admins

router = APIRouter(tags=["Groom"])


def _sign_images(profile: Profile) -> Profile:
    attach_signed_urls_to_profile(profile)
    return profile


def _check_groom_browse_subscription(db: Session, current_user: User) -> None:
    app_settings = db.query(AppSetting).first()
    if app_settings and app_settings.require_groom_subscription:
        if not has_valid_subscription(db, current_user.id):
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Active subscription required to browse profiles",
            )


@router.get("/api/groom/brides", response_model=list[ProfilePublicOut])
def browse_brides(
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
    current_user: User = Depends(require_groom),
    db: Session = Depends(get_db),
):
    """Browse eligible, active Bride profiles with optional filters."""
    _check_groom_browse_subscription(db, current_user)
    query = (
        db.query(Profile)
        .options(selectinload(Profile.images))
        .join(User, Profile.user_id == User.id)
        .filter(
            Profile.gender == "BRIDE",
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


@router.get("/api/groom/brides/{bride_profile_id}", response_model=ProfilePublicOut)
def get_bride_detail(
    bride_profile_id: int,
    current_user: User = Depends(require_groom),
    db: Session = Depends(get_db),
):
    """View full profile of an eligible Bride. Never returns Groom profiles."""
    _check_groom_browse_subscription(db, current_user)
    bride = (
        db.query(Profile)
        .join(User, Profile.user_id == User.id)
        .filter(
            Profile.id == bride_profile_id,
            Profile.gender == "BRIDE",
            Profile.profile_status == ProfileStatus.ACTIVE,
            User.is_active.is_(True),
        )
        .first()
    )
    if not bride:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Bride profile not found or unavailable",
        )
    return _sign_images(bride)


@router.get("/api/groom/assigned-brides", response_model=list[MatchRequestOut])
def get_assigned_brides(
    status_filter: MatchRequestStatus | None = None,
    current_user: User = Depends(require_groom),
    db: Session = Depends(get_db),
):
    """Match requests are deprecated; return empty list."""
    return []


@router.get("/api/groom/assigned-brides/{bride_profile_id}", response_model=ProfilePublicOut)
def get_assigned_bride_detail(
    bride_profile_id: int,
    current_user: User = Depends(require_groom),
    db: Session = Depends(get_db),
):
    """View full profile of a Bride whose request was forwarded by Admin to this Groom."""
    groom_profile = db.query(Profile).filter(Profile.user_id == current_user.id).first()
    if not groom_profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Groom profile not found")

    req = (
        db.query(MatchRequest)
        .filter(
            MatchRequest.bride_profile_id == bride_profile_id,
            MatchRequest.groom_profile_id == groom_profile.id,
            (
                MatchRequest.status.in_([MatchRequestStatus.PENDING, MatchRequestStatus.ACCEPTED])
                | (
                    (MatchRequest.status == MatchRequestStatus.REJECTED)
                    & (MatchRequest.responded_by == current_user.id)
                )
            ),
        )
        .first()
    )
    if not req:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to view this Bride profile")

    bride = db.get(Profile, bride_profile_id)
    if not bride:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Bride profile not found")
    return _sign_images(bride)


@router.patch("/api/requests/{request_id}/respond", response_model=MatchRequestOut)
def respond_to_request(
    request_id: int,
    payload: MatchRequestRespond,
    current_user: User = Depends(require_groom),
    db: Session = Depends(get_db),
):
    """Accept or Reject a PENDING request addressed to the logged-in Groom."""
    groom_profile = db.query(Profile).filter(Profile.user_id == current_user.id).first()
    if not groom_profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Groom profile not found")

    req = db.get(MatchRequest, request_id)
    if not req or req.groom_profile_id != groom_profile.id:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Not authorized to respond to this request")

    if req.status != MatchRequestStatus.PENDING:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Request has already been responded to")

    req.status = MatchRequestStatus.ACCEPTED if payload.action == "ACCEPT" else MatchRequestStatus.REJECTED
    req.response_date = datetime.now(timezone.utc)
    req.responded_by = current_user.id

    bride = db.get(Profile, req.bride_profile_id)
    if bride:
        create_notification(
            db,
            user_id=bride.user_id,
            title=f"Request {req.status.value.title()}",
            message=f"{groom_profile.full_name} ({groom_profile.profile_code}) has {req.status.value.lower()} your match request.",
            notification_type=f"REQUEST_{req.status.value}",
        )
        notify_admins(
            db,
            title=f"Match Request {req.status.value.title()}",
            message=f"{groom_profile.full_name} ({groom_profile.profile_code}) {req.status.value.lower()} {bride.full_name} ({bride.profile_code})'s match request.",
            notification_type=f"REQUEST_{req.status.value}",
        )

    db.commit()
    db.refresh(req)
    return req
