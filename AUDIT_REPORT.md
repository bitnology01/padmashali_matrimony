# Padmashali Matrimony — Full-Stack Audit Report

> **Audit Mode:** Read-only analysis (no code was modified during this audit).  
> **Scope:** `matrimony-backend` (FastAPI + PostgreSQL + ImageKit + FCM + Gemini OCR), `matrimony-admin` (Flutter), and `matrimony-client` (Flutter).

---

## 1. Project Summary (Stack & Structure)

### Tech Stack
| Part | Directory | Stack | Key Dependencies |
|---|---|---|---|
| **Backend** | `matrimony-backend/backend` | Python 3.12, FastAPI, SQLAlchemy ORM, PostgreSQL (`psycopg2`), JWT (`python-jose`), Argon2 (`passlib`), ReportLab (PDF), ImageKit (`imagekitio`), Firebase Admin (FCM), `slowapi` | `fastapi`, `sqlalchemy`, `pydantic`, `imagekitio`, `firebase-admin`, `reportlab`, `slowapi` |
| **Admin App** | `matrimony-admin` | Flutter (Dart / Material 3) | `http`, `shared_preferences`, `file_picker`, `excel`, `url_launcher`, `http_parser` (implicit) |
| **User App** | `matrimony-client` | Flutter (Dart / Material 3) | `http`, `shared_preferences`, `file_picker`, `url_launcher`, `firebase_core`, `firebase_messaging`, `flutter_local_notifications`, `qr_flutter` |

### How the Three Parts Connect
- **Authentication & Legal:** Both Flutter apps authenticate via `POST /api/auth/login` (returning JWT `access_token` + `refresh_token`), refresh via `POST /api/auth/refresh`, check single-session validity via `GET /api/auth/session`, and fetch company/legal info via `GET /api/company-details`.
- **Admin App (`matrimony-admin`):** Connects to `/api/admin/*` endpoints for dashboard KPIs, creating/updating/deleting Bride & Groom profiles, OCR biodata scanning (`/api/admin/ocr-biodata`), mediating match requests (`/api/admin/requests/{id}/process` & `/reject`), recording payments & generating PDF bills, managing subscriptions, viewing activity logs, force-logging out users, and updating app/company settings.
- **User App (`matrimony-client`):**
  - **Brides** browse Grooms (`GET /api/bride/grooms`), send match requests (`POST /api/requests`), and view request status (`GET /api/requests/my-requests`).
  - **Grooms** view admin-forwarded Bride requests (`GET /api/groom/assigned-brides`) and accept/reject them (`PATCH /api/requests/{id}/respond`).
  - **Both** manage their own profile & 4-slot photo gallery + Kundli (`/api/profiles/me`, `/api/profiles/{id}/images`, `/api/profiles/{id}/kundli`), view subscriptions/payments & download PDF receipts, manage notifications, and register FCM tokens.

### Observed Test & Static Analysis Results
- **Backend (`python -m pytest matrimony-backend/backend`):** `collected 0 items / no tests ran in 1.11s` — **0 automated tests exist.**
- **Admin App (`flutter analyze` & `flutter test`):**
  - `flutter analyze matrimony-admin`: **41 info/warning issues** (deprecated `material.dart` / `DropdownButtonFormField.value`, unused import in `general_screens.dart:11`, `use_build_context_synchronously` in `create_profile_flow.dart:3351,3405` and `profile_detail_screen.dart:675`).
  - `flutter test` (`matrimony-admin/test/widget_test.dart:13`): **FAILED** (`Found 0 widgets with text "Admin Portal Login"`).
- **User App (`flutter analyze` & `flutter test`):**
  - `flutter analyze matrimony-client`: **28 issues**, including **1 compile error**: `The method 'changePassword' isn't defined for the type 'ClientApiClient'` at `matrimony-client/lib/screens/change_password_screen.dart:58:38`.
  - `flutter test` (`matrimony-client/test/widget_test.dart:13`): **FAILED** (`Found 0 widgets with text "Made with Bitnology Solutions"`).

---

## 2. Overall Health Score

| Part | Score | Summary |
|---|---|---|
| **Backend (`matrimony-backend`)** | **5.5 / 10** | Clean FastAPI/SQLAlchemy structure, Argon2id hashing, and signed ImageKit URLs, but undermined by a runtime `NameError` crash on request rejection, invalid Gemini OCR model name, reversible/exposed user passwords, `current_password` bypass on Admin password change, PII leakage in Bride/Groom browse endpoints, CORS `*` with credentials, N+1 queries, no Alembic migrations, and 0 tests. |
| **Admin App (`matrimony-admin`)** | **5.5 / 10** | Rich feature set and clean Material 3 UI, but impacted by `EditBillDialog` not persisting to backend, `PaymentDetailScreen` `StateError` crash risk, plaintext `currentPassword` display, 401 refresh race condition, `dart:io` `File` Web crash in OCR, controller memory leaks in dialogs, unvalidated edit forms, and failing `widget_test.dart`. |
| **User App (`matrimony-client`)** | **6.2 / 10** | Good visual polish, consent gate, and privacy separation in `ProfileDetailScreen`, but has a broken/uncompilable `ChangePasswordScreen`, double-PATCH profile overwrite bug, optimistic request status without error rollback, plaintext token storage, N+1 API calls on load, 10s polling, and incomplete Marathi translations. |

---

## 3. Detailed Issues by Part

### 3A. Backend (`matrimony-backend`)

| # | Part | Category | Severity | File & Line | Problem | Suggested Fix |
|---|---|---|---|---|---|---|
| B1 | Backend | Working | **Critical** | `backend/app/routers/admin.py:1-3, 541` | `reject_match_request_by_admin` calls `datetime.now(timezone.utc)`, but `datetime` and `timezone` are not imported in `admin.py` (only `timedelta` is imported). Every call crashes with HTTP 500 `NameError`. | Import `datetime, timezone` from `datetime`. |
| B2 | Backend | Security | **Critical** | `backend/app/schemas/schemas.py:33`, `backend/app/routers/auth.py:107-113` | `ChangePasswordRequest.current_password` defaults to `None`, and verification only runs `if payload.current_password is not None`. Any authenticated Admin can change the Admin password without verifying the current password. | Require `current_password` unless `current_user.must_change_password` is `True`. |
| B3 | Backend | Security | **Critical** | `backend/app/core/security.py:16-34`, `backend/app/routers/admin.py:67-69, 149-163`, `backend/app/schemas/schemas.py:131`, `backend/app/routers/auth.py:102-106` | Brides/Grooms get predictable DOB passwords (`DD-MM-YYYY`), cannot change passwords, and passwords are stored reversibly with Fernet (key derived from `SHA256(JWT_SECRET_KEY)`) and returned in `AdminProfileOut.current_password`. | Generate random temp passwords, allow users to change passwords, remove `admin_encrypted_password` / `current_password` from API responses, and never derive encryption keys from `JWT_SECRET_KEY`. |
| B4 | Backend | Security | **High** | `backend/app/main.py:91-98`, `backend/app/core/config.py:29`, `render.yaml:12-13` | `ALLOWED_ORIGINS` is `"*"` in production (`render.yaml`) while `allow_credentials=True` is set in `main.py`. | Restrict `ALLOWED_ORIGINS` to explicit trusted origins in production. |
| B5 | Backend | Security | **High** | `backend/app/core/deps.py:42-46`, `backend/app/routers/auth.py:81-82, 115-136`, `backend/app/core/config.py:18` | `is_logged_in` is bypassed for `ADMIN`, so `/api/auth/logout` does not invalidate Admin JWTs. Password changes/resets do not revoke existing tokens, refresh tokens are not rotated, and `REFRESH_TOKEN_EXPIRE_DAYS` is 365 days. | Add a `token_version` column on `User` (checked in `get_current_user` and incremented on logout/password change/reset) and rotate refresh tokens. |
| B6 | Backend | Security / Output | **High** | `backend/app/routers/bride.py:26-87`, `backend/app/routers/groom.py:49-81`, `backend/app/schemas/schemas.py:54-86, 117-125` | `ProfilePublicOut` exposes `contact_number`, `whatsapp_number`, `email`, and `address` to all subscribed Brides in `GET /api/bride/grooms` and to Grooms even when a request is `PENDING` or `REJECTED`. | Redact contact/address fields in list and non-`ACCEPTED` views; only expose them when `MatchRequest.status == ACCEPTED`. |
| B7 | Backend | Working | **High** | `backend/app/routers/admin.py:958` | `ocr_biodata` calls `models/gemini-3.5-flash-lite:generateContent`, which is an invalid Gemini model identifier and fails with 404/503. | Use a valid Gemini model (e.g., `gemini-2.5-flash`) and make it configurable in `Settings`. |
| B8 | Backend | Input / Security | **High** | `backend/app/routers/admin.py:836-841, 892-901`, `backend/app/routers/user_shared.py:47-53` | `ocr_biodata` reads uploads with no size limit (DoS risk); `upload_company_signature` does not validate MIME type; `_validate_and_read_image` trusts client `Content-Type` without checking image magic bytes. | Enforce `MAX_IMAGE_BYTES` on OCR, validate MIME types on signature upload, and verify actual image bytes (e.g., Pillow `Image.open(...).verify()`). |
| B9 | Backend | Security | **High** | `backend/create_three_admins.py:10-14` | Hardcoded weak default passwords (`admin123`, `admin456`, `admin789`) in admin seed script. | Read passwords from env vars or interactive `getpass` prompt and set `must_change_password=True`. |
| B10 | Backend | Working / Data | **Medium** | `backend/app/routers/admin.py:521, 558`, `backend/app/services/audit_service.py:12` | `process_match_request` and `reject_match_request_by_admin` pass `req.id` (`int`) as `details` to `log_admin_action`, which expects `dict[str, Any] | None`. | Pass `{"request_id": req.id}`. |
| B11 | Backend | Working | **Medium** | `backend/app/routers/user_shared.py:142`, `backend/app/routers/internal.py:17`, `backend/app/models/models.py:261, 263` | `user_shared.py` hardcodes `max_photos = 4` instead of `AppSetting.max_photos_per_profile`, and `internal.py` hardcodes `reminder_days = 7` instead of `AppSetting.expiry_reminder_days`. | Query `AppSetting` in both endpoints with fallback defaults. |
| B12 | Backend | Working / Security | **Medium** | `backend/app/routers/user_shared.py:386-403` | `GET /api/payments/{payment_id}/receipt` inserts and commits a `Receipt` row *before* `_build_receipt_pdf_response` checks `payment.user_id != current_user.id`. | Verify payment ownership/role before creating a `Receipt` row. |
| B13 | Backend | Input | **Medium** | `backend/app/schemas/schemas.py:54-115`, `backend/app/routers/bride.py:32-35`, `backend/app/routers/admin.py:252-253` | Missing format/bounds validation: no phone/email regex, no 18+ age check on `date_of_birth`, negative `income` allowed, string fields lack `max_length` matching DB columns (causing 500 `DataError`), and `skip` lacks `ge=0` (negative `skip` causes PostgreSQL 500). | Add Pydantic `Field(ge=..., max_length=...)`, `EmailStr`, phone/DOB validators, and `Query(default=0, ge=0)`. |
| B14 | Backend | Output | **Medium** | `backend/app/routers/admin.py:241-244`, `backend/app/schemas/schemas.py:134` | `create_account_and_profile` leaks raw exception class/message in HTTP 500 (`Create account error (...)`). `AdminProfileOut.bill_generated` is never populated and always returns `False`. | Return a generic 500 message (log details server-side) and compute or remove `bill_generated`. |
| B15 | Backend | Security | **Medium** | `backend/app/routers/auth.py:34, 69, 95`, `backend/app/routers/admin.py:872` | Only `/api/auth/login` is rate-limited (`10/minute`). `/api/auth/refresh`, `/api/auth/change-password`, and `/api/admin/ocr-biodata` have no rate limits. | Add `slowapi` rate limits to auth and OCR endpoints. |
| B16 | Backend | Data | **Medium** | `backend/app/main.py:28-78`, `backend/requirements.txt:6` | `alembic` is in `requirements.txt` but no migrations exist; schema changes rely on `create_all` and manual `ALTER TABLE` SQL in `lifespan`. | Initialize Alembic and manage schema changes via versioned migrations. |
| B17 | Backend | Data | **Medium** | `backend/app/models/models.py:74, 169-180, 218-243`, `backend/app/routers/admin.py:138-145` | `User.mobile_number` lacks a DB unique constraint (checked via O(N) Python loop); `MatchRequest` unique constraint `(bride_profile_id, groom_profile_id)` blocks re-requesting after rejection; missing composite indexes on `subscriptions` and `match_requests`. | Add DB unique constraint on normalized phone, composite indexes, and scope `MatchRequest` uniqueness to active statuses. |
| B18 | Backend | Performance | **Medium** | `backend/app/routers/user_shared.py:115, 177, 281`, `backend/app/routers/admin.py:830, 873` | `async def` routes run synchronous ImageKit HTTP calls, sync SQLAlchemy queries, and blocking `urllib.request.urlopen(..., timeout=30)`, blocking the asyncio event loop. | Convert to `def` routes or use `httpx.AsyncClient` + `run_in_threadpool`. |
| B19 | Backend | Performance | **Medium** | `backend/app/routers/bride.py:63-64`, `backend/app/routers/admin.py:76-82, 138-140, 270-272` | N+1 lazy-loading of `profile.images` and `profile.user` in list endpoints; `_next_profile_code` loads all `profile_code` rows into memory on every creation. | Use `joinedload(Profile.images)` / `joinedload(Profile.user)` and DB `MAX`/sequence for profile codes. |
| B20 | Backend | Working | **Low** | `backend/app/models/models.py:63`, `backend/app/routers/admin.py:111` | `MatchRequestStatus.CANCELLED` has no endpoint; `get_dashboard` counts `PENDING` requests but omits `ADMIN_PENDING`. | Add cancel endpoint or remove enum value; add `admin_pending_requests` to dashboard stats. |
| B21 | Backend | Quality | **Low** | `backend/app/services/pdf_service.py:170, 298`, `backend/app/routers/user_shared.py:356`, `backend/app/routers/bride.py:21`, `backend/app/routers/groom.py:15` | Hardcoded personal fallback `"Venkatesh Narayan Donta"` / `"Solapur"` in PDF receipts; duplicate `_sign_images` wrappers; `cloudinary_service.py` wraps ImageKit. | Remove personal fallbacks, call `attach_signed_urls_to_profile` directly, and rename storage module. |
| B22 | Backend | Working | **Low** | `backend/app/routers/admin.py:811-826`, `backend/app/schemas/schemas.py:277-288` | `PUT /api/admin/company-details` reuses `CompanyDetailOut` (requiring `company_name` and carrying unrelated `bitnology_website_url`). | Use a dedicated `CompanyDetailUpdate` schema with optional fields. |
| B23 | Backend | Quality | **Low** | `matrimony-backend/backend` | Zero automated tests (`pytest` collected 0 items). | Add `pytest` + `TestClient` suite for auth, RBAC, requests, and payments. |

---

### 3B. Admin App (`matrimony-admin`)

| # | Part | Category | Severity | File & Line | Problem | Suggested Fix |
|---|---|---|---|---|---|---|
| A1 | Admin | Security | **Critical** | `lib/models/admin_models.dart:70,161`, `lib/services/backend_mapper.dart:225`, `lib/screens/profile_detail_screen.dart:320-325, 2240-2362` | Stores and displays plaintext `currentPassword` in `_CredentialsCard` with Show/Copy buttons. | Remove `currentPassword` from `Profile` and UI; only display temporary passwords once upon creation/reset. |
| A2 | Admin | Working | **Critical** | `lib/screens/payments_screen.dart:812-828`, `lib/data/demo_data.dart:680-694` | `EditBillDialog` calls legacy `DemoStore.updatePayment(...)`, which only mutates local memory and never calls the backend—edits vanish on next refresh. | Implement a backend payment-update API call or restrict editing to `updatePaymentStatusRemote`. |
| A3 | Admin | Working | **Critical** | `lib/screens/payments_screen.dart:536-539` | `PaymentDetailScreen` uses `orElse: () => store.payments.first`, throwing `StateError: No element` when `payments` is empty and showing a wrong payment if the ID is missing. | Use a nullable lookup and show a "Payment Not Found" view if `null`. |
| A4 | Admin | Security | **High** | `lib/services/api_client.dart:66-69, 106-110` | JWT access & refresh tokens are stored in plaintext `SharedPreferences`. | Migrate tokens to `flutter_secure_storage`. |
| A5 | Admin | Security | **High** | `lib/services/api_client.dart:73-87`, `lib/screens/login_screen.dart:46-79` | `_normalizeUrl` defaults to `http://` for non-`onrender.com` hosts, allowing unencrypted transmission of admin credentials/JWTs. | Enforce `https://` for non-localhost URLs. |
| A6 | Admin | Working | **High** | `lib/services/api_client.dart:180-211, 273-278`, `lib/data/demo_data.dart:114-124` | `loadAllFromBackend()` fires 9 concurrent requests; if the access token is expired, all 9 concurrently call `tryRefreshSession()`, risking a race condition that clears the session. | Deduplicate concurrent refresh calls with a single shared `Future<bool>?`. |
| A7 | Admin | Working | **High** | `lib/screens/payments_screen.dart:860-863, 1604-1645, 1693` | `DigitalBillScreen` takes `PaymentRecord` by value and doesn't listen to `DemoStore`, so `Mark Paid`/`Mark Unpaid` leaves stale UI on screen. | Wrap in `AnimatedBuilder(animation: DemoStore.instance, ...)` and look up by ID. |
| A8 | Admin | Working | **High** | `lib/services/api_client.dart:427-447`, `lib/screens/create_profile_flow.dart:1, 375-383` | `ocrBiodata` skips `await init()` and 401 token refresh; `_scanBiodataWithOcr` uses `dart:io` `File(path).readAsBytes()`, which crashes on Web or null paths. | Route `ocrBiodata` through `_uploadImage` and use `file.xFile.readAsBytes()`. |
| A9 | Admin | Working | **High** | `lib/data/demo_data.dart:382-403` | Photo and Kundli upload failures inside `createAccountRemote` are silently caught (`debugPrint` only), while the wizard shows "Account Created Successfully!". | Surface upload errors/warnings to the admin so they can retry. |
| A10 | Admin | Input | **High** | `lib/screens/payments_screen.dart:1947-1949, 1837-1865`, `lib/screens/create_profile_flow.dart:689-691, 715` | Payment forms fall back to `2500`/`0` on invalid input, allow zero/negative amounts and `_startDate > _endDate`, and `RecordPaymentDialog` omits `start_date`. | Validate `amount > 0`, enforce `_endDate.isAfter(_startDate)`, and send `start_date`. |
| A11 | Admin | Input | **High** | `lib/screens/profile_detail_screen.dart:1764-1831` | `EditProfileScreen` has no validation for required name, phone, email, weight, or income, and omits inputs for `institution`, `educationField`, `workLocation`, `nativePlace`, `familyNotes`, `aboutMe`, and `partnerPreferences`. | Add form validators and expose the missing editable fields. |
| A12 | Admin | Data | **High** | `lib/screens/payments_screen.dart:999, 1097-1126` | `DigitalBillScreen` and Share Receipt text print `company.companyName` & `company.address` under the `"MEMBER PROFILE"` section instead of the paying member's details. | Look up `DemoStore.instance.getProfileById(payment.profileId)` and render member info. |
| A13 | Admin | Data | **High** | `lib/screens/create_profile_flow.dart:2395, 2468, 2692, 2709` | Photo upload step defines `maxPhotos = 4` and 4 slots, but displays `'${3 - _photos.length} slot(s) remaining'` (shows `-1`) and disables Pick Photo at `_photos.length >= 3`. | Use `maxPhotos` (4) consistently. |
| A14 | Admin | UI | **High** | `lib/screens/payments_screen.dart:1764-1766, 1790-1799` | `RecordPaymentDialog` crashes with a `DropdownButtonFormField` assertion if `store.profiles` is empty or `initialProfileId` is missing. | Guard `initialValue` and show an empty-state message when no profiles exist. |
| A15 | Admin | Performance | **High** | `lib/screens/login_screen.dart:47, 82-83`, `lib/screens/general_screens.dart:257-259`, `lib/screens/payments_screen.dart:745`, `lib/screens/profile_detail_screen.dart:1203-1204` | `TextEditingController`s created inside dialog methods are never `.dispose()`d, causing memory leaks. | Dispose controllers after `await showDialog(...)` or use `StatefulWidget` dialogs. |
| A16 | Admin | Quality | **High** | `test/widget_test.dart:7-20` | `widget_test.dart` fails (`Found 0 widgets with text "Admin Portal Login"`); zero unit/widget tests exist for services or forms. | Update `widget_test.dart` and add unit tests for `BackendMapper` and `DemoStore`. |
| A17 | Admin | Input | **Medium** | `lib/screens/create_profile_flow.dart:1328-1374, 1602-1608`, `lib/screens/general_screens.dart:305-321, 964-1011` | Create Profile lacks email/weight/age/income format checks, phone only checks `.length >= 8`, and duplicate phone check only scans cached 100 profiles; Company/App Links editors lack required/URL validation. | Add regex/numeric validators and `Uri.tryParse` URL validation. |
| A18 | Admin | Working | **Medium** | `lib/screens/admin_shell.dart:57-63`, `lib/data/demo_data.dart:114-124` | `loadAllFromBackend()` caps profiles/subscriptions/payments/requests/logs at `limit: 100` with no pagination and fires all 9 requests on every tab switch. | Add pagination/load-more and only refresh the active tab's data when switching. |
| A19 | Admin | Working | **Medium** | `lib/screens/operations_screens.dart:475-486, 544-584`, `lib/screens/general_screens.dart:1132-1144` | Cancelling `FilePicker.saveFile` (`null` path) still shows `'Exported ...'` success SnackBar. | Check for `null` return on desktop/mobile and abort without success SnackBar. |
| A20 | Admin | Working | **Medium** | `lib/data/demo_data.dart:647-658`, `lib/screens/splash_screen.dart:29-31`, `lib/services/api_client.dart:208-210` | `markAllNotificationsReadRemote` swallows all exceptions; `SplashScreen` times out at 4s and `tryRefreshSession` returns `false` on network errors, logging out valid admins on slow cold-starts. | Surface errors in `markAllNotificationsReadRemote`; distinguish 401/403 from transient network timeouts in `tryRefreshSession`. |
| A21 | Admin | Data | **Medium** | `lib/screens/operations_screens.dart:325-727, 1035-1088` | `ReportsScreen` date range filter does not filter `Registrations Summary` or any of the 4 Excel exports, and pending requests count excludes `adminPending`. | Apply `_selectedRange` to profile stats and exports; include `adminPending`. |
| A22 | Admin | Data | **Medium** | `lib/data/demo_data.dart:279, 281, 597` | `DemoStore` hardcodes `reminderLeadDays: 7` and `maxPhotosPerProfile: 4` on load and sends `7` on save instead of reading/saving backend values. | Map and send actual `expiry_reminder_days` and `max_photos_per_profile`. |
| A23 | Admin | Security | **Medium** | `lib/services/api_client.dart:38-39`, `lib/data/demo_data.dart:21-32, 297-302`, `lib/screens/general_screens.dart:169, 173` | Personal details (`'Venkatesh Narayan Donta'`, `'9028724449'`, `'Solapur'`) are hardcoded and override backend `'Padmashali Matrimony'`. | Use backend `company_name` directly without personal overrides. |
| A24 | Admin | UI | **Medium** | `lib/widgets/common_widgets.dart:371-376`, `lib/screens/profile_detail_screen.dart:347-583, 1870-1925`, `lib/screens/create_profile_flow.dart:1993-2067` | `ProfileAvatar` `NetworkImage` lacks `onBackgroundImageError`; 3-column form rows and 4-photo `Row` overflow/cramp on `< 360px` screens; `PaymentsScreen`/`RequestsScreen`/`SubscriptionsScreen`/`ReportsScreen` lack `RefreshIndicator`; many strings lack `tr()`. | Add image error builders, responsive `Wrap`/`LayoutBuilder`, `RefreshIndicator`, and `tr()` wrappers. |
| A25 | Admin | Performance / Quality | **Medium** | `create_profile_flow.dart` (3,572L), `profile_detail_screen.dart` (2,362L), `payments_screen.dart` (2,015L), `profile_list_screen.dart` | Monolithic screen files, unguarded `base64Decode` calls, duplicated formatters, and unused `ProfileListScreen` / `common_widgets.dart:405-406` parameters. | Split into modular widgets, wrap `base64Decode` in `try/catch`, and remove dead code. |
| A26 | Admin | Data / UI | **Low** | `lib/services/backend_mapper.dart:41-62`, `lib/widgets/common_widgets.dart:826`, `lib/screens/login_screen.dart:417` | `parseIncome` misparses `"12.5 L"` as `12.5` (`₹13`); `GestureDetector` toggles lack `Semantics`; password eye icon lacks `tooltip`. | Support `"l"`/`"lac"`/`"cr"` in `parseIncome`; add `Semantics` and `tooltip`. |

---

### 3C. User App (`matrimony-client`)

| # | Part | Category | Severity | File & Line | Problem | Suggested Fix |
|---|---|---|---|---|---|---|
| U1 | User | Working | **Critical** | `lib/screens/change_password_screen.dart:58-60`, `lib/services/api_client.dart` | Calls `ClientApiClient.instance.changePassword(...)`, which does not exist—causes a **compile error** in `flutter analyze`. Screen is also unreachable. | Implement `changePassword` in `ClientApiClient` (if users can change passwords) or remove `change_password_screen.dart`. |
| U2 | User | Working | **Critical** | `lib/screens/my_profile_screen.dart:254-261, 1150-1155`, `lib/screens/main_shell_screen.dart:336-338`, `lib/services/client_store.dart:264-294` | `_EditMyProfilePage` calls `patchMyProfile(payload)`, then `MainShellScreen` fires an unawaited second `PATCH /api/profiles/me` via `updateMyProfile(updated)` that overwrites `partner_preferences`, `about_me`, and `hobbies` and swallows errors. | Remove the redundant `onUpdateProfile` / `updateMyProfile` call after `patchMyProfile`. |
| U3 | User | Working | **Critical** | `lib/screens/profile_detail_screen.dart:63-75, 106-117`, `lib/screens/main_shell_screen.dart:100-132` | `_confirmSendRequest` and `_confirmRespond` optimistically set `_status` and show a success `SnackBar` before the API finishes, with no rollback if the backend rejects the request. | Make callbacks `Future<void>`, `await` them with loading state, and update `_status`/SnackBar only on success. |
| U4 | User | Data | **Critical** | `lib/models/user_role.dart:170-175` | `ProfileModel.initials` crashes with `RangeError` if `fullName` is empty (`''.trim().split(...)` returns `['']`, then `parts[0][0]` throws). | Return `'?'` when `fullName.trim().isEmpty`. |
| U5 | User | Security | **High** | `lib/services/api_client.dart:26-32, 103-121` | JWT access & refresh tokens are stored in plaintext `SharedPreferences`. | Migrate to `flutter_secure_storage`. |
| U6 | User | Working | **High** | `lib/screens/main_shell_screen.dart:329-330` | `onNavigateToBrowseOrAssigned` and `onNavigateToRequests` both set `_selectedIndex = 2` (`PaymentScreen`), which is the wrong tab index (currently unused dead callbacks). | Remove unused callback parameters. |
| U7 | User | Data | **High** | `lib/models/user_role.dart:73, 75`, `lib/services/client_store.dart:505, 507` | `ProfileModel.fatherOccupation` and `motherOccupation` are mapped to `family['father_age']` and `family['mother_age']`. | Rename fields to `fatherAge` and `motherAge`. |
| U8 | User | Performance | **High** | `lib/services/client_store.dart:205-236` | N+1 sequential HTTP calls in `loadAll` for Grooms fetching each Bride's profile and for Brides fetching requested Grooms outside the top 50. | Embed profile summaries in backend list responses or parallelize with `Future.wait`. |
| U9 | User | Performance | **High** | `lib/screens/main_shell_screen.dart:53-56, 268-275`, `lib/services/api_client.dart:269-283` | `verifySession()` polls every 10s (falling back to `GET /api/profiles/me`), and every drawer tap triggers `loadAll()` (6-7 API calls). | Rely on 401 responses + lifecycle resume or increase polling interval to 60s+; avoid full `loadAll()` on every drawer tap. |
| U10 | User | Input / Working | **High** | `lib/screens/my_profile_screen.dart:520, 540, 876-885` | Photo slot 0 (`Biodata`) cannot be replaced or set primary; uploading when 0 photos exist puts the photo in slot 0, locking the user out of replacing/deleting it. | Allow replacing slot 0 or separate Biodata upload from personal photo slots. |
| U11 | User | Input | **High** | `lib/screens/my_profile_screen.dart:38-48, 74-84`, `lib/widgets/image_crop_dialog.dart:54-60` | No client-side file size check before reading photo bytes; `ui.decodeImageFromList` has no error handling, leaving the cropper stuck on an infinite spinner on corrupt images. | Enforce max file size (e.g. 5-10 MB) and handle decode errors in `try/catch`. |
| U12 | User | UI | **High** | `lib/screens/profile_detail_screen.dart:156, 190, 196, 206` | When a profile has no photos, `CircleAvatar` (`Colors.white24`) and white text (`Colors.white`) render on a near-white background (`0xFFF1F5F9`), making initials/`No Photo` invisible. | Use `p.avatarColor` background or dark slate text. |
| U13 | User | Output | **High** | `lib/screens/my_profile_screen.dart:477-482, 817`, `lib/screens/profile_detail_screen.dart:170-174, 943` | `Image.network` calls lack `errorBuilder`, showing broken Flutter error widgets when images fail to load. | Add `errorBuilder` and `loadingBuilder` to all `Image.network` calls. |
| U14 | User | Input | **Medium** | `lib/screens/my_profile_screen.dart:1572-1615` | No email format validator, no URL validator for Instagram/Facebook links, and no numeric/non-negative validation on income, father's/mother's age, brothers, or sisters. | Add `FormFieldValidator` checks and `TextInputType.number` where appropriate. |
| U15 | User | Data | **Medium** | `lib/services/client_store.dart:73, 78` | Hardcodes `limit: 50` on `/api/notifications` and `/api/bride/grooms` with no load-more/pagination UI. | Add offset/cursor pagination and "Load More". |
| U16 | User | Data / UI | **Medium** | `lib/services/client_store.dart:31-37, 172-177` | Overrides backend `company_name == 'Padmashali Matrimony'` with hardcoded `'Venkatesh Narayan Donta'`, `'9028724449'`, and `'Solapur'`. | Use backend `company_name` directly. |
| U17 | User | UI / Working | **Medium** | `lib/screens/payment_screen.dart:42, 73, 356-400, 704-705` | Hardcodes `180.0` days for subscription progress bar; QR payload embeds current clock time (changes every minute); unguarded `base64Decode` can crash; cancelled `FilePicker.saveFile` still shows `'Downloaded'` SnackBar. | Compute progress from start/expiry dates, remove live clock time from QR, wrap `base64Decode` in `try/catch`, and check `savedPath == null`. |
| U18 | User | UI / i18n | **Medium** | `lib/services/app_language.dart` & all screens | Many strings are not wrapped in `tr()` and many `tr()` keys are missing from `_mr` (including `'Waiting for admin approval'`, `'Set Primary'`, `'Refresh'`, login errors). | Wrap all UI strings in `tr()` and complete `_mr` dictionary. |
| U19 | User | Working | **Medium** | `lib/screens/login_screen.dart:106-146`, `lib/services/api_client.dart:80-94` | `_showServerSettingsDialog` is dead/unreachable code; `_normalizeUrl` prepends `http://` for non-`onrender.com` URLs. | Remove or gate behind `kDebugMode`, and enforce `https://` in release builds. |
| U20 | User | Working | **Medium** | `lib/screens/main_shell_screen.dart:307-310` | Tapping `Back to Login` on the load-error screen triggers the `"Confirm Logout"` dialog. | Clear session and navigate to `LoginScreen` directly. |
| U21 | User | Quality | **Medium** | `pubspec.yaml:34`, `lib/services/api_client.dart:6` | `http_parser` is imported without being declared in `pubspec.yaml`; `material_ui` is declared but unused. | Add `http_parser` to `pubspec.yaml` and remove `material_ui`. |
| U22 | User | Quality | **Low** | `test/widget_test.dart:1-44` | `widget_test.dart` tests an obsolete demo login screen and fails (`Found 0 widgets with text "Made with Bitnology Solutions"`). | Rewrite `widget_test.dart` and add unit tests for `ClientStore` and `AppLanguage`. |
| U23 | User | Quality | **Low** | `lib/data/demo_data.dart`, `my_profile_screen.dart`, `profile_detail_screen.dart`, `payment_screen.dart` | Unused `demo_data.dart`; duplicated URL launcher, full-screen photo viewer, and date formatting helpers. | Remove `demo_data.dart` and extract shared helpers/widgets. |
| U24 | User | Performance | **Low** | `lib/services/client_store.dart:369-377` | `markAllNotificationsRead` fires N sequential `PATCH` requests. | Use `Future.wait` or a bulk backend endpoint. |
| U25 | User | UI | **Low** | `lib/screens/dashboard_screen.dart:276-294` | `_PaginatedProfileGridState` does not reset `_currentPage = 0` when `widget.profiles` updates. | Reset `_currentPage` in `didUpdateWidget`. |

---

## 4. Quick Wins (Under 10 Minutes Each)

1. **Fix backend `NameError` crash (`B1`):** Add `datetime, timezone` to `from datetime import ...` in `matrimony-backend/backend/app/routers/admin.py:1-3`.
2. **Fix `log_admin_action` `details` type (`B10`):** Change `req.id` to `{"request_id": req.id}` in `admin.py:521, 558`.
3. **Fix `ProfileModel.initials` crash (`U4`):** Add `if (fullName.trim().isEmpty) return '?';` in `matrimony-client/lib/models/user_role.dart:170`.
4. **Fix invisible "No Photo" text (`U12`):** Change `Colors.white` / `Colors.white24` on the `0xFFF1F5F9` background in `matrimony-client/lib/screens/profile_detail_screen.dart:156-206`.
5. **Fix 3-vs-4 photo slot counter (`A13`):** Replace `3` with `maxPhotos` (4) in `matrimony-admin/lib/screens/create_profile_flow.dart:2692, 2709`.
6. **Fix `PaymentDetailScreen` crash (`A3`):** Replace `orElse: () => store.payments.first` with a nullable lookup in `matrimony-admin/lib/screens/payments_screen.dart:536-539`.
7. **Fix `DigitalBillScreen` stale UI (`A7`):** Wrap `DigitalBillScreen` body in `AnimatedBuilder(animation: DemoStore.instance, ...)` in `matrimony-admin/lib/screens/payments_screen.dart:860`.
8. **Fix `FilePicker.saveFile` false success (`A19`, `U17`):** Check `savedPath == null` before showing the exported/downloaded SnackBar.
9. **Remove redundant double `PATCH /api/profiles/me` (`U2`):** Stop calling `updateMyProfile` after `patchMyProfile` in `matrimony-client/lib/screens/main_shell_screen.dart:336-338`.
10. **Fix broken `change_password_screen.dart` compile error (`U1`):** Either implement `ClientApiClient.changePassword` or remove the dead screen.

---

## 5. Top 10 Critical Issues to Fix First

1. **`B1` — Backend `NameError` crash on Admin Request Rejection** (`admin.py:541`) — every admin rejection returns HTTP 500.
2. **`B2` — Optional `current_password` bypasses verification on Admin password change** (`schemas.py:33`, `auth.py:107-113`).
3. **`B3` & `A1` — Predictable DOB passwords + reversible storage + plaintext `currentPassword` in Admin UI** (`security.py:16-34`, `profile_detail_screen.dart:2240-2362`).
4. **`B6` — Excess PII (`contact_number`, `whatsapp_number`, `email`, `address`) leaked in Bride browse & unaccepted Groom views** (`bride.py:26-87`, `groom.py:49-81`).
5. **`B5` — Admin logout & password reset do not invalidate JWTs / refresh tokens** (`deps.py:42-46`, `auth.py:81-82`).
6. **`B7` — Invalid Gemini model `gemini-3.5-flash-lite` breaks OCR biodata scanning** (`admin.py:958`).
7. **`A2` — `EditBillDialog` only updates local memory and loses edits on refresh** (`payments_screen.dart:812-828`).
8. **`U2` — Double `PATCH /api/profiles/me` overwrites `partner_preferences`, `about_me`, and `hobbies`** (`my_profile_screen.dart:1150-1155`, `main_shell_screen.dart:336-338`).
9. **`U3` — Optimistic request status & success SnackBar with no error rollback** (`profile_detail_screen.dart:63-75, 106-117`).
10. **`A6` — Concurrent `401` token refresh race condition in `DemoStore.loadAllFromBackend()`** (`api_client.dart:180-211`).

---

## 6. Enhancement Ideas (Grouped by Priority)

### High Priority
- **Automated Test Suite & CI:** Add `pytest` integration tests for backend auth/RBAC/matching/payments, fix `widget_test.dart` in both Flutter apps, and add unit tests for mappers/stores.
- **Database Migrations (Alembic):** Replace `Base.metadata.create_all` + startup `ALTER TABLE` blocks with proper Alembic migrations.
- **Secure Token Storage:** Migrate JWT storage from `SharedPreferences` to `flutter_secure_storage` in both apps.
- **Contact Privacy & Mutual Consent:** Only reveal phone/WhatsApp/email/address after a match request is `ACCEPTED` (or via a dedicated contact-unlock action).

### Medium Priority
- **Server-Side Search, Filtering & Pagination:** Replace `limit: 50` / `limit: 100` full-list fetches with paginated endpoints + search/filter parameters (age, height, education, income, city, manglik, marital status) in the User app.
- **Shortlist / Favorites & Block / Report:** Allow Brides/Grooms to shortlist profiles and report/block inappropriate profiles (with Admin moderation queue).
- **Complete Marathi Localization:** Audit and translate all remaining strings in both apps so Marathi mode is 100% consistent.
- **Bulk Notification Read & Push Deep-Linking:** Add a backend `PATCH /api/notifications/read-all` endpoint and navigate directly to the relevant match/payment screen when tapping a push notification.

### Low Priority
- **Modularize Large Flutter Files:** Split `create_profile_flow.dart` (3,572 lines), `profile_detail_screen.dart` (2,362 lines), and `payments_screen.dart` (2,015 lines) into focused feature widgets.
- **In-App Chat / Admin-Mediated Messaging:** Optional moderated chat or structured call-request scheduling after mutual acceptance.
- **Image Compression Before Upload:** Resize/compress images client-side before uploading to reduce mobile data usage and ImageKit storage.

---

## 7. Cross-Part Mismatches (Backend vs. Admin App vs. User App)

| # | Area | Mismatch Description | Files Involved |
|---|---|---|---|
| M1 | **Password Change** | Backend exposes `POST /api/auth/change-password` (for Admins / `must_change_password`), Admin app implements it, but User app's `ChangePasswordScreen` calls `ClientApiClient.instance.changePassword(...)` which **does not exist**, causing a compile error. | `backend/app/routers/auth.py:95`, `matrimony-client/lib/screens/change_password_screen.dart:58`, `matrimony-client/lib/services/api_client.dart` |
| M2 | **Payment Editing** | Admin app has `EditBillDialog` allowing edits to payment amount/date/status, but Backend has **no** endpoint to update payment amount or date (only `PATCH /api/admin/payments/{id}/status`). Edits are silently discarded on reload. | `matrimony-admin/lib/screens/payments_screen.dart:812-828`, `backend/app/routers/admin.py:678` |
| M3 | **`AppSetting` Fields** | Backend stores and exposes `expiry_reminder_days` and `max_photos_per_profile`, but Backend's `user_shared.py` and `internal.py` hardcode `4` and `7`, and Admin's `DemoStore` ignores them on load and hardcodes `7` on save. | `backend/app/models/models.py:261-263`, `backend/app/routers/user_shared.py:142`, `backend/app/routers/internal.py:17`, `matrimony-admin/lib/data/demo_data.dart:279, 281, 597` |
| M4 | **`fatherOccupation` / `motherOccupation` vs Age** | Backend returns `father_age` and `mother_age` in `family_details`, Admin app maps them to `fatherAge`/`motherAge`, while User app maps them into `fatherOccupation` and `motherOccupation` fields. | `matrimony-client/lib/models/user_role.dart:73, 75`, `matrimony-client/lib/services/client_store.dart:505, 507`, `matrimony-admin/lib/services/backend_mapper.dart:262, 265` |
| M5 | **Company Name Override** | Backend `CompanyDetail` defaults `company_name` to `'Padmashali Matrimony'`, but both Admin and User apps explicitly override `'Padmashali Matrimony'` with hardcoded `'Venkatesh Narayan Donta'`. | `matrimony-admin/lib/data/demo_data.dart:297-302`, `matrimony-client/lib/services/client_store.dart:172-177`, `backend/app/services/legal_service.py:103` |
| M6 | **`bill_generated` Field** | Backend `AdminProfileOut` defines `bill_generated: bool = False` (never populated), while Admin `BackendMapper` reads `json['bill_generated']`. | `backend/app/schemas/schemas.py:134`, `matrimony-admin/lib/services/backend_mapper.dart:227` |
| M7 | **Pagination Limits** | Backend defaults/allows paginated queries, Admin fetches `limit: 100`, and User app fetches `limit: 50` with no load-more UI—records beyond 50/100 silently disappear. | `matrimony-admin/lib/data/demo_data.dart:114-124`, `matrimony-client/lib/services/client_store.dart:73, 78` |
| M8 | **Match Request `CANCELLED` Status** | Backend `MatchRequestStatus` enum defines `CANCELLED`, but neither Backend, Admin app, nor User app implements cancellation. | `backend/app/models/models.py:63` |
