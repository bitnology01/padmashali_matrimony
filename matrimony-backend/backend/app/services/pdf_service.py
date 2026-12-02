from io import BytesIO
from reportlab.lib.pagesizes import A4
from reportlab.pdfgen import canvas


def generate_receipt_pdf(
    *,
    company_name: str,
    receipt_number: str,
    payment_date: str,
    customer_name: str,
    profile_code: str,
    amount: str,
    payment_mode: str,
    transaction_reference: str | None,
    subscription_period: str,
    payment_status: str,
) -> bytes:
    """Generate a clean PDF payment receipt in memory using ReportLab."""
    buffer = BytesIO()
    pdf = canvas.Canvas(buffer, pagesize=A4)
    width, height = A4

    y = height - 60
    pdf.setFont("Helvetica-Bold", 18)
    pdf.drawString(50, y, company_name)
    y -= 24

    pdf.setFont("Helvetica-Bold", 13)
    pdf.drawString(50, y, "Payment Receipt")
    y -= 30

    pdf.setFont("Helvetica", 11)
    rows = [
        ("Receipt Number", receipt_number),
        ("Payment Date", payment_date),
        ("Customer Name", customer_name),
        ("Profile ID", profile_code),
        ("Amount (INR)", amount),
        ("Payment Mode", payment_mode),
        ("Transaction Reference", transaction_reference or "N/A"),
        ("Subscription Period", subscription_period),
        ("Payment Status", payment_status),
    ]

    for label, value in rows:
        pdf.setFont("Helvetica-Bold", 10)
        pdf.drawString(50, y, f"{label}:")
        pdf.setFont("Helvetica", 10)
        pdf.drawString(200, y, str(value))
        y -= 22

    y -= 20
    pdf.setFont("Helvetica-Oblique", 9)
    pdf.drawString(50, y, "This is a system-generated receipt.")

    pdf.showPage()
    pdf.save()
    buffer.seek(0)
    return buffer.getvalue()
