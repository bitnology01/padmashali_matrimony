import math
import threading
import time
from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, Request, status
from fastapi.responses import HTMLResponse
from slowapi import Limiter
from slowapi.util import get_remote_address
from sqlalchemy import func
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.deps import get_current_user, get_user_for_consent
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_refresh_token,
    encrypt_admin_password,
    hash_password,
    verify_password,
)
from app.models import AppSetting, CompanyDetail, Profile, User, UserDevice, UserRole
from app.schemas.schemas import (
    ChangePasswordRequest,
    CompanyDetailOut,
    LoginRequest,
    RefreshRequest,
    TokenResponse,
)
from app.services.legal_service import render_legal_html, resolve_legal_texts

router = APIRouter(tags=["Auth & Public"])

MAX_FAILED_LOGIN_ATTEMPTS = 5
LOGIN_LOCKOUT_SECONDS = 15 * 60
_login_lock = threading.Lock()
_failed_login_attempts: dict[str, tuple[int, float | None]] = {}


def _get_real_client_ip(request: Request) -> str:
    xff = (request.headers.get("x-forwarded-for") or "").strip()
    if xff:
        first_ip = xff.split(",")[0].strip()
        if first_ip:
            return first_ip
    x_real_ip = (request.headers.get("x-real-ip") or "").strip()
    if x_real_ip:
        return x_real_ip
    return get_remote_address(request)


def _check_login_lockout(login_key: str) -> None:
    if not login_key:
        return
    now = time.time()
    with _login_lock:
        entry = _failed_login_attempts.get(login_key)
        if not entry:
            return
        _, locked_until = entry
        if locked_until is not None:
            if now < locked_until:
                remaining_mins = max(1, math.ceil((locked_until - now) / 60))
                raise HTTPException(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    detail=(
                        f"Too many failed login attempts. This login name is locked for "
                        f"{remaining_mins} minute(s). Please try again later."
                    ),
                )
            _failed_login_attempts.pop(login_key, None)


def _record_failed_login(login_key: str) -> None:
    if not login_key:
        return
    now = time.time()
    with _login_lock:
        count, locked_until = _failed_login_attempts.get(login_key, (0, None))
        if locked_until is not None and now >= locked_until:
            count = 0
        count += 1
        if count >= MAX_FAILED_LOGIN_ATTEMPTS:
            _failed_login_attempts[login_key] = (count, now + LOGIN_LOCKOUT_SECONDS)
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Too many failed login attempts. This login name is locked for 15 minutes.",
            )
        _failed_login_attempts[login_key] = (count, None)


def _reset_failed_login(*keys: str) -> None:
    with _login_lock:
        for k in keys:
            cleaned = k.strip().lower()
            if cleaned:
                _failed_login_attempts.pop(cleaned, None)


limiter = Limiter(key_func=_get_real_client_ip)


@router.get("/api/auth/search-names")
@limiter.limit("120/minute")
def search_names(
    request: Request,
    q: str = "",
    db: Session = Depends(get_db),
):
    """Return active user full names matching all query tokens as substrings in any order."""
    tokens = [t.lower() for t in q.strip().split() if t]
    if not tokens:
        return {"names": []}
    query = (
        db.query(Profile.full_name)
        .join(User, User.id == Profile.user_id)
        .filter(
            User.is_active == True,  # noqa: E712
            User.role != UserRole.ADMIN,
        )
    )
    for token in tokens:
        escaped = token.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
        query = query.filter(func.lower(Profile.full_name).like(f"%{escaped}%", escape="\\"))
    rows = (
        query
        .order_by(func.lower(Profile.full_name).asc())
        .limit(20)
        .all()
    )
    seen: set[str] = set()
    names: list[str] = []
    for (name,) in rows:
        cleaned = (name or "").strip()
        key = cleaned.lower()
        if cleaned and key not in seen:
            seen.add(key)
            names.append(cleaned)
    return {"names": names}


@router.post("/api/auth/login", response_model=TokenResponse)
@limiter.limit("120/minute")
def login(request: Request, payload: LoginRequest, db: Session = Depends(get_db)):
    """Authenticate Admin (username/password) or Bride/Groom (full_name or unique_id / birthdate)."""
    identifier = " ".join(payload.username.strip().split())
    secret = payload.password.strip()
    login_key = identifier.lower()

    _check_login_lockout(login_key)

    def _matches_secret(p: Profile, u: User | None) -> bool:
        if not u:
            return False
        dob_matches = p.date_of_birth is not None and (
            p.date_of_birth.strftime("%d-%m-%Y") == secret
            or p.date_of_birth.strftime("%Y-%m-%d") == secret
        )
        return dob_matches or verify_password(secret, u.password_hash)

    matched_profile: Profile | None = None
    user: User | None = None

    name_matches = (
        db.query(Profile)
        .filter(func.lower(func.trim(Profile.full_name)) == login_key)
        .all()
    )
    if name_matches:
        valid_pairs: list[tuple[Profile, User]] = []
        for p in name_matches:
            u = db.get(User, p.user_id)
            if u and _matches_secret(p, u):
                valid_pairs.append((p, u))
        if len(valid_pairs) > 1:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Multiple profiles share this name and birth date. Please log in using your Unique ID.",
            )
        if len(valid_pairs) == 0:
            _record_failed_login(login_key)
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid Name or Birth Date",
            )
        matched_profile, user = valid_pairs[0]
    else:
        uid_match = (
            db.query(Profile)
            .filter(func.lower(Profile.unique_id) == login_key)
            .first()
        )
        if uid_match:
            u = db.get(User, uid_match.user_id)
            if not u or not _matches_secret(uid_match, u):
                _record_failed_login(login_key)
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid Name or Birth Date",
                )
            matched_profile = uid_match
            user = u
        else:
            user = (
                db.query(User)
                .filter(
                    User.username == identifier,
                    User.role.in_([UserRole.ADMIN, UserRole.VISITOR]),
                )
                .first()
            )
            if not user or not verify_password(payload.password, user.password_hash):
                _record_failed_login(login_key)
                raise HTTPException(
                    status_code=status.HTTP_401_UNAUTHORIZED,
                    detail="Invalid Name or Birth Date",
                )

    if not user.is_active:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Account is suspended or deactivated")

    if user.role != UserRole.ADMIN and user.is_logged_in:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Already logged in on another device. Please logout from that device or contact admin.",
        )

    _reset_failed_login(
        login_key,
        matched_profile.full_name if matched_profile and matched_profile.full_name else "",
        matched_profile.unique_id if matched_profile and matched_profile.unique_id else "",
    )

    requires_consent = user.role != UserRole.ADMIN and user.terms_accepted_at is None
    if not requires_consent:
        user.is_logged_in = True
        user.last_login_at = datetime.now(timezone.utc)
        db.commit()

    access_token = create_access_token(str(user.id), user.role.value)
    refresh_token = create_refresh_token(str(user.id), user.role.value)

    return TokenResponse(
        access_token=access_token,
        refresh_token=refresh_token,
        role=user.role,
        must_change_password=user.must_change_password if user.role == UserRole.ADMIN else False,
        requires_consent=requires_consent,
        user_id=user.id,
        profile_id=user.profile.id if user.profile else None,
    )


@router.post("/api/auth/refresh", response_model=TokenResponse)
@limiter.limit("120/minute")
def refresh_token(request: Request, payload: RefreshRequest, db: Session = Depends(get_db)):
    """Exchange a valid refresh token for a new access & refresh token pair."""
    try:
        decoded = decode_refresh_token(payload.refresh_token)
        user_id = int(decoded["sub"])
    except (ValueError, KeyError, TypeError):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or expired refresh token")

    user = db.get(User, user_id)
    if not user or not user.is_active:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Account is inactive")
    if user.role != UserRole.ADMIN and not user.is_logged_in:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Session has been logged out. Please login again.")

    return TokenResponse(
        access_token=create_access_token(str(user.id), user.role.value),
        refresh_token=create_refresh_token(str(user.id), user.role.value),
        role=user.role,
        must_change_password=user.must_change_password if user.role == UserRole.ADMIN else False,
        requires_consent=(user.role != UserRole.ADMIN and user.terms_accepted_at is None),
        user_id=user.id,
        profile_id=user.profile.id if user.profile else None,
    )


@router.post("/api/auth/change-password")
@limiter.limit("10/minute")
def change_password(
    request: Request,
    payload: ChangePasswordRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Change current or temporary password (Admin only)."""
    if current_user.role != UserRole.ADMIN:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Password change is disabled for Bride and Groom accounts.",
        )
    if not current_user.must_change_password:
        if not payload.current_password or not verify_password(
            payload.current_password, current_user.password_hash
        ):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Current password is incorrect",
            )

    current_user.password_hash = hash_password(payload.new_password)
    current_user.admin_encrypted_password = encrypt_admin_password(payload.new_password)
    current_user.must_change_password = False
    db.commit()
    return {"message": "Password updated successfully"}


@router.get("/api/auth/session")
def check_session(current_user: User = Depends(get_current_user)):
    """Verify that the current access token and login session are still active."""
    return {"logged_in": True, "user_id": current_user.id}


@router.post("/api/auth/logout")
def logout(current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Clear active login flag, detach push device tokens, and log out session."""
    current_user.is_logged_in = False
    db.query(UserDevice).filter(UserDevice.user_id == current_user.id).delete(
        synchronize_session=False
    )
    db.commit()
    return {"message": "Logged out successfully"}


@router.post("/api/auth/accept-terms")
def accept_terms(current_user: User = Depends(get_user_for_consent), db: Session = Depends(get_db)):
    """Record first-login Privacy Policy and Terms & Conditions acceptance and mark user logged in."""
    now = datetime.now(timezone.utc)
    if current_user.terms_accepted_at is None:
        current_user.terms_accepted_at = now
    current_user.is_logged_in = True
    current_user.last_login_at = now
    db.commit()
    db.refresh(current_user)
    return {
        "accepted": True,
        "terms_accepted_at": current_user.terms_accepted_at.isoformat(),
    }


@router.get("/api/company-details", response_model=CompanyDetailOut)
def get_company_details(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Return About Us, contact info, terms, and privacy policy."""
    app_settings = db.query(AppSetting).first()
    bitnology_url = (
        app_settings.bitnology_website_url.strip()
        if app_settings and app_settings.bitnology_website_url
        else "https://bitnology.in"
    )
    working_video_url = (
        app_settings.application_working_video_url.strip()
        if app_settings and app_settings.application_working_video_url
        else None
    ) or None
    details = db.query(CompanyDetail).first()
    legal = resolve_legal_texts(details)
    if not details:
        return CompanyDetailOut(
            company_name=legal["company_name"],
            contact_email=legal["contact_email"],
            contact_phone=legal["contact_phone"],
            address=legal["address"],
            terms_and_conditions=legal["terms_and_conditions"],
            privacy_policy=legal["privacy_policy"],
            bitnology_website_url=bitnology_url,
            application_working_video_url=working_video_url,
        )
    return CompanyDetailOut(
        company_name=details.company_name,
        contact_email=details.contact_email,
        contact_phone=details.contact_phone,
        address=details.address,
        about_text=details.about_text,
        terms_and_conditions=legal["terms_and_conditions"],
        privacy_policy=legal["privacy_policy"],
        digital_signature_url=details.digital_signature_url,
        admin_contacts=details.admin_contacts or [],
        bitnology_website_url=bitnology_url,
        application_working_video_url=working_video_url,
    )


@router.get("/api/public/legal")
def get_public_legal(db: Session = Depends(get_db)):
    """Public endpoint returning Privacy Policy and Terms & Conditions without auth."""
    details = db.query(CompanyDetail).first()
    return resolve_legal_texts(details)


@router.get("/privacy-policy", response_class=HTMLResponse)
def public_privacy_policy_page(
    user: str | None = None,
    db: Session = Depends(get_db),
):
    """Public HTML Privacy Policy page for Indus Appstore and web viewing."""
    details = db.query(CompanyDetail).first()
    legal = resolve_legal_texts(details)
    html = render_legal_html(
        title="Privacy Policy",
        company_name=legal["company_name"],
        body_text=legal["privacy_policy"],
        other_link_label="Terms & Conditions",
        other_link_href="/terms",
        user_name=user,
    )
    return HTMLResponse(content=html)


@router.get("/terms", response_class=HTMLResponse)
def public_terms_page(
    user: str | None = None,
    db: Session = Depends(get_db),
):
    """Public HTML Terms & Conditions page for Indus Appstore and web viewing."""
    details = db.query(CompanyDetail).first()
    legal = resolve_legal_texts(details)
    html = render_legal_html(
        title="Terms & Conditions",
        company_name=legal["company_name"],
        body_text=legal["terms_and_conditions"],
        other_link_label="Privacy Policy",
        other_link_href="/privacy-policy",
        user_name=user,
    )
    return HTMLResponse(content=html)
