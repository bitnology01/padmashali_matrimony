from html import escape

from app.models import CompanyDetail


def build_default_privacy_policy(
    company_name: str = "Padmashali Matrimony",
    contact_email: str = "support@padmashalimatrimony.in",
    contact_phone: str = "9028724449",
    address: str = "Solapur, Maharashtra, India",
) -> str:
    """Return comprehensive default Privacy Policy text including OCR disclosure."""
    return f"""Privacy Policy for {company_name}

1. Overview
{company_name} ("we", "our", or "us") respects your privacy and is committed to protecting the personal and family information you share with us for community matchmaking services.

2. Eligibility (18+ Only)
This platform is strictly intended for individuals aged 18 years or older (and of legal marriageable age under applicable Indian law) seeking matrimonial alliances within the Padmashali community.

3. Information We Collect
When an administrator creates or updates your profile on your behalf, or when you use the app, we may collect:
- Identity & Profile Details: Full name, gender, date of birth, height, weight, complexion, religion, caste, gotra, mother tongue, known languages, and horoscope details.
- Education & Career: Qualification, education field, occupation, and annual income.
- Family & Contact Details: Father's and mother's details, siblings, native place, current address, mobile number, WhatsApp number, and email address.
- Photos & Documents: Profile photographs and biodata card images provided for registration.
- Device & Technical Data: Push notification tokens (FCM) and basic session/security logs to prevent unauthorized access.

4. Biodata Scanning & OCR Processing
To make profile creation faster and more accurate, our authorized administrators may scan physical or digital biodata cards using Optical Character Recognition (OCR) and AI-assisted extraction (such as the Google Gemini API).
- Images submitted for OCR are used solely to extract structured profile fields (such as name, date of birth, education, occupation, and contact details).
- Extracted details are reviewed and confirmed by an administrator before being saved to your profile.
- We do not use OCR data for advertising or unrelated profiling.

5. How We Use Your Information
Your information is used strictly to:
- Create, verify, and manage your matrimony profile.
- Display eligible profiles and facilitate matchmaking requests within the platform.
- Send important account, match, and subscription notifications.
- Maintain platform security, prevent misuse, and comply with legal obligations.

6. Information Sharing & Third-Party Services
We never sell or rent your personal data to third parties or advertisers. Limited data is processed only through trusted infrastructure providers necessary to operate the app:
- Cloud Image Storage (ImageKit) for secure hosting of profile photographs.
- Push Notifications (Firebase Cloud Messaging) for delivering match and account alerts.
- AI OCR Service (Google Gemini API) when an administrator scans a biodata card during assisted registration.
- Matchmaking Visibility: Profile details are shared only with authorized users/matches in accordance with platform rules and subscription access.

7. Data Retention & Security
We protect your data using encrypted transport (HTTPS), hashed passwords, role-based access controls, and signed media URLs. We retain your profile data while your account is active or as required by law.

8. Your Rights & Account Deletion
You have the right to review, correct, or request deletion of your profile and personal data at any time. To request profile updates, data export, or account deletion, please contact our support team:
- Organization: {company_name}
- Phone: {contact_phone}
- Email: {contact_email}
- Address: {address}
"""


def build_default_terms_and_conditions(
    company_name: str = "Padmashali Matrimony",
    contact_email: str = "support@padmashalimatrimony.in",
    contact_phone: str = "9028724449",
) -> str:
    """Return comprehensive default Terms & Conditions text."""
    return f"""Terms & Conditions for {company_name}

1. Acceptance of Terms
By logging into and using {company_name}, you confirm that you have read, understood, and agree to be bound by these Terms & Conditions and our Privacy Policy.

2. Eligibility
You must be at least 18 years old (and legally eligible to marry under Indian law) to register or maintain a profile on {company_name}.

3. Account Creation & Accuracy of Information
Accounts are created and verified by authorized {company_name} administrators (including optional OCR-assisted biodata entry). You are responsible for ensuring that all information on your profile is truthful, accurate, and up to date.

4. Acceptable Use
You agree to use this platform solely for genuine matrimonial matchmaking. You must not:
- Harass, abuse, or mislead other members.
- Share, screenshot, redistribute, or misuse other members' photos or contact details outside the platform.
- Share your login credentials with unauthorized third parties.

5. Verification & Disclaimer
While administrators take reasonable steps to verify profiles, {company_name} does not guarantee the accuracy of every user-submitted detail or the outcome of any match. Users and families are advised to conduct their own independent verification before finalizing any alliance.

6. Subscriptions & Payments
Paid membership plans and renewals are managed through authorized channels and are non-transferable.

7. Suspension & Termination
We reserve the right to suspend or terminate any account that violates these terms, provides false information, or engages in inappropriate conduct.

8. Contact
For questions, complaints, or account requests, contact {company_name} at {contact_phone} or {contact_email}.
"""


def resolve_legal_texts(details: CompanyDetail | None) -> dict[str, str]:
    """Resolve company metadata plus non-empty privacy policy and terms texts."""
    raw_company_name = (
        details.company_name.strip()
        if details and details.company_name and details.company_name.strip()
        else "Padmashali Matrimony"
    )
    platform_name = "Padmashali Matrimony"
    contact_email = (
        details.contact_email.strip()
        if details and details.contact_email and details.contact_email.strip()
        else "support@padmashalimatrimony.in"
    )
    contact_phone = (
        details.contact_phone.strip()
        if details and details.contact_phone and details.contact_phone.strip()
        else "9028724449"
    )
    address = (
        details.address.strip()
        if details and details.address and details.address.strip()
        else "Solapur, Maharashtra, India"
    )
    privacy = (
        details.privacy_policy.strip()
        if details and details.privacy_policy and details.privacy_policy.strip()
        else build_default_privacy_policy(
            company_name=platform_name,
            contact_email=contact_email,
            contact_phone=contact_phone,
            address=address,
        )
    )
    if raw_company_name and raw_company_name != platform_name:
        privacy = privacy.replace(raw_company_name, platform_name)
    terms = (
        details.terms_and_conditions.strip()
        if details and details.terms_and_conditions and details.terms_and_conditions.strip()
        else build_default_terms_and_conditions(
            company_name=platform_name,
            contact_email=contact_email,
            contact_phone=contact_phone,
        )
    )
    if raw_company_name and raw_company_name != platform_name:
        terms = terms.replace(raw_company_name, platform_name)
    return {
        "company_name": raw_company_name,
        "contact_email": contact_email,
        "contact_phone": contact_phone,
        "address": address,
        "privacy_policy": privacy,
        "terms_and_conditions": terms,
    }


def render_legal_html(
    title: str,
    company_name: str,
    body_text: str,
    other_link_label: str,
    other_link_href: str,
    user_name: str | None = None,
) -> str:
    """Render a clean, Google-style mobile-responsive HTML page for public web viewing."""
    safe_title = escape(title)
    safe_company = escape("Padmashali Matrimony")
    safe_user = escape(user_name.strip()) if user_name and user_name.strip() else ""
    sections_html = []
    for block in body_text.strip().split("\n\n"):
        lines = [escape(line.strip()) for line in block.splitlines() if line.strip()]
        if not lines:
            continue
        first = lines[0]
        if first.startswith("Privacy Policy") or first.startswith("Terms &"):
            continue
        is_numbered = len(first) > 2 and first[0].isdigit() and ". " in first[:5]
        if is_numbered:
            body_lines = lines[1:]
            formatted_body = []
            list_items = []
            for ln in body_lines:
                if ln.startswith("- "):
                    list_items.append(f"<li>{ln[2:]}</li>")
                else:
                    if list_items:
                        formatted_body.append(f"<ul>{''.join(list_items)}</ul>")
                        list_items = []
                    formatted_body.append(f"<p>{ln}</p>")
            if list_items:
                formatted_body.append(f"<ul>{''.join(list_items)}</ul>")
            sections_html.append(
                f"<section class='policy-section'><h2>{first}</h2>{''.join(formatted_body)}</section>"
            )
        else:
            sections_html.append(f"<section class='policy-section'><p>{'<br>'.join(lines)}</p></section>")

    content_html = "\n".join(sections_html)
    user_pill = (
        f"<div class='user-pill'><span class='avatar'>{escape(safe_user[0].upper())}</span>"
        f"<span>Signed in as <strong>{safe_user}</strong></span></div>"
        if safe_user
        else ""
    )
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>{safe_title} &ndash; {safe_company}</title>
  <style>
    :root {{
      --g-blue: #1a73e8;
      --g-blue-soft: #e8f0fe;
      --g-text: #202124;
      --g-muted: #5f6368;
      --g-border: #dadce0;
      --g-bg: #ffffff;
      --g-surface: #f8f9fa;
    }}
    * {{ box-sizing: border-box; }}
    body {{
      font-family: "Google Sans", "Segoe UI", Roboto, -apple-system, BlinkMacSystemFont, sans-serif;
      background: var(--g-bg);
      color: var(--g-text);
      margin: 0;
      padding: 0;
      line-height: 1.7;
      -webkit-font-smoothing: antialiased;
    }}
    .topbar {{
      position: sticky;
      top: 0;
      z-index: 10;
      background: rgba(255, 255, 255, 0.96);
      backdrop-filter: blur(8px);
      border-bottom: 1px solid var(--g-border);
      padding: 14px 24px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      flex-wrap: wrap;
    }}
    .brand {{
      display: flex;
      align-items: center;
      gap: 10px;
      font-size: 18px;
      font-weight: 600;
      color: var(--g-text);
      letter-spacing: -0.2px;
    }}
    .brand-dot {{
      width: 10px;
      height: 10px;
      border-radius: 50%;
      background: var(--g-blue);
    }}
    .user-pill {{
      display: inline-flex;
      align-items: center;
      gap: 8px;
      background: var(--g-surface);
      border: 1px solid var(--g-border);
      border-radius: 999px;
      padding: 5px 12px 5px 6px;
      font-size: 13px;
      color: var(--g-muted);
    }}
    .user-pill .avatar {{
      width: 24px;
      height: 24px;
      border-radius: 50%;
      background: var(--g-blue);
      color: #fff;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      font-weight: 600;
      font-size: 12px;
    }}
    .hero {{
      background: var(--g-surface);
      border-bottom: 1px solid var(--g-border);
      padding: 40px 24px 32px;
    }}
    .container {{
      max-width: 820px;
      margin: 0 auto;
    }}
    .eyebrow {{
      display: inline-block;
      color: var(--g-blue);
      font-size: 12px;
      font-weight: 600;
      letter-spacing: 0.6px;
      text-transform: uppercase;
      margin-bottom: 8px;
    }}
    h1 {{
      margin: 0 0 10px 0;
      font-size: 32px;
      font-weight: 500;
      letter-spacing: -0.5px;
      color: var(--g-text);
    }}
    .subtitle {{
      color: var(--g-muted);
      font-size: 15px;
      margin: 0;
    }}
    main {{
      padding: 28px 24px 56px;
    }}
    .policy-section {{
      padding: 20px 0;
      border-bottom: 1px solid #f1f3f4;
    }}
    .policy-section:last-of-type {{
      border-bottom: none;
    }}
    h2 {{
      font-size: 20px;
      font-weight: 500;
      color: var(--g-text);
      margin: 0 0 10px 0;
      letter-spacing: -0.2px;
    }}
    p {{
      margin: 0 0 12px 0;
      font-size: 15px;
      color: #3c4043;
    }}
    ul {{
      margin: 6px 0 12px 20px;
      padding: 0;
      color: #3c4043;
      font-size: 15px;
    }}
    li {{
      margin-bottom: 6px;
    }}
    .footer {{
      margin-top: 32px;
      padding-top: 20px;
      border-top: 1px solid var(--g-border);
      font-size: 14px;
      color: var(--g-muted);
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-wrap: wrap;
      gap: 12px;
    }}
    a {{
      color: var(--g-blue);
      text-decoration: none;
      font-weight: 500;
    }}
    a:hover {{
      text-decoration: underline;
    }}
  </style>
</head>
<body>
  <header class="topbar">
    <div class="brand">
      <span class="brand-dot"></span>
      <span>{safe_company}</span>
    </div>
    {user_pill}
  </header>
  <section class="hero">
    <div class="container">
      <div class="eyebrow">{safe_company} &bull; Legal &amp; Privacy</div>
      <h1>{safe_title}</h1>
      <p class="subtitle">When you use our matchmaking services, you&rsquo;re trusting us with your information. We understand this is a big responsibility and work hard to protect your data.</p>
    </div>
  </section>
  <main>
    <div class="container">
      {content_html}
      <div class="footer">
        <span>&copy; {safe_company}</span>
        <a href="{escape(other_link_href)}">View {escape(other_link_label)} &rarr;</a>
      </div>
    </div>
  </main>
</body>
</html>"""
