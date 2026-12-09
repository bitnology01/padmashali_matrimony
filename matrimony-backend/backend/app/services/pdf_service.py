import base64
from datetime import date, datetime
from io import BytesIO

from reportlab.graphics import renderPDF
from reportlab.graphics.barcode.qr import QrCodeWidget
from reportlab.graphics.shapes import Drawing
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.utils import ImageReader
from reportlab.pdfgen import canvas


_MAROON = colors.HexColor("#7C1D3A")
_TEXT_DARK = colors.HexColor("#0F172A")
_TEXT_MUTED = colors.HexColor("#64748B")
_BORDER = colors.HexColor("#E2E8F0")
_LIGHT_BG = colors.HexColor("#F8FAFC")


def _format_display_date(value: str) -> str:
    if not value:
        return "N/A"
    try:
        dt = datetime.fromisoformat(value.strip()[:10])
        return dt.strftime("%d %b %Y")
    except Exception:
        return value


def _number_to_indian_words(n: int) -> str:
    if n == 0:
        return "Zero"
    ones = [
        "", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine",
        "Ten", "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen",
        "Seventeen", "Eighteen", "Nineteen",
    ]
    tens = ["", "", "Twenty", "Thirty", "Forty", "Fifty", "Sixty", "Seven", "Eighty", "Ninety"]
    tens[7] = "Seventy"

    def two_digits(num: int) -> str:
        if num < 20:
            return ones[num]
        return (tens[num // 10] + (" " + ones[num % 10] if num % 10 else "")).strip()

    def three_digits(num: int) -> str:
        if num < 100:
            return two_digits(num)
        rem = num % 100
        return (ones[num // 100] + " Hundred" + (" " + two_digits(rem) if rem else "")).strip()

    parts = []
    crore = n // 10000000
    n %= 10000000
    lakh = n // 100000
    n %= 100000
    thousand = n // 1000
    n %= 1000
    if crore:
        parts.append(f"{two_digits(crore)} Crore")
    if lakh:
        parts.append(f"{two_digits(lakh)} Lakh")
    if thousand:
        parts.append(f"{two_digits(thousand)} Thousand")
    if n:
        parts.append(three_digits(n))
    return " ".join(parts).strip()


def _amount_in_words(amount_str: str) -> str:
    try:
        val = float(amount_str)
    except Exception:
        return "Rupees Zero Only"
    rupees = int(val)
    return f"Rupees {_number_to_indian_words(rupees)} Only"


def _decode_signature_image(sig_url: str | None) -> ImageReader | None:
    if not sig_url:
        return None
    try:
        if sig_url.startswith("http://") or sig_url.startswith("https://"):
            import httpx

            resp = httpx.get(sig_url, timeout=10.0)
            if resp.status_code == 200 and resp.content:
                return ImageReader(BytesIO(resp.content))
        if sig_url.startswith("data:") and ";base64," in sig_url:
            b64_part = sig_url.split(";base64,", 1)[1]
            raw = base64.b64decode(b64_part)
            return ImageReader(BytesIO(raw))
    except Exception:
        return None
    return None


def generate_receipt_pdf(
    *,
    company_name: str,
    receipt_number: str,
    payment_date: str,
    payment_time: str = "",
    customer_name: str,
    profile_code: str,
    amount: str,
    payment_mode: str,
    transaction_reference: str | None,
    subscription_period: str,
    payment_status: str,
    contact_phone: str = "9028724449",
    company_address: str = "Solapur",
    member_name: str | None = None,
    member_address: str = "",
    subscription_start: str = "",
    subscription_expiry: str = "",
    digital_signature_url: str | None = None,
    admin_remarks: str = "",
) -> bytes:
    """Generate a PDF payment receipt matching the official Padmashali Matrimony bill layout."""
    buffer = BytesIO()
    pdf = canvas.Canvas(buffer, pagesize=A4)
    width, height = A4
    margin = 42
    content_w = width - 2 * margin

    # Top accent bar
    pdf.setFillColor(_MAROON)
    pdf.rect(0, height - 6, width, 6, stroke=0, fill=1)

    # Header
    y = height - 48
    pdf.setFillColor(_MAROON)
    pdf.setFont("Helvetica-Bold", 17)
    pdf.drawString(margin, y, "Padmashali Matrimony")

    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 9.5)
    pdf.drawString(margin, y - 15, "Trusted matchmaking for the community")
    pdf.drawString(margin, y - 28, f"Contact: {contact_phone or '9028724449'}")

    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 9)
    pdf.drawRightString(width - margin, y + 2, "PAYMENT RECEIPT")
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica-Bold", 12)
    pdf.drawRightString(width - margin, y - 14, receipt_number)

    # Divider
    y -= 44
    pdf.setStrokeColor(_BORDER)
    pdf.setLineWidth(1)
    pdf.line(margin, y, width - margin, y)

    # Two side-by-side info boxes
    y -= 18
    box_h = 64
    gap = 14
    box_w = (content_w - gap) / 2

    # Left Box: BILLED TO (MEMBER)
    pdf.setFillColor(_LIGHT_BG)
    pdf.setStrokeColor(_BORDER)
    pdf.roundRect(margin, y - box_h, box_w, box_h, 8, stroke=1, fill=1)
    pdf.setFillColor(_MAROON)
    pdf.setFont("Helvetica-Bold", 8)
    pdf.drawString(margin + 12, y - 16, "BILLED TO (MEMBER)")
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica-Bold", 11)
    pdf.drawString(margin + 12, y - 34, member_name or customer_name)
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 9.5)
    member_sub = (
        f"{profile_code} | {member_address}"
        if (profile_code and profile_code != "N/A" and member_address)
        else (profile_code if (profile_code and profile_code != "N/A") else (member_address or "Valued Member"))
    )
    pdf.drawString(margin + 12, y - 50, member_sub)

    # Right Box: ISSUED BY
    rx = margin + box_w + gap
    pdf.setFillColor(_LIGHT_BG)
    pdf.roundRect(rx, y - box_h, box_w, box_h, 8, stroke=1, fill=1)
    pdf.setFillColor(_MAROON)
    pdf.setFont("Helvetica-Bold", 8)
    pdf.drawString(rx + 12, y - 16, "ISSUED BY")
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica-Bold", 11)
    pdf.drawString(rx + 12, y - 34, company_name or "Padmashali Matrimony")
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 9.5)
    pdf.drawString(rx + 12, y - 50, company_address or "Solapur")

    # Description / Amount table header
    y -= box_h + 22
    pdf.setFillColor(_LIGHT_BG)
    pdf.rect(margin, y - 24, content_w, 24, stroke=0, fill=1)
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica-Bold", 8.5)
    pdf.drawString(margin + 10, y - 16, "DESCRIPTION")
    pdf.drawRightString(width - margin - 10, y - 16, "AMOUNT")

    # Item row
    try:
        amt_float = float(amount)
        amt_formatted = f"Rs. {amt_float:,.2f}"
    except Exception:
        amt_formatted = f"Rs. {amount}"

    start_disp = _format_display_date(subscription_start) if subscription_start else ""
    exp_disp = _format_display_date(subscription_expiry) if subscription_expiry else ""
    period_disp = f"{start_disp} to {exp_disp}" if (start_disp and exp_disp) else subscription_period

    y -= 44
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica-Bold", 10.5)
    pdf.drawString(margin + 10, y, "Matrimony Premium Subscription")
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 9)
    pdf.drawString(margin + 10, y - 15, f"Period: {period_disp}")
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica", 10.5)
    pdf.drawRightString(width - margin - 10, y - 2, amt_formatted)

    y -= 28
    pdf.setStrokeColor(_BORDER)
    pdf.line(margin, y, width - margin, y)

    # Metadata 2-column grid
    y -= 22
    mid_x = margin + content_w / 2 + 8
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 9.5)
    pdf.drawString(margin, y, "Payment Date")
    pdf.drawString(mid_x, y, "Payment Mode")
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica-Bold", 9.5)
    pdf.drawRightString(margin + content_w / 2 - 12, y, _format_display_date(payment_date))
    pdf.drawRightString(width - margin, y, payment_mode)

    y -= 10
    pdf.setStrokeColor(_BORDER)
    pdf.line(margin, y, width - margin, y)

    y -= 20
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 9.5)
    pdf.drawString(margin, y, "Transaction Ref")
    pdf.drawString(mid_x, y, "Valid Until")
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica-Bold", 9.5)
    pdf.drawRightString(margin + content_w / 2 - 12, y, transaction_reference or "N/A")
    pdf.drawRightString(width - margin, y, exp_disp or "N/A")

    # Amount in words box
    y -= 18
    words_h = 46
    pdf.setFillColor(_LIGHT_BG)
    pdf.setStrokeColor(_BORDER)
    pdf.roundRect(margin, y - words_h, content_w, words_h, 8, stroke=1, fill=1)
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 8.5)
    pdf.drawString(margin + 12, y - 16, "Amount in words")
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica-Bold", 10)
    pdf.drawString(margin + 12, y - 34, _amount_in_words(amount))

    # Subtotal & Discount (plus Remaining if Partial)
    y -= words_h + 22
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 9.5)
    pdf.drawString(margin, y, "Amount Paid" if payment_status.lower() == "partial" else "Subtotal")
    pdf.drawRightString(width - margin, y, amt_formatted)
    y -= 18
    pdf.drawString(margin, y, "Discount")
    pdf.drawRightString(width - margin, y, "Rs. 0.00")

    if payment_status.lower() == "partial" and admin_remarks:
        import re

        m = re.search(r"Pending:\s*(?:₹|Rs\.?\s*)?([0-9]+(?:\.[0-9]+)?)", admin_remarks, re.IGNORECASE)
        if m:
            rem_val = float(m.group(1))
            y -= 18
            pdf.setFillColor(colors.HexColor("#B45309"))
            pdf.setFont("Helvetica-Bold", 9.5)
            pdf.drawString(margin, y, "Remaining Amount")
            pdf.drawRightString(width - margin, y, f"Rs. {rem_val:,.2f}")

    # TOTAL PAID Maroon Bar
    y -= 14
    bar_h = 36
    pdf.setFillColor(_MAROON)
    pdf.roundRect(margin, y - bar_h, content_w, bar_h, 8, stroke=0, fill=1)
    pdf.setFillColor(colors.white)
    pdf.setFont("Helvetica-Bold", 10)
    pdf.drawString(margin + 14, y - 22, "TOTAL PAID")
    pdf.setFont("Helvetica-Bold", 14)
    pdf.drawRightString(width - margin - 14, y - 23, amt_formatted)

    # QR Code (left side) + Signature Block (right side)
    y -= bar_h + 62
    receiver_label = company_name or "Padmashali Matrimony"
    date_disp = _format_display_date(payment_date)
    time_disp = payment_time or datetime.now().strftime("%I:%M %p")
    qr_payload = (
        f"Receipt No: {receipt_number}\n"
        f"Amount Paid: Rs. {amount}\n"
        f"Date: {date_disp}\n"
        f"Time: {time_disp}\n"
        f"Receiver: {receiver_label}\n"
        f"Paid By: {customer_name}\n"
        f"Status: {payment_status}"
    )
    qr_widget = QrCodeWidget(qr_payload)
    qr_bounds = qr_widget.getBounds()
    qr_w = qr_bounds[2] - qr_bounds[0]
    qr_h = qr_bounds[3] - qr_bounds[1]
    qr_size = 64
    drawing = Drawing(qr_size, qr_size, transform=[qr_size / qr_w, 0, 0, qr_size / qr_h, 0, 0])
    drawing.add(qr_widget)
    renderPDF.draw(drawing, pdf, margin, y - 16)
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 7.5)
    pdf.drawString(margin, y - 26, "Scan to verify")

    sig_reader = _decode_signature_image(digital_signature_url)
    sig_line_w = 140
    sig_x = width - margin - sig_line_w
    if sig_reader is not None:
        pdf.drawImage(
            sig_reader,
            sig_x + 15,
            y + 6,
            width=110,
            height=42,
            preserveAspectRatio=True,
            mask="auto",
        )
    pdf.setStrokeColor(_TEXT_DARK)
    pdf.setLineWidth(0.8)
    pdf.line(sig_x, y, width - margin, y)
    pdf.setFillColor(_TEXT_DARK)
    pdf.setFont("Helvetica-Bold", 9.5)
    pdf.drawCentredString(sig_x + sig_line_w / 2, y - 14, "Authorized Signatory")
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 8.5)
    pdf.drawCentredString(sig_x + sig_line_w / 2, y - 26, "Padmashali Matrimony")

    # Footer
    footer_y = 66
    pdf.setStrokeColor(_BORDER)
    pdf.line(margin, footer_y + 18, width - margin, footer_y + 18)
    pdf.setFillColor(_TEXT_MUTED)
    pdf.setFont("Helvetica", 8.5)
    pdf.drawString(margin, footer_y, "Generated by Padmashali Matrimony Admin")
    pdf.drawRightString(width - margin, footer_y, f"Generated on: {date.today().strftime('%d %b %Y')}")

    pdf.setFont("Helvetica", 8)
    pdf.drawCentredString(
        width / 2,
        footer_y - 22,
        "This is a computer-generated receipt and does not require a signature. Fees once paid are non-refundable.",
    )

    pdf.showPage()
    pdf.save()
    buffer.seek(0)
    return buffer.getvalue()
