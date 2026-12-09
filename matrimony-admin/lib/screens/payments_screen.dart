import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  final _searchController = TextEditingController();
  int _selectedTabIndex = 0;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  PaymentStatus? get _activeStatus {
    if (_query.trim().isNotEmpty) return null;
    switch (_selectedTabIndex) {
      case 0:
        return PaymentStatus.paid;
      case 1:
        return PaymentStatus.unpaid;
      case 2:
        return PaymentStatus.partial;
      default:
        return PaymentStatus.paid;
    }
  }

  String _summaryCaption() {
    if (_query.trim().isNotEmpty) return tr('Matching payments shown');
    switch (_selectedTabIndex) {
      case 0:
        return tr('Paid payments shown');
      case 1:
        return tr('Unpaid payments shown');
      case 2:
        return tr('Partial payments shown');
      default:
        return tr('Paid payments shown');
    }
  }

  String _formatInr(double amount) {
    final whole = amount.round().toString();
    if (whole.length <= 3) return '₹$whole';
    final last3 = whole.substring(whole.length - 3);
    var rest = whole.substring(0, whole.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '₹${parts.join(',')},$last3';
  }

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  String _dateGroupLabel(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(d.year, d.month, d.day);
    final dayMonth = '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]}';
    if (target == today) return '${tr('Today')}, $dayMonth';
    if (target == yesterday) return '${tr('Yesterday')}, $dayMonth';
    return '$dayMonth ${d.year}';
  }

  String _shortDate(DateTime d) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    final isSearching = _query.trim().isNotEmpty;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final statusFilter = _activeStatus;
        final filtered = store.payments.where((p) {
          if (statusFilter != null && p.status != statusFilter) return false;
          if (isSearching) {
            final q = _query.toLowerCase();
            return p.customerName.toLowerCase().contains(q) ||
                p.receiptNumber.toLowerCase().contains(q);
          }
          return true;
        }).toList()
          ..sort((a, b) => b.paymentDate.compareTo(a.paymentDate));

        final totalShown = filtered.fold<double>(0, (sum, p) => sum + p.amount);

        // Group payments by date label while preserving descending order
        final grouped = <String, List<PaymentRecord>>{};
        for (final p in filtered) {
          final label = _dateGroupLabel(p.paymentDate);
          grouped.putIfAbsent(label, () => []).add(p);
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF8FBFE),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => const RecordPaymentDialog(),
              );
            },
            backgroundColor: const Color(0xFF0277BD),
            foregroundColor: Colors.white,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(
              tr('Add payment'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: Column(
            children: [
              // Sky-blue Summary Header + Overlapping Search Pill
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 44),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFBEE7FB),
                          Color(0xFFD6F0FD),
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _summaryCaption(),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF0C4A6E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              _formatInr(totalShown),
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0C4A6E),
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              '${filtered.length} ${tr('receipts')}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0369A1),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: -24,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: tr('Search name or receipt no.'),
                          hintStyle: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: Color(0xFF475569),
                          ),
                          suffixIcon: isSearching
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: Color(0xFF0284C7),
                              width: 1.2,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),

              // Segmented Pill Tabs
              if (!isSearching)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF5FD),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _segmentTab(0, tr('Paid')),
                        _segmentTab(1, tr('Unpaid')),
                        _segmentTab(2, tr('Partial')),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 12),

              // Date-Grouped Payment Cards
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          tr('No payments in this category.'),
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => store.loadAllFromBackend(),
                        child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: grouped.length,
                        itemBuilder: (context, groupIndex) {
                          final entry = grouped.entries.elementAt(groupIndex);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(4, 8, 4, 8),
                                child: Text(
                                  entry.key,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE2EEF8),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF0284C7)
                                          .withValues(alpha: 0.04),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    for (int i = 0;
                                        i < entry.value.length;
                                        i++) ...[
                                      _paymentTile(context, entry.value[i]),
                                      if (i < entry.value.length - 1)
                                        const Divider(
                                          height: 1,
                                          indent: 72,
                                          endIndent: 16,
                                          color: Color(0xFFF1F5F9),
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                          );
                        },
                      ),
                    ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _segmentTab(int index, String label) {
    final selected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF0277BD) : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFF0277BD),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paymentTile(BuildContext context, PaymentRecord pay) {
    final isPaid = pay.status == PaymentStatus.paid;
    final isPartial = pay.status == PaymentStatus.partial;
    final statusColor = isPaid
        ? const Color(0xFF15803D)
        : (isPartial ? const Color(0xFFB45309) : const Color(0xFFB91C1C));
    final statusIcon = isPaid
        ? Icons.check_rounded
        : (isPartial ? Icons.timelapse_rounded : Icons.error_outline_rounded);
    final statusLabel = isPaid
        ? tr('Paid')
        : (isPartial ? tr('Partial') : tr('Unpaid'));

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PaymentDetailScreen(paymentId: pay.id),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: const Color(0xFFE0F2FE),
              child: Text(
                _initials(pay.customerName),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0277BD),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pay.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    pay.receiptNumber,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$statusLabel · ${tr('Valid till')} ${_shortDate(pay.subscriptionExpiry)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatInr(pay.amount),
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    paymentModeLabel(pay.paymentMode),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0277BD),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PaymentDetailScreen extends StatefulWidget {
  final String paymentId;

  const PaymentDetailScreen({super.key, required this.paymentId});

  @override
  State<PaymentDetailScreen> createState() => _PaymentDetailScreenState();
}

class _PaymentDetailScreenState extends State<PaymentDetailScreen> {
  bool _generatingBill = false;

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final idx = store.payments.indexWhere((p) => p.id == widget.paymentId);
        if (idx == -1) {
          return Scaffold(
            appBar: AppBar(title: Text(tr('Payment Details'))),
            body: Center(child: Text(tr('Payment not found.'))),
          );
        }
        final pay = store.payments[idx];
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Payment Details')),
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
                  if (!pay.billGenerated)
                    SizedBox(
                      height: 46,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _generatingBill
                            ? null
                            : () async {
                                setState(() => _generatingBill = true);
                                try {
                                  await store.generateBillRemote(pay);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(tr(
                                            'Digital bill generated! User can now download it.')),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Error: $e')),
                                    );
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => _generatingBill = false);
                                  }
                                }
                              },
                        icon: _generatingBill
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.verified_outlined, size: 18),
                        label: Text(
                          _generatingBill
                              ? tr('Generating Digital Bill...')
                              : tr('Generate Digital Bill'),
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.success,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tr('Digital Bill Generated • Download enabled for user'),
                              style: const TextStyle(
                                color: AppColors.success,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      DigitalBillScreen(payment: pay),
                                ),
                              );
                            },
                            icon: const Icon(Icons.picture_as_pdf_outlined,
                                size: 17),
                            label: Text(
                              tr('Digital Bill'),
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => _showEditBillDialog(context, pay),
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: Text(
                              tr('Edit Bill'),
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: IconButton(
                          style: IconButton.styleFrom(
                            shape: const CircleBorder(),
                            side: BorderSide(
                              color: Colors.red.withValues(alpha: 0.3),
                            ),
                          ),
                          onPressed: () => _confirmDeletePayment(context, pay),
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 20),
                          tooltip: tr('Delete Payment'),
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

  void _confirmDeletePayment(BuildContext context, PaymentRecord pay) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(tr('Delete Payment')),
        content: Text(
          trArgs('Are you sure you want to delete payment {receipt}?', {
            'receipt': pay.receiptNumber,
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(dialogCtx).pop();
              try {
                await runWithSkyBlurLoader(
                  context: context,
                  message: tr('Deleting payment...\nPlease wait'),
                  task: () => DemoStore.instance.deletePaymentRemote(pay.id),
                );
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
                return;
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(tr('Payment deleted.'))),
                );
                Navigator.of(context).pop();
              }
            },
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
  }

  void _showEditBillDialog(BuildContext context, PaymentRecord pay) {
    var status = pay.status;
    var saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${tr('Edit Bill')} • ${pay.receiptNumber}'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<PaymentStatus>(
                  initialValue: status,
                  decoration: InputDecoration(labelText: tr('Payment Status')),
                  items: [
                    DropdownMenuItem(
                        value: PaymentStatus.paid, child: Text(tr('Paid'))),
                    DropdownMenuItem(
                        value: PaymentStatus.unpaid, child: Text(tr('Unpaid'))),
                    DropdownMenuItem(
                        value: PaymentStatus.partial, child: Text(tr('Partial'))),
                    DropdownMenuItem(
                        value: PaymentStatus.refunded, child: Text(tr('Refunded'))),
                  ],
                  onChanged: saving
                      ? null
                      : (v) {
                          if (v != null) setLocal(() => status = v);
                        },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: Text(tr('Cancel')),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setLocal(() => saving = true);
                      try {
                        await DemoStore.instance
                            .updatePaymentStatusRemote(pay.id, status);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(tr('Bill status updated.'))),
                          );
                        }
                      } catch (e) {
                        setLocal(() => saving = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to update: $e')),
                          );
                        }
                      }
                    },
              child: Text(saving ? tr('Saving...') : tr('Save')),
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

  static const _maroon = Color(0xFF7C1D3A);

  bool _hasSignature(CompanyDetailsData company) =>
      company.digitalSignatureUrl.trim().isNotEmpty;

  void _showMissingSignatureDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.draw_outlined, color: AppColors.warning),
            const SizedBox(width: 8),
            Text(tr('Digital Signature Required')),
          ],
        ),
        content: Text(
          tr('Please upload your digital signature image before generating or downloading a digital bill:\n\n'
              '1. Open Settings from the Admin navigation.\n'
              '2. Under App Configuration, find Digital Signature.\n'
              '3. Click Upload and select your signature image.\n'
              '4. Return here to generate or download the digital bill.'),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('OK, Got It')),
          ),
        ],
      ),
    );
  }

  String _amountInWords(double amount) {
    final rupees = amount.round();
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
    return AnimatedBuilder(
      animation: DemoStore.instance,
      builder: (context, _) {
        final payment = DemoStore.instance.payments.firstWhere(
          (p) => p.id == this.payment.id,
          orElse: () => this.payment,
        );
        final company = DemoStore.instance.companyDetails;
    final hasSig = _hasSignature(company);
    final amountStr = '₹${payment.amount.toStringAsFixed(2)}';
    final periodStr =
        '${formatDate(payment.subscriptionStart)} to ${formatDate(payment.subscriptionExpiry)}';
    final txRef = payment.transactionReference.isEmpty
        ? 'N/A'
        : payment.transactionReference;
    final todayStr = formatDate(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text('Digital Bill • ${payment.receiptNumber}'),
        actions: [
          IconButton(
            tooltip: 'Download PDF',
            icon: const Icon(Icons.download_rounded),
            onPressed: () async {
              if (!hasSig) {
                _showMissingSignatureDialog(context);
                return;
              }
              final receiptId = int.tryParse(payment.id);
              if (receiptId == null) return;
              try {
                final bytes =
                    await ApiClient.instance.downloadReceiptPdf(receiptId);
                final savedPath = await FilePicker.saveFile(
                  dialogTitle: 'Save Receipt PDF',
                  fileName: '${payment.receiptNumber}.pdf',
                  bytes: bytes,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        savedPath != null
                            ? 'Receipt saved to $savedPath'
                            : 'Downloaded ${payment.receiptNumber}.pdf (${bytes.length} bytes).',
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
            onPressed: () async {
              if (!hasSig) {
                _showMissingSignatureDialog(context);
                return;
              }
              final memberProfile =
                  DemoStore.instance.getProfileById(payment.profileId);
              final memberLocation = memberProfile?.displayLocation ?? '';
              final receiptText =
                  'PAYMENT RECEIPT\n'
                  'Padmashali Matrimony\n'
                  'Receipt No: ${payment.receiptNumber}\n'
                  'Member Profile: ${memberProfile?.fullName ?? payment.customerName}'
                  '${memberLocation.isNotEmpty ? ' ($memberLocation)' : ''}\n'
                  'Profile Code: ${payment.profileId}\n'
                  'Amount: $amountStr\n'
                  'Payment Date: ${formatDate(payment.paymentDate)}\n'
                  'Mode: ${paymentModeLabel(payment.paymentMode)}\n'
                  'Period: $periodStr';
              await Clipboard.setData(ClipboardData(text: receiptText));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'Receipt details copied to clipboard. You can paste and share them.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!hasSig) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.warning_amber_rounded,
                                color: Color(0xFFB45309), size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tr('Digital Signature Not Uploaded'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'To generate/download this digital bill:\n'
                          '1. Go to Settings → App Configuration → Digital Signature.\n'
                          '2. Click Upload and select your signature image.\n'
                          '3. Return here to download or share the bill.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF78350F),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Card(
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: 6, color: _maroon),
                      Padding(
                        padding: EdgeInsets.all(
                          MediaQuery.of(context).size.width < 440 ? 16 : 24,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isCompact = constraints.maxWidth < 460;
                            final memberProfile =
                                DemoStore.instance.getProfileById(
                                    payment.profileId);
                            final memberLoc =
                                memberProfile?.displayLocation ?? '';
                            final memberBox = Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'BILLED TO (MEMBER)',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: _maroon,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    memberProfile?.fullName ??
                                        payment.customerName,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    memberLoc.isNotEmpty
                                        ? '${payment.profileId} • $memberLoc'
                                        : payment.profileId,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                            final receivedBox = Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'ISSUED BY',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: _maroon,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    company.companyName.isNotEmpty
                                        ? company.companyName
                                        : 'Padmashali Matrimony',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    company.address.isNotEmpty
                                        ? company.address
                                        : 'Solapur',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Header
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Padmashali Matrimony',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: _maroon,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Trusted matchmaking for the community',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                          Text(
                                            'Contact: ${company.phone.isNotEmpty ? company.phone : '9028724449'}',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          const Text(
                                            'PAYMENT RECEIPT',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 0.8,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            payment.receiptNumber,
                                            textAlign: TextAlign.end,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(
                                    height: 26, color: AppColors.border),

                                // Two Boxes (side-by-side on wide, stacked on compact)
                                if (isCompact) ...[
                                  memberBox,
                                  const SizedBox(height: 10),
                                  receivedBox,
                                ] else
                                  IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(child: memberBox),
                                        const SizedBox(width: 12),
                                        Expanded(child: receivedBox),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 18),

                                // Description / Amount Table Header
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  color: AppColors.background,
                                  child: const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'DESCRIPTION',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.6,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        'AMOUNT',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.6,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 14),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Matrimony Premium Subscription',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              'Period: $periodStr',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        amountStr,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(
                                    height: 1, color: AppColors.border),
                                const SizedBox(height: 14),

                                // Metadata Grid (responsive)
                                if (isCompact) ...[
                                  _billRow('Payment Date',
                                      formatDate(payment.paymentDate)),
                                  _billRow(
                                      'Payment Mode',
                                      paymentModeLabel(payment.paymentMode)),
                                  _billRow('Transaction Ref', txRef),
                                  _billRow('Valid Until',
                                      formatDate(payment.subscriptionExpiry)),
                                ] else ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _billRow('Payment Date',
                                            formatDate(payment.paymentDate)),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        child: _billRow(
                                            'Payment Mode',
                                            paymentModeLabel(
                                                payment.paymentMode)),
                                      ),
                                    ],
                                  ),
                                  const Divider(
                                      height: 14, color: AppColors.border),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _billRow(
                                            'Transaction Ref', txRef),
                                      ),
                                      const SizedBox(width: 24),
                                      Expanded(
                                        child: _billRow(
                                            'Valid Until',
                                            formatDate(
                                                payment.subscriptionExpiry)),
                                      ),
                                    ],
                                  ),
                                ],
                            const SizedBox(height: 14),

                            // Amount in words
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Amount in words',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _amountInWords(payment.amount),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            _billRow(
                              payment.status == PaymentStatus.partial
                                  ? 'Amount Paid'
                                  : 'Subtotal',
                              amountStr,
                            ),
                            _billRow('Discount', '₹0.00'),
                            if (payment.status == PaymentStatus.partial) ...[
                              () {
                                final match = RegExp(
                                        r'Pending:\s*(?:₹|Rs\.?\s*)?([0-9]+(?:\.[0-9]+)?)',
                                        caseSensitive: false)
                                    .firstMatch(payment.adminRemarks);
                                final rem = match != null
                                    ? double.tryParse(match.group(1) ?? '')
                                    : null;
                                return _billRow(
                                  'Remaining Amount',
                                  rem != null
                                      ? '₹${rem.toStringAsFixed(2)}'
                                      : 'N/A',
                                );
                              }(),
                            ],
                            const SizedBox(height: 10),

                            // TOTAL PAID Maroon Bar
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: _maroon,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'TOTAL PAID',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    amountStr,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),

                            // QR Code (left) + Digital Signature Block (right)
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              spacing: 16,
                              runSpacing: 16,
                              children: [
                                Column(
                                  children: [
                                    QrImageView(
                                      data:
                                          'Receipt No: ${payment.receiptNumber}\n'
                                          'Amount Paid: $amountStr\n'
                                          'Date: ${formatDate(payment.paymentDate)}\n'
                                          'Time: ${TimeOfDay.fromDateTime(payment.paymentDate).format(context)}\n'
                                          'Receiver: Padmashali Matrimony (${company.companyName.isNotEmpty ? company.companyName : 'Venkatesh Narayan Donta'})\n'
                                          'Paid By: ${payment.customerName}\n'
                                          'Status: ${payment.status.name.toUpperCase()}',
                                      size: 80,
                                      padding: EdgeInsets.zero,
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Scan to verify',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 170),
                                  child: Column(
                                    children: [
                                      if (hasSig &&
                                          company.digitalSignatureUrl
                                              .startsWith('http'))
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 4),
                                          child: Image.network(
                                            company.digitalSignatureUrl,
                                            height: 46,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, _, _) =>
                                                const SizedBox(height: 36),
                                          ),
                                        )
                                      else if (hasSig &&
                                          company.digitalSignatureUrl
                                              .startsWith('data:'))
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 4),
                                          child: Image.memory(
                                            base64Decode(company
                                                .digitalSignatureUrl
                                                .split(';base64,')
                                                .last),
                                            height: 46,
                                            fit: BoxFit.contain,
                                          ),
                                        )
                                      else
                                        const SizedBox(height: 36),
                                      Container(
                                        height: 1,
                                        color: AppColors.textPrimary,
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Authorized Signatory',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const Text(
                                        'Padmashali Matrimony',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 28, color: AppColors.border),

                            // Footer
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                const Text(
                                  'Generated by Padmashali Matrimony Admin',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  'Generated on: $todayStr',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'This is a computer-generated receipt and does not require a signature. Fees once paid are non-refundable.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed:
                                        payment.status == PaymentStatus.paid
                                            ? null
                                            : () => _confirmAndUpdateStatus(
                                                context,
                                                payment,
                                                PaymentStatus.paid),
                                    icon: const Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 18),
                                    label: Text(
                                      tr('Mark Paid'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed:
                                        payment.status == PaymentStatus.unpaid
                                            ? null
                                            : () => _confirmAndUpdateStatus(
                                                context,
                                                payment,
                                                PaymentStatus.unpaid),
                                    icon: const Icon(Icons.pending_outlined,
                                        size: 18),
                                    label: Text(
                                      tr('Mark Unpaid'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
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
    );
      },
    );
  }

  Future<void> _confirmAndUpdateStatus(
    BuildContext context,
    PaymentRecord payment,
    PaymentStatus nextStatus,
  ) async {
    final label = nextStatus == PaymentStatus.paid ? 'Paid' : 'Unpaid';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Confirm Payment Change')),
        content: Text(
          trArgs('Change payment status for {receipt} ({name}) to {status}?', {
            'receipt': payment.receiptNumber,
            'name': payment.customerName,
            'status': tr(label),
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('${tr('Confirm')} (${tr(label)})'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await DemoStore.instance.updatePaymentStatusRemote(payment.id, nextStatus);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(trArgs('Payment status updated to {status}.',
                  {'status': tr(label)}))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Failed to update status')}: $e')),
        );
      }
    }
  }

  Widget _billRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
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
  bool _saving = false;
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
    final initial = widget.initialProfileId;
    if (initial != null && profiles.any((p) => p.id == initial)) {
      _selectedProfileId = initial;
    } else {
      _selectedProfileId = profiles.isNotEmpty ? profiles.first.id : '';
    }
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
      title: Text(tr('Record Payment / Renewal')),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (store.profiles.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    tr('No profiles available. Create a profile first.'),
                    style: const TextStyle(color: AppColors.danger),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: store.profiles
                          .any((p) => p.id == _selectedProfileId)
                      ? _selectedProfileId
                      : store.profiles.first.id,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: tr('Profile')),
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
                decoration: InputDecoration(labelText: tr('Amount (₹)')),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<PaymentMode>(
                initialValue: _mode,
                isExpanded: true,
                decoration: InputDecoration(labelText: tr('Payment Mode')),
                items: PaymentMode.values
                    .map((m) => DropdownMenuItem(
                          value: m,
                          child: Text(tr(paymentModeLabel(m))),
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
                        decoration: InputDecoration(
                          labelText: tr('Starting Date'),
                          suffixIcon:
                              const Icon(Icons.calendar_today_rounded, size: 16),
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
                        decoration: InputDecoration(
                          labelText: tr('Ending Date'),
                          suffixIcon:
                              const Icon(Icons.calendar_today_rounded, size: 16),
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
                decoration: InputDecoration(labelText: tr('Payment Status')),
                items: [
                  DropdownMenuItem(
                      value: PaymentStatus.paid, child: Text(tr('Paid'))),
                  DropdownMenuItem(
                      value: PaymentStatus.partial, child: Text(tr('Partial'))),
                  DropdownMenuItem(
                      value: PaymentStatus.unpaid, child: Text(tr('Unpaid'))),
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
                        decoration: InputDecoration(
                            labelText: tr('Partial Amount (₹)')),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _pendingAmountCtrl,
                        decoration: InputDecoration(
                            labelText: tr('Pending Amount (₹)')),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _txCtrl,
                decoration: InputDecoration(
                    labelText: tr('Transaction Reference (Optional)')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _remarksCtrl,
                decoration:
                    InputDecoration(labelText: tr('Admin Remarks (Optional)')),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        ElevatedButton(
          onPressed: (store.profiles.isEmpty || _saving)
              ? null
              : () async {
            final p = store.getProfileById(_selectedProfileId);
            if (p == null) return;
            final now = DateTime.now();
            final isPartial = _status == PaymentStatus.partial;
            final rawAmtText = isPartial
                ? _partialAmountCtrl.text.trim()
                : _amountCtrl.text.trim();
            final amt = double.tryParse(rawAmtText);
            if (amt == null || amt < 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(tr('Please enter a valid amount (0 or more).')),
                ),
              );
              return;
            }
            if (!_endDate.isAfter(_startDate)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(tr('Expiry date must be after start date.')),
                ),
              );
              return;
            }
            final pendingText = _pendingAmountCtrl.text.trim();
            final baseRemarks = _remarksCtrl.text.trim();
            final remarks = isPartial && pendingText.isNotEmpty
                ? (baseRemarks.isEmpty
                    ? 'Pending: ₹$pendingText'
                    : '$baseRemarks • Pending: ₹$pendingText')
                : baseRemarks;
            final subDays =
                _endDate.difference(_startDate).inDays.clamp(1, 3650);
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(tr('Confirm Payment')),
                content: Text(
                  trArgs('Save payment of ₹{amount} ({status}) for {name}?', {
                    'amount': amt.toStringAsFixed(0),
                    'status': _status.name.toUpperCase(),
                    'name': p.fullName,
                  }),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(tr('Cancel')),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(tr('Confirm & Save')),
                  ),
                ],
              ),
            );
            if (confirmed != true || !context.mounted) return;
            setState(() => _saving = true);
            try {
              await runWithSkyBlurLoader(
                context: context,
                message: tr('Saving payment...\nPlease wait'),
                task: () => store.recordPaymentRemote(
                  profile: p,
                  amount: amt,
                  paymentDate: now,
                  paymentMode: _mode,
                  transactionReference: _txCtrl.text.trim(),
                  status: _status,
                  subscriptionDays: subDays,
                  adminRemarks: remarks,
                ),
              );
              if (!mounted) return;
              Navigator.of(context).pop(true);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(
                        tr('Payment saved and digital receipt is ready.'))),
              );
            } catch (e) {
              if (mounted) {
                setState(() => _saving = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text('${tr('Failed to record payment')}: $e')),
                );
              }
            }
          },
          child: Text(tr('Save Payment')),
        ),
      ],
    );
  }
}
