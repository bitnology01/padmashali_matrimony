import re
from typing import Any


FIELD_PATTERNS: dict[str, list[str]] = {
    "full_name": [r"(?:full\s*name|name)\s*[:\-]\s*(.+)"],
    "date_of_birth": [r"(?:date\s*of\s*birth|dob|birth\s*date)\s*[:\-]\s*(.+)"],
    "height": [r"(?:height)\s*[:\-]\s*(.+)"],
    "marital_status": [r"(?:marital\s*status)\s*[:\-]\s*(.+)"],
    "mother_tongue": [r"(?:mother\s*tongue|language)\s*[:\-]\s*(.+)"],
    "native_place": [r"(?:native\s*place|native)\s*[:\-]\s*(.+)"],
    "current_location": [r"(?:current\s*location|city|address|residence)\s*[:\-]\s*(.+)"],
    "contact_number": [r"(?:contact\s*(?:no|number)|mobile|phone)\s*[:\-]\s*(\+?\d[\d\s\-]{7,15})"],
    "education": [r"(?:education|qualification)\s*[:\-]\s*(.+)"],
    "occupation": [r"(?:occupation|profession|job)\s*[:\-]\s*(.+)"],
    "income": [r"(?:annual\s*income|income|salary)\s*[:\-]\s*(.+)"],
}


def parse_biodata_text(raw_text: str) -> tuple[dict[str, Any], list[str]]:
    """Map on-device OCR raw text to structured profile fields."""
    extracted: dict[str, Any] = {}
    warnings: list[str] = []

    lines = [line.strip() for line in raw_text.splitlines() if line.strip()]
    joined = "\n".join(lines)

    for field, patterns in FIELD_PATTERNS.items():
        for pattern in patterns:
            match = re.search(pattern, joined, flags=re.IGNORECASE | re.MULTILINE)
            if match:
                extracted[field] = match.group(1).strip()
                break

    if not extracted:
        warnings.append("No structured fields matched. Please review and enter manually.")

    return extracted, warnings
