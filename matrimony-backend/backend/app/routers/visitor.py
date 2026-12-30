from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import String, case, cast, func, or_
from sqlalchemy.orm import Session, selectinload

from app.core.database import get_db
from app.core.deps import require_visitor
from app.models import Profile, ProfileStatus, User
from app.schemas.schemas import ProfilePublicOut
from app.services.cloudinary_service import attach_signed_urls_to_profile

router = APIRouter(prefix="/api/visitor", tags=["Visitor"])


def _sanitize_for_visitor(profile: Profile) -> ProfilePublicOut:
    """Attach signed URLs and strip contact/address fields before returning to a Visitor."""
    attach_signed_urls_to_profile(profile)
    out = ProfilePublicOut.model_validate(profile)
    out.contact_number = None
    out.contact_number_2 = None
    out.contact_number_3 = None
    out.whatsapp_number = None
    out.email = None
    if isinstance(out.address, dict):
        sanitized_addr = dict(out.address)
        sanitized_addr.pop("full_address", None)
        out.address = sanitized_addr
    return out


def _base_active_profiles_query(db: Session):
    return (
        db.query(Profile)
        .options(selectinload(Profile.images))
        .join(User, Profile.user_id == User.id)
        .filter(
            Profile.profile_status == ProfileStatus.ACTIVE,
            User.is_active.is_(True),
        )
    )


@router.get("/counts")
def get_visitor_counts(
    current_user: User = Depends(require_visitor),
    db: Session = Depends(get_db),
):
    """Return active total, bride, and groom counts for the Visitor dashboard."""
    base = (
        db.query(Profile.gender, func.count(Profile.id))
        .join(User, Profile.user_id == User.id)
        .filter(
            Profile.profile_status == ProfileStatus.ACTIVE,
            User.is_active.is_(True),
        )
        .group_by(Profile.gender)
        .all()
    )
    brides = 0
    grooms = 0
    for gender, cnt in base:
        g = str(gender or "").upper()
        if g == "BRIDE":
            brides = int(cnt)
        elif g == "GROOM":
            grooms = int(cnt)
    return {
        "total": brides + grooms,
        "brides": brides,
        "grooms": grooms,
    }


@router.get("/profiles", response_model=list[ProfilePublicOut])
def browse_profiles_for_visitor(
    response: Response,
    gender: str | None = Query(default=None, pattern="^(BRIDE|GROOM)$"),
    search: str | None = None,
    skip: int = 0,
    limit: int = Query(default=20, le=500),
    current_user: User = Depends(require_visitor),
    db: Session = Depends(get_db),
):
    """Browse active Bride and Groom profiles (with optional gender filter and search)."""
    query = _base_active_profiles_query(db)
    if gender:
        query = query.filter(Profile.gender == gender)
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
    return [_sanitize_for_visitor(r[0]) for r in rows]


@router.get("/profiles/{profile_id}", response_model=ProfilePublicOut)
def get_profile_detail_for_visitor(
    profile_id: int,
    current_user: User = Depends(require_visitor),
    db: Session = Depends(get_db),
):
    """Return a single active profile with contact/address stripped for Visitor."""
    profile = _base_active_profiles_query(db).filter(Profile.id == profile_id).first()
    if not profile:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Profile not found or unavailable")
    return _sanitize_for_visitor(profile)
