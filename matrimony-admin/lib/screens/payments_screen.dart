import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late final TabController _tabController =
      TabController(length: 3, vsync: this);
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    final isSearching = _query.trim().isNotEmpty;

    return Column(
      children: [
        Container(
          color: Colors.white,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: 'Search by Receipt # or Name...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: isSearching
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filled(
                      tooltip: 'Record Payment',
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => const RecordPaymentDialog(),
                        );
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
              if (!isSearching)
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  indicatorColor: AppColors.primary,
                  tabs: const [
                    Tab(text: 'Paid'),
                    Tab(text: 'Unpaid'),
                    Tab(text: 'Partial'),
                  ],
                ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              if (isSearching) {
                return _buildPaymentList(store, null);
              }
              return TabBarView(
                controller: _tabController,
                children: [
                  _buildPaymentList(store, PaymentStatus.paid),
                  _buildPaymentList(store, PaymentStatus.unpaid),
                  _buildPaymentList(store, PaymentStatus.partial),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentList(DemoStore store, PaymentStatus? statusFilter) {
    final filtered = store.payments.where((p) {
      if (statusFilter != null && p.status != statusFilter) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.toLowerCase();
        return p.customerName.toLowerCase().contains(q) ||
            p.receiptNumber.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return const Center(
        child: Text(
          'No payments in this category.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final pay = filtered[index];
        return Card(
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: const CircleAvatar(
              backgroundColor: AppColors.primaryContainer,
              child: Icon(Icons.receipt_long_rounded, color: AppColors.primary),
            ),
            title: Text(
              pay.customerName,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              '${pay.receiptNumber} • ${paymentModeLabel(pay.paymentMode)} • ${formatDate(pay.paymentDate)}\nSub: ${formatDate(pay.subscriptionStart)} → ${formatDate(pay.subscriptionExpiry)}',
            ),
            isThreeLine: true,
            trailing: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${pay.amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  StatusBadge.payment(pay.status),
                ],
              ),
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PaymentDetailScreen(paymentId: pay.id),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class PaymentDetailScreen extends StatelessWidget {
  final String paymentId;

  const PaymentDetailScreen({super.key, required this.paymentId});

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final pay = store.payments.firstWhere(
          (p) => p.id == paymentId,
          orElse: () => store.payments.first,
        );
        return Scaffold(
          appBar: AppBar(
            title: const Text('Payment Details'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer
                                  .withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pay.receiptNumber,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '₹${pay.amount.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                StatusBadge.payment(pay.status),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          _row('Customer Name', pay.customerName),
                          _row('Payment Date', formatDate(pay.paymentDate)),
                          _row('Payment Mode', paymentModeLabel(pay.paymentMode)),
                          _row(
                            'Transaction Ref',
                            pay.transactionReference.isEmpty
                                ? '—'
                                : pay.transactionReference,
                          ),
                          _row(
                            'Subscription Period',
                            '${formatDate(pay.subscriptionStart)} → ${formatDate(pay.subscriptionExpiry)}',
                          ),
                          _row(
                            'Admin Remarks',
                            pay.adminRemarks.isEmpty ? '—' : pay.adminRemarks,
                          ),
                          if (pay.correctionNote != null)
                            _row('Correction Note', pay.correctionNote!),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => DigitalBillScreen(payment: pay),
                              ),
                            );
                          },
                          icon: const Icon(Icons.picture_as_pdf_outlined,
                              size: 18),
                          label: const Text('Digital Bill'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showEditBillDialog(context, pay),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit Bill'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showEditBillDialog(BuildContext context, PaymentRecord pay) {
    final amountCtrl =
        TextEditingController(text: pay.amount.toStringAsFixed(0));
    var status = pay.status;
    var selectedDate = pay.paymentDate;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Edit Bill • ${pay.receiptNumber}'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<PaymentStatus>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Payment Status'),
                  items: const [
                    DropdownMenuItem(
                        value: PaymentStatus.paid, child: Text('Paid')),
                    DropdownMenuItem(
                        value: PaymentStatus.unpaid, child: Text('Unpaid')),
                    DropdownMenuItem(
                        value: PaymentStatus.partial, child: Text('Partial')),
                    DropdownMenuItem(
                        value: PaymentStatus.refunded, child: Text('Refunded')),
                  ],
                  onChanged: (v) {
                    if (v != null) setLocal(() => status = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount (₹)'),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setLocal(() => selectedDate = picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Payment Date',
                      suffixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                    ),
                    child: Text(formatDate(selectedDate)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final amt =
                    double.tryParse(amountCtrl.text.trim()) ?? pay.amount;
                DemoStore.instance.updatePayment(
                  paymentId: pay.id,
                  amount: amt,
                  paymentDate: selectedDate,
                  status: status,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bill updated.')),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              k,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class DigitalBillScreen extends StatelessWidget {
  final PaymentRecord payment;

  const DigitalBillScreen({super.key, required this.payment});

  @override
  Widget build(BuildContext context) {
    final company = DemoStore.instance.companyDetails;
    return Scaffold(
      appBar: AppBar(
        title: Text('Digital Bill • ${payment.receiptNumber}'),
        actions: [
          IconButton(
            tooltip: 'Download PDF',
            icon: const Icon(Icons.download_rounded),
            onPressed: () async {
              final receiptId = int.tryParse(payment.id);
              if (receiptId == null) return;
              try {
                final bytes =
                    await ApiClient.instance.downloadReceiptPdf(receiptId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Receipt ${payment.receiptNumber}.pdf fetched (${bytes.length} bytes).',
                      ),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('PDF download failed: $e')),
                  );
                }
              }
            },
          ),
          IconButton(
            tooltip: 'Share Receipt',
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Ready to share the digital bill.')),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.favorite_rounded,
                              color: AppColors.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                company.companyName,
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                company.address,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge.payment(payment.status),
                      ],
                    ),
                    const Divider(height: 32),
                    const Text(
                      'OFFICIAL PAYMENT RECEIPT',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _billRow('Receipt Number', payment.receiptNumber),
                    _billRow('Payment Date', formatDate(payment.paymentDate)),
                    _billRow('Customer Name', payment.customerName),
                    _billRow(
                        'Payment Mode', paymentModeLabel(payment.paymentMode)),
                    _billRow(
                      'Transaction Ref',
                      payment.transactionReference.isEmpty
                          ? 'N/A'
                          : payment.transactionReference,
                    ),
                    _billRow(
                      'Subscription Period',
                      '${formatDate(payment.subscriptionStart)} to ${formatDate(payment.subscriptionExpiry)}',
                    ),
                    const Divider(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Amount Paid',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '₹${payment.amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Generated by Padmashali Matrimony Admin • Contact: ${company.phone}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _billRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class RecordPaymentDialog extends StatefulWidget {
  final String? initialProfileId;

  const RecordPaymentDialog({super.key, this.initialProfileId});

  @override
  State<RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<RecordPaymentDialog> {
  late String _selectedProfileId;
  final _amountCtrl = TextEditingController(text: '2500');
  final _partialAmountCtrl = TextEditingController(text: '1500');
  final _pendingAmountCtrl = TextEditingController(text: '1000');
  final _txCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  PaymentMode _mode = PaymentMode.upi;
  PaymentStatus _status = PaymentStatus.paid;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime(
    DateTime.now().year + 1,
    DateTime.now().month,
    DateTime.now().day,
  );

  @override
  void initState() {
    super.initState();
    final profiles = DemoStore.instance.profiles;
    _selectedProfileId = widget.initialProfileId ??
        (profiles.isNotEmpty ? profiles.first.id : '');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _partialAmountCtrl.dispose();
    _pendingAmountCtrl.dispose();
    _txCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AlertDialog(
      title: const Text('Record Payment / Renewal'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedProfileId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Profile'),
                items: store.profiles
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(p.fullName),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedProfileId = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _amountCtrl,
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<PaymentMode>(
                initialValue: _mode,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Payment Mode'),
                items: PaymentMode.values
                    .map((m) => DropdownMenuItem(
                          value: m,
                          child: Text(paymentModeLabel(m)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _mode = v);
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _startDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Starting Date',
                          suffixIcon:
                              Icon(Icons.calendar_today_rounded, size: 16),
                        ),
                        child: Text(formatDate(_startDate)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _endDate.isBefore(_startDate)
                              ? _startDate
                              : _endDate,
                          firstDate: _startDate,
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _endDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Ending Date',
                          suffixIcon:
                              Icon(Icons.calendar_today_rounded, size: 16),
                        ),
                        child: Text(formatDate(_endDate)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<PaymentStatus>(
                initialValue: _status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Payment Status'),
                items: const [
                  DropdownMenuItem(
                      value: PaymentStatus.paid, child: Text('Paid')),
                  DropdownMenuItem(
                      value: PaymentStatus.partial, child: Text('Partial')),
                  DropdownMenuItem(
                      value: PaymentStatus.unpaid, child: Text('Unpaid')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),
              if (_status == PaymentStatus.partial) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _partialAmountCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Partial Amount (₹)'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _pendingAmountCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Pending Amount (₹)'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _txCtrl,
                decoration: const InputDecoration(
                    labelText: 'Transaction Reference (Optional)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _remarksCtrl,
                decoration:
                    const InputDecoration(labelText: 'Admin Remarks (Optional)'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            final p = store.getProfileById(_selectedProfileId);
            if (p == null) return;
            final now = DateTime.now();
            final isPartial = _status == PaymentStatus.partial;
            final amt = isPartial
                ? (double.tryParse(_partialAmountCtrl.text.trim()) ?? 0)
                : (double.tryParse(_amountCtrl.text.trim()) ?? 2500);
            final pendingText = _pendingAmountCtrl.text.trim();
            final baseRemarks = _remarksCtrl.text.trim();
            final remarks = isPartial && pendingText.isNotEmpty
                ? (baseRemarks.isEmpty
                    ? 'Pending: ₹$pendingText'
                    : '$baseRemarks • Pending: ₹$pendingText')
                : baseRemarks;
            final subDays =
                _endDate.difference(_startDate).inDays.clamp(1, 3650);
            try {
              await store.recordPaymentRemote(
                profile: p,
                amount: amt,
                paymentDate: now,
                paymentMode: _mode,
                transactionReference: _txCtrl.text.trim(),
                status: _status,
                subscriptionDays: subDays,
                adminRemarks: remarks,
              );
              if (!context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content:
                        Text('Payment saved and digital receipt is ready.')),
              );
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to record payment: $e')),
                );
              }
            }
          },
          child: const Text('Save Payment'),
        ),
      ],
    );
  }
}
