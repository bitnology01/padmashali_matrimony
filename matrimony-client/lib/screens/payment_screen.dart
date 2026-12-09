import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/user_role.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({
    super.key,
    required this.currentUser,
  });

  final ProfileModel currentUser;

  void _showDigitalBill(BuildContext context, PaymentModel payment) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ClientDigitalBillScreen(
          currentUser: currentUser,
          payment: payment,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = ClientStore.instance;
    final payments = store.payments;
    final statusUpper = store.subscriptionStatus.toUpperCase();
    final isActive = statusUpper == 'ACTIVE';
    final statusLabel = isActive
        ? tr('Active')
        : (statusUpper.isEmpty ? 'Inactive' : tr(statusUpper));
    double totalDays = 180.0;
    final startDt = _parseDisplayDate(store.subscriptionStart);
    final expDt = _parseDisplayDate(store.subscriptionExpiry);
    if (startDt != null && expDt != null) {
      final span = expDt.difference(startDt).inDays;
      if (span > 0) totalDays = span.toDouble();
    }
    final progressValue = isActive
        ? (1.0 - (store.subscriptionDaysRemaining / totalDays)).clamp(0.05, 1.0)
        : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        Text(
          tr('Subscription'),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 14),

        // Subscription Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFE0F2FE),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tr('6-Month Standard'),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? const Color(0xFF5CB85C)
                          : const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      statusLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                store.subscriptionDaysRemaining > 0
                    ? '${store.subscriptionDaysRemaining} ${tr('days remaining')}'
                    : tr('Membership plan'),
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progressValue,
                  minHeight: 6,
                  backgroundColor: Colors.white,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF0C4A6E),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    store.subscriptionStart.isNotEmpty
                        ? store.subscriptionStart
                        : '—',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                  Text(
                    store.subscriptionExpiry.isNotEmpty
                        ? store.subscriptionExpiry
                        : '—',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        const Text(
          'Payment history',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 6),

        if (payments.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'No payments recorded yet.',
              style: TextStyle(color: Color(0xFF64748B), fontSize: 13.5),
            ),
          )
        else
          ...List.generate(payments.length, (index) {
            final payment = payments[index];
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: payment.amount,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                TextSpan(
                                  text: ' · ${payment.paymentMode}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${payment.receiptNumber} · ${payment.paymentDate}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          if (!payment.billGenerated) ...[
                            const SizedBox(height: 4),
                            Text(
                              tr('Payment is completed. Digital bill is pending.'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: payment.billGenerated
                          ? tr('View & Download Digital Bill')
                          : tr('Payment is completed. Digital bill is pending.'),
                      child: TextButton(
                        onPressed: payment.billGenerated
                            ? () => _showDigitalBill(context, payment)
                            : null,
                        style: TextButton.styleFrom(
                          backgroundColor: payment.billGenerated
                              ? const Color(0xFFE0F2FE)
                              : const Color(0xFFF1F5F9),
                          foregroundColor: payment.billGenerated
                              ? const Color(0xFF0C4A6E)
                              : const Color(0xFF94A3B8),
                          disabledBackgroundColor: const Color(0xFFF1F5F9),
                          disabledForegroundColor: const Color(0xFF94A3B8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          tr('View Bill'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: const Color(0xFFE2E8F0),
              ),
            ],
          );
        }),

        const SizedBox(height: 18),
        const Text(
          'Payments are recorded offline by Admin. Digital bills are available above.',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF64748B),
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

DateTime? _parseDisplayDate(String raw) {
  final parts = raw.trim().split(RegExp(r'\s+'));
  if (parts.length != 3) return null;
  const months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };
  final d = int.tryParse(parts[0]);
  final m = months[parts[1].toLowerCase()];
  final y = int.tryParse(parts[2]);
  if (d == null || m == null || y == null) return null;
  return DateTime(y, m, d);
}

Uint8List? _tryDecodeBase64(String dataUrl) {
  try {
    return base64Decode(dataUrl.split(';base64,').last.trim());
  } catch (_) {
    return null;
  }
}

class _ClientDigitalBillScreen extends StatelessWidget {
  const _ClientDigitalBillScreen({
    required this.currentUser,
    required this.payment,
  });

  final ProfileModel currentUser;
  final PaymentModel payment;

  static const _maroon = Color(0xFF7C1D3A);

  String _amountInWords(String amountStr) {
    final numeric = double.tryParse(
            amountStr.replaceAll(RegExp(r'[^0-9.]'), '')) ??
        0;
    final rupees = numeric.round();
    if (rupees == 0) return 'Rupees Zero Only';
    const ones = [
      '', 'One', 'Two', 'Three', 'Four', 'Five', 'Six', 'Seven', 'Eight',
      'Nine', 'Ten', 'Eleven', 'Twelve', 'Thirteen', 'Fourteen', 'Fifteen',
      'Sixteen', 'Seventeen', 'Eighteen', 'Nineteen',
    ];
    const tens = [
      '', '', 'Twenty', 'Thirty', 'Forty', 'Fifty', 'Sixty', 'Seventy',
      'Eighty', 'Ninety',
    ];
    String twoDigits(int n) => n < 20
        ? ones[n]
        : '${tens[n ~/ 10]}${n % 10 != 0 ? ' ${ones[n % 10]}' : ''}'.trim();
    String threeDigits(int n) => n < 100
        ? twoDigits(n)
        : '${ones[n ~/ 100]} Hundred${n % 100 != 0 ? ' ${twoDigits(n % 100)}' : ''}'
            .trim();

    var n = rupees;
    final parts = <String>[];
    final crore = n ~/ 10000000;
    n %= 10000000;
    final lakh = n ~/ 100000;
    n %= 100000;
    final thousand = n ~/ 1000;
    n %= 1000;
    if (crore > 0) parts.add('${twoDigits(crore)} Crore');
    if (lakh > 0) parts.add('${twoDigits(lakh)} Lakh');
    if (thousand > 0) parts.add('${twoDigits(thousand)} Thousand');
    if (n > 0) parts.add(threeDigits(n));
    return 'Rupees ${parts.join(' ').trim()} Only';
  }

  @override
  Widget build(BuildContext context) {
    final store = ClientStore.instance;
    final sigUrl = store.companySignatureUrl;
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final todayStr =
        '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}';
    final qrPayload =
        'Receipt No: ${payment.receiptNumber}\n'
        'Amount Paid: ${payment.amount}\n'
        'Date: ${payment.paymentDate}\n'
        'Receiver: Padmashali Matrimony (${store.companyName})\n'
        'Paid By: ${currentUser.fullName}\n'
        'Status: ${payment.status}';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Receipt • ${payment.receiptNumber}'),
        actions: [
          IconButton(
            tooltip: payment.billGenerated &&
                    payment.status.toUpperCase() == 'PAID'
                ? 'Download PDF'
                : 'Digital bill not generated by Admin yet',
            icon: const Icon(Icons.download_rounded),
            onPressed: (payment.billGenerated &&
                    payment.status.toUpperCase() == 'PAID')
                ? () async {
                    if (payment.backendId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Receipt PDF not available.'),
                        ),
                      );
                      return;
                    }
                    try {
                      final bytes =
                          await ClientApiClient.instance.downloadReceiptPdf(
                        payment.backendId!,
                      );
                      final savedPath = await FilePicker.saveFile(
                        dialogTitle: 'Save Receipt PDF',
                        fileName: '${payment.receiptNumber}.pdf',
                        bytes: bytes,
                      );
                      if (context.mounted) {
                        if (savedPath != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Saved receipt to $savedPath'),
                            ),
                          );
                        } else if (kIsWeb) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Downloaded ${payment.receiptNumber}.pdf (${bytes.length} bytes)',
                              ),
                            ),
                          );
                        }
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to download PDF: $e'),
                          ),
                        );
                      }
                    }
                  }
                : null,
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(height: 6, color: _maroon),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Padmashali Matrimony',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: _maroon,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Trusted matchmaking for the community',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  Text(
                                    'Contact: ${store.companyPhone}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'PAYMENT RECEIPT',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  payment.receiptNumber,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(height: 24, color: Color(0xFFE2E8F0)),
                        Row(
                          children: [
                            Expanded(
                              child: _InfoBox(
                                label: 'BILLED TO (MEMBER)',
                                title: currentUser.fullName,
                                subtitle: currentUser.displayLocation.isNotEmpty
                                    ? '${currentUser.profileCode} • ${currentUser.displayLocation}'
                                    : currentUser.profileCode,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _InfoBox(
                                label: 'ISSUED BY',
                                title: store.companyName.isNotEmpty
                                    ? store.companyName
                                    : 'Padmashali Matrimony',
                                subtitle: store.companyAddress.isNotEmpty
                                    ? store.companyAddress
                                    : 'Solapur',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          color: const Color(0xFFF8FAFC),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'DESCRIPTION',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              Text(
                                'AMOUNT',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Matrimony Premium Subscription',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Period: ${payment.periodStart} to ${payment.periodExpiry}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                payment.amount,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFE2E8F0)),
                        const SizedBox(height: 12),
                        _BillRow('Payment Date', payment.paymentDate),
                        _BillRow('Payment Mode', payment.paymentMode),
                        _BillRow('Transaction Ref', payment.transactionRef),
                        _BillRow('Valid Until', payment.periodExpiry),
                        if (payment.status.toLowerCase() == 'partial') ...[
                          _BillRow('Amount Paid', payment.amount),
                          () {
                            final match = RegExp(
                                    r'Pending:\s*(?:₹|Rs\.?\s*)?([0-9]+(?:\.[0-9]+)?)',
                                    caseSensitive: false)
                                .firstMatch(payment.adminRemarks);
                            final rem = match != null
                                ? double.tryParse(match.group(1) ?? '')
                                : null;
                            return _BillRow(
                              'Remaining Amount',
                              rem != null
                                  ? '₹${rem.toStringAsFixed(2)}'
                                  : 'N/A',
                            );
                          }(),
                        ],
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Amount in words',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _amountInWords(payment.amount),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: _maroon,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'TOTAL PAID',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                payment.amount,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Column(
                              children: [
                                QrImageView(
                                  data: qrPayload,
                                  size: 76,
                                  padding: EdgeInsets.zero,
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Scan to verify',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(
                              width: 145,
                              child: Column(
                                children: [
                                  if (sigUrl.startsWith('http'))
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Image.network(
                                        sigUrl,
                                        height: 40,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, _, _) =>
                                            const SizedBox(height: 28),
                                      ),
                                    )
                                  else if (sigUrl.startsWith('data:'))
                                    Builder(
                                      builder: (context) {
                                        final bytes = _tryDecodeBase64(sigUrl);
                                        if (bytes == null) {
                                          return const SizedBox(height: 28);
                                        }
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 4),
                                          child: Image.memory(
                                            bytes,
                                            height: 40,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, _, _) =>
                                                const SizedBox(height: 28),
                                          ),
                                        );
                                      },
                                    )
                                  else
                                    const SizedBox(height: 28),
                                  Container(
                                      height: 1, color: Colors.black87),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Authorized Signatory',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Text(
                                    'Padmashali Matrimony',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 24, color: Color(0xFFE2E8F0)),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Generated by Padmashali Matrimony Admin',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                            Text(
                              'Generated on: $todayStr',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'This is a computer-generated receipt and does not require a signature. Fees once paid are non-refundable.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.label,
    required this.title,
    required this.subtitle,
  });

  final String label;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: Color(0xFF7C1D3A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}
