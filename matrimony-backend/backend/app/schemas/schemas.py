from datetime import date, datetime
from decimal import Decimal
from typing import Any, Literal
from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.models import MatchRequestStatus, ProfileStatus, SubscriptionStatus, UserRole


# ---------------------------------------------------------------------------
# Auth
# ---------------------------------------------------------------------------
class LoginRequest(BaseModel):
    username: str
    password: str


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    role: UserRole
    must_change_password: bool
    requires_consent: bool = False
    user_id: int
    profile_id: int | None = None


class RefreshRequest(BaseModel):
    refresh_token: str


class ChangePasswordRequest(BaseModel):
    current_password: str | None = Field(default=None, min_length=4, max_length=128)
    new_password: str = Field(..., min_length=8, max_length=128)


class AdminResetPasswordRequest(BaseModel):
    new_password: str | None = Field(default=None, min_length=8, max_length=128)


# ---------------------------------------------------------------------------
# Profiles & Images
# ---------------------------------------------------------------------------
class ProfileImageOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    cloudinary_public_id: str
    image_url: str
    thumbnail_url: str = ""
    is_primary: bool
    display_order: int


_DISALLOWED_FAMILY_KEYS = {"family_type_and_location", "family_notes"}


def _sanitize_family_details(value: dict[str, Any] | None) -> dict[str, Any] | None:
    if value is None:
        return None
    return {k: v for k, v in value.items() if k not in _DISALLOWED_FAMILY_KEYS}


def _normalize_income(value: str | Decimal | int | float | None) -> str | None:
    if value is None:
        return None
    if isinstance(value, (Decimal, int, float)):
        if isinstance(value, Decimal):
            normalized = format(value.normalize(), "f")
            if "." in normalized:
                normalized = normalized.rstrip("0").rstrip(".")
            return normalized
        if isinstance(value, float) and value.is_integer():
            return str(int(value))
        return str(value)
    cleaned = str(value).strip()
    return cleaned or None


class ProfileBase(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=150)
    unique_id: str | None = Field(default=None, max_length=80)
    date_of_birth: date | None = None
    height_cm: int | None = Field(default=None, ge=100, le=250)
    marital_status: str | None = None
    religion: str | None = None
    caste: str | None = None
    gotra: str | None = None
    mother_tongue: str | None = None
    known_languages: str | None = None
    contact_number: str | None = None
    contact_number_2: str | None = None
    contact_number_3: str | None = None
    education: str | None = None
    occupation: str | None = None
    employer_or_business: str | None = None
    income: str | Decimal | None = None
    address: dict[str, Any] | None = None
    horoscope_details: dict[str, Any] | None = None
    family_details: dict[str, Any] | None = None
    other_details: str | None = None

    @field_validator("income", mode="before")
    @classmethod
    def normalize_income(cls, value: Any) -> str | None:
        return _normalize_income(value)

    @field_validator("family_details")
    @classmethod
    def strip_family_extra_keys(cls, value: dict[str, Any] | None) -> dict[str, Any] | None:
        return _sanitize_family_details(value)


class UserProfileUpdate(BaseModel):
    """Fields that Bride/Groom can edit themselves (excludes full_name, unique_id, date_of_birth)."""
    height_cm: int | None = Field(default=None, ge=100, le=250)
    marital_status: str | None = None
    religion: str | None = None
    caste: str | None = None
    gotra: str | None = None
    mother_tongue: str | None = None
    known_languages: str | None = None
    contact_number: str | None = None
    contact_number_2: str | None = None
    contact_number_3: str | None = None
    education: str | None = None
    occupation: str | None = None
    employer_or_business: str | None = None
    income: str | Decimal | None = None
    address: dict[str, Any] | None = None
    horoscope_details: dict[str, Any] | None = None
    family_details: dict[str, Any] | None = None
    other_details: str | None = None

    @field_validator("income", mode="before")
    @classmethod
    def normalize_income(cls, value: Any) -> str | None:
        return _normalize_income(value)

    @field_validator("family_details")
    @classmethod
    def strip_family_extra_keys(cls, value: dict[str, Any] | None) -> dict[str, Any] | None:
        return _sanitize_family_details(value)


class ProfilePublicOut(ProfileBase):
    """Profile view for Brides/Grooms — excludes admin_remarks."""
    model_config = ConfigDict(from_attributes=True)

    id: int
    profile_code: str
    gender: str
    profile_status: ProfileStatus
    images: list[ProfileImageOut] = []


class AdminProfileOut(ProfilePublicOut):
    user_id: int
    username: str | None = None
    current_password: str | None = None
    is_logged_in: bool = False
    last_login_at: datetime | None = None
    admin_remarks: str | None = None
    created_at: datetime
    updated_at: datetime


class AdminProfileUpdate(ProfileBase):
    admin_remarks: str | None = None


class ProfileStatusUpdate(BaseModel):
    profile_status: ProfileStatus
    is_active: bool | None = None


class AdminCreateAccountRequest(BaseModel):
    gender: str = Field(..., pattern="^(BRIDE|GROOM)$")
    mobile_number: str | None = Field(default=None, max_length=20)
    profile: ProfileBase
    admin_remarks: str | None = None
    subscription_days: int | None = Field(default=None, ge=1, le=3650)
    subscription_start_date: date | None = None
    subscription_expiry_date: date | None = None


class AdminCreateAccountResponse(BaseModel):
    profile_id: int
    profile_code: str
    user_id: int
    username: str
    temporary_password: str  # Shown once at creation
    subscription_expiry: date


# ---------------------------------------------------------------------------
# Matchmaking Requests
# ---------------------------------------------------------------------------
class MatchRequestCreate(BaseModel):
    groom_profile_id: int


class MatchRequestRespond(BaseModel):
    action: str = Field(..., pattern="^(ACCEPT|REJECT)$")


class MatchRequestOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    bride_profile_id: int
    groom_profile_id: int
    request_date: datetime
    status: MatchRequestStatus
    response_date: datetime | None = None
    admin_action: str | None = None
    admin_action_date: datetime | None = None


# ---------------------------------------------------------------------------
# Subscriptions
# ---------------------------------------------------------------------------
class SubscriptionOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    user_id: int
    start_date: date
    expiry_date: date
    subscription_status: SubscriptionStatus


# ---------------------------------------------------------------------------
# Notifications, Settings & Company
# ---------------------------------------------------------------------------
class NotificationOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    message: str
    notification_type: str
    is_read: bool
    created_at: datetime


class DeviceTokenRequest(BaseModel):
    fcm_token: str = Field(..., min_length=10, max_length=512)
    platform: str = Field(default="android", pattern="^(android|ios)$")


class AppSettingsOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    default_subscription_days: int
    expiry_reminder_days: int
    require_groom_subscription: bool
    max_photos_per_profile: int
    bitnology_website_url: str = "https://bitnology.in"
    app_download_link: str = "https://padmashalimatrimony.in/app"
    application_working_video_url: str | None = None


class AppSettingsUpdate(BaseModel):
    default_subscription_days: int | None = Field(default=None, ge=1, le=3650)
    expiry_reminder_days: int | None = Field(default=None, ge=1, le=90)
    require_groom_subscription: bool | None = None
    max_photos_per_profile: int | None = Field(default=None, ge=1, le=10)
    bitnology_website_url: str | None = Field(default=None, max_length=255)
    app_download_link: str | None = Field(default=None, max_length=255)
    application_working_video_url: str | None = Field(default=None, max_length=500)


class AdminContactItem(BaseModel):
    name: str = Field(default="", max_length=120)
    phone: str = Field(default="", max_length=30)


class CompanyDetailOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    company_name: str
    contact_email: str | None = None
    contact_phone: str | None = None
    address: str | None = None
    about_text: str | None = None
    terms_and_conditions: str | None = None
    privacy_policy: str | None = None
    digital_signature_url: str | None = None
    admin_contacts: list[AdminContactItem] = Field(default_factory=list)
    bitnology_website_url: str = "https://bitnology.in"
    application_working_video_url: str | None = None


class SharedProfileCreate(BaseModel):
    shared_profile_id: int
    recipient_profile_id: int


class SharedProfileRespond(BaseModel):
    status: Literal["ACCEPTED", "REJECTED"]


class SharedProfileOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    shared_profile_id: int
    recipient_profile_id: int
    shared_at: datetime
    status: str = "PENDING"
    responded_at: datetime | None = None
    shared_profile: ProfilePublicOut | None = None
    recipient_profile: ProfilePublicOut | None = None


class AdvertisementOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str | None = None
    image_url: str
    thumbnail_url: str | None = None
    display_order: int = 0
    created_at: datetime


class AdminSubscriptionDatesUpdate(BaseModel):
    start_date: date
    expiry_date: date
