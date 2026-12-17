"""Create one Demo Groom and one Demo Bride profile with profile images & active subscriptions.

Usage:
    cd matrimony-backend/backend
    python seed_demo_profiles.py

Demo Credentials created:
    Groom -> Unique ID / Username: DEMO-GR-0001 | Password (DOB): 12-05-1996
    Bride -> Unique ID / Username: DEMO-BR-0001 | Password (DOB): 15-08-1998
"""

from datetime import date, timedelta
from decimal import Decimal
from pathlib import Path

from app.core.database import Base, SessionLocal, engine
from app.core.security import encrypt_admin_password, hash_password
from app.models import (
    Profile,
    ProfileImage,
    ProfileStatus,
    Subscription,
    SubscriptionStatus,
    User,
    UserRole,
)
from app.services.cloudinary_service import upload_profile_image


DEMO_ASSETS_DIR = Path(__file__).resolve().parent / "demo_assets"


def _load_asset_bytes(filename: str) -> bytes:
    """Load an AI-generated demo image from demo_assets/."""
    path = DEMO_ASSETS_DIR / filename
    if not path.exists():
        raise FileNotFoundError(f"Missing demo image asset: {path}")
    return path.read_bytes()


DEMO_SPECS = [
    {
        "username": "DEMO-GR-0001",
        "profile_code": "DEMO-G01",
        "password": "12-05-1996",
        "role": UserRole.GROOM,
        "gender": "GROOM",
        "full_name": "Aarav Kulkarni (Demo)",
        "dob": date(1996, 5, 12),
        "height_cm": 176,
        "weight_kg": 72,
        "marital_status": "Unmarried",
        "religion": "Hindu",
        "caste": "Padmashali",
        "gotra": "Bharadwaj",
        "mother_tongue": "Marathi",
        "known_languages": "Marathi, Hindi, English",
        "native_place": "Pune",
        "current_location": "Pune, Maharashtra",
        "mobile": "9000000001",
        "education": "M.Tech (Computer Science)",
        "occupation": "Senior Software Engineer",
        "income": Decimal("1850000.00"),
        "address": {
            "full_address": "45, Kothrud, Pune",
            "city": "Pune",
            "state": "Maharashtra",
            "country": "India",
        },
        "horoscope_details": {
            "time_of_birth": "09:15 AM",
            "place_of_birth": "Pune",
            "rashi": "Mithuna (Gemini)",
        },
        "family_details": {
            "father": "Suresh Kulkarni",
            "mother": "Anjali Kulkarni",
            "brothers": "1",
            "brother_details": "1 Elder Brother (Married)",
            "sisters": "1",
            "sister_details": "1 Younger Sister (MBA)",
        },
        "photo_file": "demo_groom.jpg",
        "biodata_file": "demo_groom_biodata.jpg",
    },
    {
        "username": "DEMO-BR-0001",
        "profile_code": "DEMO-B01",
        "password": "15-08-1998",
        "role": UserRole.BRIDE,
        "gender": "BRIDE",
        "full_name": "Priya Deshmukh (Demo)",
        "dob": date(1998, 8, 15),
        "height_cm": 163,
        "weight_kg": 56,
        "marital_status": "Unmarried",
        "religion": "Hindu",
        "caste": "Padmashali",
        "gotra": "Kashyap",
        "mother_tongue": "Marathi",
        "known_languages": "Marathi, Hindi, English",
        "native_place": "Solapur",
        "current_location": "Solapur, Maharashtra",
        "mobile": "9000000002",
        "education": "B.E. Computer Engineering",
        "occupation": "Software Engineer",
        "income": Decimal("950000.00"),
        "address": {
            "full_address": "12, Ganesh Nagar, Solapur",
            "city": "Solapur",
            "state": "Maharashtra",
            "country": "India",
        },
        "horoscope_details": {
            "time_of_birth": "07:45 AM",
            "place_of_birth": "Solapur",
            "rashi": "Vrishabha (Taurus)",
        },
        "family_details": {
            "father": "Rajesh Deshmukh",
            "mother": "Sunita Deshmukh",
            "brothers": "1",
            "brother_details": "1 Younger Brother (Studying)",
            "sisters": "0",
            "sister_details": "—",
        },
        "photo_file": "demo_bride.jpg",
        "biodata_file": "demo_bride_biodata.jpg",
    },
]


def main() -> None:
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        today = date.today()
        for spec in DEMO_SPECS:
            existing = db.query(User).filter(User.username == spec["username"]).first()
            if existing:
                print(f"[SKIP] Demo user '{spec['username']}' already exists (id={existing.id}).")
                continue

            user = User(
                username=spec["username"],
                password_hash=hash_password(spec["password"]),
                admin_encrypted_password=encrypt_admin_password(spec["password"]),
                role=spec["role"],
                mobile_number=spec["mobile"],
                is_active=True,
                must_change_password=False,
            )
            db.add(user)
            db.flush()

            profile = Profile(
                user_id=user.id,
                profile_code=spec["profile_code"],
                unique_id=spec["username"],
                full_name=spec["full_name"],
                gender=spec["gender"],
                date_of_birth=spec["dob"],
                height_cm=spec["height_cm"],
                weight_kg=spec["weight_kg"],
                marital_status=spec["marital_status"],
                religion=spec["religion"],
                caste=spec["caste"],
                gotra=spec["gotra"],
                mother_tongue=spec["mother_tongue"],
                known_languages=spec["known_languages"],
                native_place=spec["native_place"],
                current_location=spec["current_location"],
                contact_number=spec["mobile"],
                whatsapp_number=spec["mobile"],
                education=spec["education"],
                occupation=spec["occupation"],
                income=spec["income"],
                address=spec["address"],
                horoscope_details=spec["horoscope_details"],
                family_details=spec["family_details"],
                about_me="Demo profile for walkthrough & testing.",
                profile_status=ProfileStatus.ACTIVE,
            )
            db.add(profile)
            db.flush()

            sub = Subscription(
                user_id=user.id,
                start_date=today,
                expiry_date=today + timedelta(days=180),
                subscription_status=SubscriptionStatus.ACTIVE,
            )
            db.add(sub)

            folder = f"profiles/{spec['profile_code']}"
            images_to_upload = [
                (_load_asset_bytes(spec["biodata_file"]), False, 1),
                (_load_asset_bytes(spec["photo_file"]), True, 2),
                (_load_asset_bytes("demo_kundli.jpg"), False, 99),
            ]

            for img_bytes, is_primary, display_order in images_to_upload:
                public_id, url = upload_profile_image(img_bytes, folder=folder)
                db.add(
                    ProfileImage(
                        profile_id=profile.id,
                        cloudinary_public_id=public_id,
                        image_url=url,
                        is_primary=is_primary,
                        display_order=display_order,
                        uploaded_by=user.id,
                    )
                )

            db.commit()
            print(
                f"[CREATED] {spec['gender']} -> Unique ID: {spec['username']} | "
                f"Password: {spec['password']} | Profile ID: {profile.id}"
            )
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


if __name__ == "__main__":
    main()
