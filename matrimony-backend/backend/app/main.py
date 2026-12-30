from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from slowapi import _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded
from sqlalchemy import inspect, text

from app.core.config import get_settings
from app.core.database import Base, engine
from app.routers import admin, auth, bride, groom, internal, user_shared, visitor

settings = get_settings()

_PROFILE_EXTRA_COLUMNS = [
    ("weight_kg", "INTEGER", "INTEGER"),
    ("religion", "VARCHAR(80)", "VARCHAR(80)"),
    ("caste", "VARCHAR(80)", "VARCHAR(80)"),
    ("gotra", "VARCHAR(80)", "VARCHAR(80)"),
    ("whatsapp_number", "VARCHAR(20)", "VARCHAR(20)"),
    ("contact_number_2", "VARCHAR(20)", "VARCHAR(20)"),
    ("contact_number_3", "VARCHAR(20)", "VARCHAR(20)"),
    ("email", "VARCHAR(150)", "VARCHAR(150)"),
    ("education_field", "VARCHAR(150)", "VARCHAR(150)"),
    ("horoscope_details", "JSONB", "JSON"),
    ("lifestyle_details", "JSONB", "JSON"),
    ("known_languages", "VARCHAR(255)", "VARCHAR(255)"),
    ("unique_id", "VARCHAR(80)", "VARCHAR(80)"),
]


def _ensure_profile_columns() -> None:
    inspector = inspect(engine)
    is_pg = engine.dialect.name == "postgresql"
    if is_pg:
        with engine.connect().execution_options(isolation_level="AUTOCOMMIT") as ac_conn:
            ac_conn.execute(
                text("ALTER TYPE matchrequeststatus ADD VALUE IF NOT EXISTS 'ADMIN_PENDING'")
            )
            ac_conn.execute(
                text("ALTER TYPE userrole ADD VALUE IF NOT EXISTS 'VISITOR'")
            )
    with engine.begin() as conn:
        if "users" in inspector.get_table_names():
            user_cols = {col["name"] for col in inspector.get_columns("users")}
            if "admin_encrypted_password" not in user_cols:
                conn.execute(text("ALTER TABLE users ADD COLUMN admin_encrypted_password TEXT"))
            if "is_logged_in" not in user_cols:
                conn.execute(text("ALTER TABLE users ADD COLUMN is_logged_in BOOLEAN NOT NULL DEFAULT FALSE"))
            if "terms_accepted_at" not in user_cols:
                ts_type = "TIMESTAMPTZ" if is_pg else "DATETIME"
                conn.execute(text(f"ALTER TABLE users ADD COLUMN terms_accepted_at {ts_type}"))
        if "company_details" in inspector.get_table_names():
            comp_cols = {col["name"] for col in inspector.get_columns("company_details")}
            if "address" not in comp_cols:
                conn.execute(text("ALTER TABLE company_details ADD COLUMN address VARCHAR(255)"))
            if "digital_signature_url" not in comp_cols:
                conn.execute(text("ALTER TABLE company_details ADD COLUMN digital_signature_url TEXT"))
            if "admin_contacts" not in comp_cols:
                col_type = "JSONB" if is_pg else "JSON"
                conn.execute(text(f"ALTER TABLE company_details ADD COLUMN admin_contacts {col_type}"))
        if "app_settings" in inspector.get_table_names():
            setting_cols = {col["name"] for col in inspector.get_columns("app_settings")}
            if "bitnology_website_url" not in setting_cols:
                conn.execute(
                    text(
                        "ALTER TABLE app_settings ADD COLUMN bitnology_website_url VARCHAR(255) NOT NULL DEFAULT 'https://bitnology.in'"
                    )
                )
            if "app_download_link" not in setting_cols:
                conn.execute(
                    text(
                        "ALTER TABLE app_settings ADD COLUMN app_download_link VARCHAR(255) NOT NULL DEFAULT 'https://padmashalimatrimony.in/app'"
                    )
                )
            if "application_working_video_url" not in setting_cols:
                conn.execute(
                    text(
                        "ALTER TABLE app_settings ADD COLUMN application_working_video_url VARCHAR(500)"
                    )
                )
        if "profiles" in inspector.get_table_names():
            profile_cols = inspector.get_columns("profiles")
            existing = {col["name"] for col in profile_cols}
            for col_name, pg_type, sqlite_type in _PROFILE_EXTRA_COLUMNS:
                if col_name not in existing:
                    col_type = pg_type if is_pg else sqlite_type
                    conn.execute(text(f"ALTER TABLE profiles ADD COLUMN {col_name} {col_type}"))
            if is_pg:
                income_col = next((c for c in profile_cols if c["name"] == "income"), None)
                if income_col is not None and "char" not in str(income_col["type"]).lower() and "text" not in str(income_col["type"]).lower():
                    conn.execute(
                        text("ALTER TABLE profiles ALTER COLUMN income TYPE VARCHAR(120) USING income::text")
                    )
        if "shared_profiles" in inspector.get_table_names():
            share_cols = {col["name"] for col in inspector.get_columns("shared_profiles")}
            if "status" not in share_cols:
                conn.execute(
                    text("ALTER TABLE shared_profiles ADD COLUMN status VARCHAR(20) NOT NULL DEFAULT 'PENDING'")
                )
            if "responded_at" not in share_cols:
                ts_type = "TIMESTAMPTZ" if is_pg else "DATETIME"
                conn.execute(text(f"ALTER TABLE shared_profiles ADD COLUMN responded_at {ts_type}"))


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Create tables on startup for dev/initial setup (use Alembic in production)
    Base.metadata.create_all(bind=engine)
    _ensure_profile_columns()
    yield


app = FastAPI(
    title=settings.APP_NAME,
    version="1.0.0",
    lifespan=lifespan,
)

app.state.limiter = auth.limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

origins = [o.strip() for o in settings.ALLOWED_ORIGINS.split(",")] if settings.ALLOWED_ORIGINS else ["*"]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
    expose_headers=["X-Total-Count"],
)


@app.middleware("http")
async def add_security_headers(request, call_next):
    response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    response.headers["Referrer-Policy"] = "strict-origin-when-cross-origin"
    return response

app.include_router(auth.router)
app.include_router(user_shared.router)
app.include_router(bride.router)
app.include_router(groom.router)
app.include_router(admin.router)
app.include_router(visitor.router)
app.include_router(internal.router)


@app.api_route("/health", methods=["GET", "HEAD"], tags=["Health"])
def health_check():
    from app.services.cloudinary_service import _imagekit_client

    return {
        "status": "ok",
        "image_storage": "imagekit" if _imagekit_client is not None else "unconfigured",
    }
