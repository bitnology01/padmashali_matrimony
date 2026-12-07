import 'dart:typed_data';

import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'payments_screen.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen>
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
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: tr('Search by Name or Mobile...'),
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
              if (!isSearching)
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  indicatorColor: AppColors.primary,
                  tabs: const [
                    Tab(text: 'Active'),
                    Tab(text: 'Expiring Soon'),
                    Tab(text: 'Expired'),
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
                return _buildList(store, null);
              }
              return TabBarView(
                controller: _tabController,
                children: [
                  _buildList(store, SubscriptionStatus.active),
                  _buildList(store, SubscriptionStatus.expiringSoon),
                  _buildList(store, SubscriptionStatus.expired),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildList(DemoStore store, SubscriptionStatus? statusFilter) {
    final items = store.profiles.where((p) {
      if (store.paymentsForProfile(p.id).isEmpty) {
        return false;
      }
      if (statusFilter != null &&
          p.effectiveSubscriptionStatus != statusFilter) {
        return false;
      }
      if (_query.trim().isNotEmpty) {
        final q = _query.toLowerCase();
        return p.fullName.toLowerCase().contains(q) ||
            p.contactNumber.toLowerCase().contains(q) ||
            p.username.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    if (items.isEmpty) {
      return Center(
        child: Text(
          tr('No subscriptions in this category.'),
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final p = items[index];
        final effectiveStatus = p.effectiveSubscriptionStatus;
        final daysLeft = p.daysRemaining;
        final daysLabel = daysLeft == 0
            ? tr('Expires today')
            : daysLeft == 1
                ? tr('1 day left')
                : trArgs('{days} days left', {'days': '$daysLeft'});
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: p.primaryImageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                p.primaryImageUrl!,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                                errorBuilder: (_, __, ___) => Icon(
                                  p.gender == ProfileGender.bride
                                      ? Icons.person_3_rounded
                                      : Icons.person_rounded,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                              ),
                            )
                          : p.avatarAsset != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.asset(
                                    p.avatarAsset!,
                                    fit: BoxFit.cover,
                                    alignment: Alignment.topCenter,
                                  ),
                                )
                              : Icon(
                                  p.gender == ProfileGender.bride
                                      ? Icons.person_3_rounded
                                      : Icons.person_rounded,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 8,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${tr('Start')}: ${formatDate(p.subscriptionStart)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${tr('Expiry')}: ${formatDate(p.subscriptionExpiry)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (effectiveStatus ==
                                SubscriptionStatus.expiringSoon) ...[
                              const SizedBox(height: 6),
                              StatusBadge(
                                label: daysLabel,
                                color: AppColors.warning,
                                backgroundColor: AppColors.warningBg,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (effectiveStatus != SubscriptionStatus.active) ...[
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) =>
                                  RecordPaymentDialog(initialProfileId: p.id),
                            );
                          },
                          child: Text(tr('Renew')),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTimeRange? _selectedRange;
  String _profileFilter = 'All';

  String get _rangeLabel {
    if (_selectedRange == null) return 'All Dates';
    final s = _selectedRange!.start;
    final e = _selectedRange!.end;
    return '${s.day.toString().padLeft(2, '0')}/${s.month.toString().padLeft(2, '0')} - ${e.day.toString().padLeft(2, '0')}/${e.month.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _selectedRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 30)),
            end: now,
          ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              primaryContainer: AppColors.primaryContainer,
              onPrimaryContainer: Color(0xFF0C4A6E),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _selectedRange = picked);
    }
  }

  bool _inSelectedRange(DateTime date) {
    if (_selectedRange == null) return true;
    final d = DateTime(date.year, date.month, date.day);
    final start = DateTime(_selectedRange!.start.year,
        _selectedRange!.start.month, _selectedRange!.start.day);
    final end = DateTime(_selectedRange!.end.year, _selectedRange!.end.month,
        _selectedRange!.end.day);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  String _reportTimestamp() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${now.year}-${two(now.month)}-${two(now.day)}_${two(now.hour)}-${two(now.minute)}-${two(now.second)}';
  }

  Future<void> _exportProfilesExcel(
    BuildContext context,
    DemoStore store,
    String filter,
  ) async {
    final stamp = _reportTimestamp();
    final List<Profile> list;
    final String fileName;
    if (filter == 'Bride') {
      list = store.brides;
      fileName = 'bride_profiles_report_$stamp.xlsx';
    } else if (filter == 'Groom') {
      list = store.grooms;
      fileName = 'groom_profiles_report_$stamp.xlsx';
    } else {
      list = store.profiles;
      fileName = 'all_profiles_report_$stamp.xlsx';
    }

    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No $filter profiles available to export.')),
      );
      return;
    }

    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];

    final headers = [
      'Profile ID',
      'Gender',
      'Username',
      'Full Name',
      'Date of Birth',
      'Age',
      'Height',
      'Weight',
      'Marital Status',
      'Mother Tongue',
      'Known Languages',
      'Religion',
      'Caste',
      'Gotra',
      'Time of Birth',
      'Place of Birth',
      'Rashi',
      'Nakshatra',
      'Pada',
      'Manglik',
      'Graha Details',
      'Qualification',
      'College / Institution',
      'Education Field',
      'Occupation',
      'Company / Employer',
      'Work Location',
      'Annual Income',
      'Father',
      'Father Age',
      'Mother',
      'Mother Age',
      'Brothers',
      'Brother Details',
      'Sisters',
      'Sister Details',
      'Native Place',
      'Family Type & Location',
      'Diet',
      'Smoking',
      'Drinking',
      'Hobbies',
      'City',
      'State',
      'Country',
      'Willing to Relocate',
      'Mobile Number',
      'WhatsApp Number',
      'Email',
      'Full Address',
      'Account Status',
      'Subscription Status',
      'Subscription Start',
      'Subscription Expiry',
      'Created At',
    ];
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

    for (final p in list) {
      sheet.appendRow([
        TextCellValue(p.id),
        TextCellValue(p.gender == ProfileGender.bride ? 'Bride' : 'Groom'),
        TextCellValue(p.username),
        TextCellValue(p.fullName),
        TextCellValue(formatDate(p.dateOfBirth)),
        IntCellValue(p.age),
        TextCellValue(p.height),
        TextCellValue(p.weight),
        TextCellValue(p.maritalStatus),
        TextCellValue(p.motherTongue),
        TextCellValue(p.knownLanguages),
        TextCellValue(p.religion),
        TextCellValue(p.caste),
        TextCellValue(p.gotra),
        TextCellValue(p.timeOfBirth),
        TextCellValue(p.placeOfBirth),
        TextCellValue(p.rashi),
        TextCellValue(p.nakshatra),
        TextCellValue(p.pada),
        TextCellValue(p.manglik),
        TextCellValue(p.grahaDetails),
        TextCellValue(p.qualification),
        TextCellValue(p.institution),
        TextCellValue(p.educationField),
        TextCellValue(p.occupation),
        TextCellValue(p.employerOrBusiness),
        TextCellValue(p.workLocation),
        TextCellValue(p.annualIncome),
        TextCellValue(p.fatherNameAndOccupation),
        TextCellValue(p.fatherAge),
        TextCellValue(p.motherNameAndOccupation),
        TextCellValue(p.motherAge),
        TextCellValue(p.brothers),
        TextCellValue(p.brotherDetails),
        TextCellValue(p.sisters),
        TextCellValue(p.sisterDetails),
        TextCellValue(p.nativePlace),
        TextCellValue(p.familyTypeAndLocation),
        TextCellValue(p.diet),
        TextCellValue(p.smoking),
        TextCellValue(p.drinking),
        TextCellValue(p.hobbies),
        TextCellValue(p.city),
        TextCellValue(p.state),
        TextCellValue(p.country),
        TextCellValue(p.willingToRelocate),
        TextCellValue(p.contactNumber),
        TextCellValue(p.whatsappNumber),
        TextCellValue(p.email),
        TextCellValue(p.addressLine),
        TextCellValue(p.accountStatus.name.toUpperCase()),
        TextCellValue(p.subscriptionStatus.name.toUpperCase()),
        TextCellValue(formatDate(p.subscriptionStart)),
        TextCellValue(formatDate(p.subscriptionExpiry)),
        TextCellValue(formatDate(p.createdAt)),
      ]);
    }

    final encoded = excel.encode();
    if (encoded == null) return;
    final savedPath = await FilePicker.saveFile(
      dialogTitle: tr('Save Profiles Excel Report'),
      fileName: fileName,
      bytes: Uint8List.fromList(encoded),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? trArgs('Saved {file} to {path}',
                    {'file': fileName, 'path': '$savedPath'})
                : trArgs('Exported {count} profile(s) to {file}.',
                    {'count': '${list.length}', 'file': fileName}),
          ),
        ),
      );
    }
  }

  Future<void> _exportPaymentsExcel(
    BuildContext context,
    DemoStore store,
  ) async {
    final payments = store.payments;
    if (payments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('No payment records available to export.'))),
      );
      return;
    }

    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];

    final headers = [
      'Receipt Number',
      'Profile ID',
      'Customer Name',
      'Amount (INR)',
      'Payment Date',
      'Payment Mode',
      'Transaction Reference',
      'Status',
      'Subscription Start',
      'Subscription Expiry',
    ];
    sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

    for (final pay in payments) {
      sheet.appendRow([
        TextCellValue(pay.receiptNumber),
        TextCellValue(pay.profileId),
        TextCellValue(pay.customerName),
        DoubleCellValue(pay.amount),
        TextCellValue(formatDate(pay.paymentDate)),
        TextCellValue(paymentModeLabel(pay.paymentMode)),
        TextCellValue(
            pay.transactionReference.isEmpty ? 'N/A' : pay.transactionReference),
        TextCellValue(pay.status.name.toUpperCase()),
        TextCellValue(formatDate(pay.subscriptionStart)),
        TextCellValue(formatDate(pay.subscriptionExpiry)),
      ]);
    }

    final encoded = excel.encode();
    if (encoded == null) return;
    final fileName = 'payment_report_${_reportTimestamp()}.xlsx';
    final savedPath = await FilePicker.saveFile(
      dialogTitle: tr('Save Payment Excel Report'),
      fileName: fileName,
      bytes: Uint8List.fromList(encoded),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? trArgs('Saved {file} to {path}',
                    {'file': fileName, 'path': '$savedPath'})
                : trArgs('Exported {count} payment(s) to {file}.',
                    {'count': '${payments.length}', 'file': fileName}),
          ),
        ),
      );
    }
  }

  Future<void> _saveExcelFile(
    BuildContext context, {
    required Excel excel,
    required String dialogTitle,
    required String fileName,
    required String fallbackMessage,
  }) async {
    final encoded = excel.encode();
    if (encoded == null) return;
    final savedPath = await FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: Uint8List.fromList(encoded),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? trArgs('Saved {file} to {path}',
                    {'file': fileName, 'path': '$savedPath'})
                : fallbackMessage,
          ),
        ),
      );
    }
  }

  Future<void> _exportSubscriptionsExcel(
    BuildContext context,
    DemoStore store,
  ) async {
    final profiles = store.profiles;
    if (profiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('No subscription records available to export.'))),
      );
      return;
    }

    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];
    final now = DateTime.now();

    sheet.appendRow([
      TextCellValue('Profile ID'),
      TextCellValue('Full Name'),
      TextCellValue('Gender'),
      TextCellValue('Contact Number'),
      TextCellValue('Account Status'),
      TextCellValue('Subscription Status'),
      TextCellValue('Subscription Start'),
      TextCellValue('Subscription Expiry'),
      TextCellValue('Days Remaining'),
    ]);

    for (final p in profiles) {
      final daysRemaining = p.subscriptionExpiry.difference(now).inDays;
      sheet.appendRow([
        TextCellValue(p.id),
        TextCellValue(p.fullName),
        TextCellValue(p.gender == ProfileGender.bride ? 'Bride' : 'Groom'),
        TextCellValue(p.contactNumber),
        TextCellValue(p.accountStatus.name.toUpperCase()),
        TextCellValue(p.subscriptionStatus.name.toUpperCase()),
        TextCellValue(formatDate(p.subscriptionStart)),
        TextCellValue(formatDate(p.subscriptionExpiry)),
        IntCellValue(daysRemaining < 0 ? 0 : daysRemaining),
      ]);
    }

    final fileName = 'subscription_status_report_${_reportTimestamp()}.xlsx';
    await _saveExcelFile(
      context,
      excel: excel,
      dialogTitle: tr('Save Subscription Status Excel Report'),
      fileName: fileName,
      fallbackMessage: trArgs('Exported {count} subscription(s) to {file}.',
          {'count': '${profiles.length}', 'file': fileName}),
    );
  }

  Future<void> _exportConnectionsExcel(
    BuildContext context,
    DemoStore store,
  ) async {
    final requests = store.requests;
    if (requests.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('No connection records available to export.'))),
      );
      return;
    }

    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];

    sheet.appendRow([
      TextCellValue('Request ID'),
      TextCellValue('Bride ID'),
      TextCellValue('Bride Name'),
      TextCellValue('Groom ID'),
      TextCellValue('Groom Name'),
      TextCellValue('Status'),
      TextCellValue('Request Date'),
      TextCellValue('Response Date'),
      TextCellValue('Flagged Unusual'),
    ]);

    for (final r in requests) {
      sheet.appendRow([
        TextCellValue(r.id),
        TextCellValue(r.brideId),
        TextCellValue(r.brideName),
        TextCellValue(r.groomId),
        TextCellValue(r.groomName),
        TextCellValue(r.status.name.toUpperCase()),
        TextCellValue(formatDateTime(r.requestDate)),
        TextCellValue(
            r.responseDate != null ? formatDateTime(r.responseDate!) : '—'),
        TextCellValue(r.flaggedUnusual ? 'Yes' : 'No'),
      ]);
    }

    final fileName = 'connection_report_${_reportTimestamp()}.xlsx';
    await _saveExcelFile(
      context,
      excel: excel,
      dialogTitle: tr('Save Connection Excel Report'),
      fileName: fileName,
      fallbackMessage: trArgs('Exported {count} connection(s) to {file}.',
          {'count': '${requests.length}', 'file': fileName}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final filteredPayments = store.payments
            .where((p) => _inSelectedRange(p.paymentDate))
            .toList();
        final filteredRequests = store.requests
            .where((r) => _inSelectedRange(r.requestDate))
            .toList();

        final totalRevenue = filteredPayments
            .where((p) => p.status != PaymentStatus.refunded)
            .fold<double>(0, (sum, p) => sum + p.amount);
        final paidCount = filteredPayments
            .where((p) => p.status == PaymentStatus.paid)
            .length;
        final accepted = filteredRequests
            .where((r) => r.status == MatchRequestStatus.accepted)
            .length;
        final pending = filteredRequests
            .where((r) => r.status == MatchRequestStatus.pending)
            .length;
        final rejected = filteredRequests
            .where((r) => r.status == MatchRequestStatus.rejected)
            .length;

        final totalProfiles = store.profiles.length;
        final totalPayments = filteredPayments.length;
        final totalRequests = filteredRequests.length;

        return Column(
          children: [
            // Sky-Blue Header Banner (matching Payments style, no duplicate title)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFBEE7FB),
                    Color(0xFFE0F2FE),
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('Registrations, revenue, matches & Excel exports.'),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF0C4A6E),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Beautiful Calendar Date Range Picker Pill
                      Material(
                        color: Colors.white,
                        elevation: 1,
                        shadowColor: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _pickDateRange(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_month_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                if (_selectedRange != null) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    _rangeLabel,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0C4A6E),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  InkWell(
                                    onTap: () =>
                                        setState(() => _selectedRange = null),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [

                // Top KPI Grid
                Row(
                  children: [
                    Expanded(
                      child: _kpiTile(
                        label: tr('Total Profiles'),
                        value: '$totalProfiles',
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _kpiTile(
                        label: tr('Net Revenue'),
                        value: '₹${totalRevenue.toStringAsFixed(0)}',
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _kpiTile(
                        label: tr('Paid Receipts'),
                        value: '$paidCount',
                        color: const Color(0xFF0284C7),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _kpiTile(
                        label: tr('Accepted Matches'),
                        value: '$accepted',
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1. Export Excel Reports
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withValues(alpha: 0.45),
                          border: const Border(
                            bottom: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr('Download Excel Reports'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tr('Export data as spreadsheets'),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Text(
                                '.xlsx',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              tr('PROFILES TABLE'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _profileFilter,
                              isExpanded: true,
                              decoration: skyInputDecoration(
                                  tr('Select profile filter')),
                              items: [
                                DropdownMenuItem(
                                    value: 'All',
                                    child: Text(tr('All Profiles'))),
                                DropdownMenuItem(
                                    value: 'Bride',
                                    child: Text(tr('Bride Profiles'))),
                                DropdownMenuItem(
                                    value: 'Groom',
                                    child: Text(tr('Groom Profiles'))),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _profileFilter = v);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 46,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _exportProfilesExcel(
                                    context, store, _profileFilter),
                                icon: const Icon(Icons.download_rounded,
                                    size: 18),
                                label: Text(
                                  tr('Download Profiles'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                            const Divider(height: 28, color: AppColors.border),
                            Text(
                              tr('OTHER REPORTS'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _reportDownloadTile(
                              icon: Icons.receipt_long_outlined,
                              title: tr('Payment report'),
                              subtitle: tr('All payments and receipts'),
                              onTap: () => _exportPaymentsExcel(context, store),
                            ),
                            const SizedBox(height: 10),
                            _reportDownloadTile(
                              icon: Icons.desktop_windows_outlined,
                              title: tr('Subscription status report'),
                              subtitle:
                                  tr('Active, expired and pending plans'),
                              onTap: () =>
                                  _exportSubscriptionsExcel(context, store),
                            ),
                            const SizedBox(height: 10),
                            _reportDownloadTile(
                              icon: Icons.share_outlined,
                              title: tr('Connection report'),
                              subtitle: tr('Connections between profiles'),
                              onTap: () =>
                                  _exportConnectionsExcel(context, store),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Registrations Summary
                _summarySectionShell(
                  title: tr('Registrations Summary'),
                  badge: _rangeLabel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _heroMetricBox(
                        label: tr('Total Profiles'),
                        value: '$totalProfiles',
                        icon: Icons.groups_outlined,
                        backgroundColor: AppColors.primaryContainer.withValues(alpha: 0.28),
                        borderColor: AppColors.border,
                        valueColor: AppColors.textPrimary,
                        iconBgColor: AppColors.primaryContainer.withValues(alpha: 0.75),
                        iconColor: AppColors.primary,
                      ),
                      const SizedBox(height: 12),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _miniMetricCard(
                                dotColor: const Color(0xFFB83B77),
                                label: tr('Brides Registered'),
                                value: '${store.brides.length}',
                                progress: totalProfiles == 0
                                    ? 0
                                    : store.brides.length / totalProfiles,
                                caption: totalProfiles == 0
                                    ? '0% of profiles'
                                    : '${((store.brides.length / totalProfiles) * 100).round()}% of profiles',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _miniMetricCard(
                                dotColor: const Color(0xFF3F46B5),
                                label: tr('Grooms Registered'),
                                value: '${store.grooms.length}',
                                progress: totalProfiles == 0
                                    ? 0
                                    : store.grooms.length / totalProfiles,
                                caption: totalProfiles == 0
                                    ? '0% of profiles'
                                    : '${((store.grooms.length / totalProfiles) * 100).round()}% of profiles',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Payments & Revenue
                _summarySectionShell(
                  title: tr('Payments & Revenue'),
                  badge: _rangeLabel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _heroMetricBox(
                        label: tr('Net Collected Revenue'),
                        value: '₹${totalRevenue.toStringAsFixed(0)}',
                        icon: Icons.currency_rupee_rounded,
                        backgroundColor: AppColors.successBg,
                        borderColor: AppColors.success.withValues(alpha: 0.25),
                        valueColor: AppColors.success,
                        iconBgColor: AppColors.success.withValues(alpha: 0.16),
                        iconColor: AppColors.success,
                      ),
                      const SizedBox(height: 12),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _miniMetricCard(
                                dotColor: AppColors.success,
                                label: tr('Paid Receipts'),
                                value: '$paidCount',
                                progress: totalPayments == 0
                                    ? 0
                                    : paidCount / totalPayments,
                                caption: totalPayments > 0 &&
                                        paidCount == totalPayments
                                    ? tr('All transactions paid')
                                    : totalPayments == 0
                                        ? '0% paid'
                                        : '${((paidCount / totalPayments) * 100).round()}% paid',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _miniMetricCard(
                                dotColor: AppColors.info,
                                label: tr('Total Transactions'),
                                value: '$totalPayments',
                                progress: totalPayments == 0 ? 0 : 1,
                                caption: _rangeLabel == 'All Dates'
                                    ? tr('Across all dates')
                                    : _rangeLabel,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 4. Matchmaking Activity
                _reportSectionCard(
                  title: tr('Matchmaking Activity'),
                  badge: _rangeLabel,
                  children: [
                    _barRow(tr('Accepted'), accepted,
                        totalRequests == 0 ? 1 : totalRequests, AppColors.success),
                    _barRow(tr('Pending'), pending,
                        totalRequests == 0 ? 1 : totalRequests, AppColors.warning),
                    _barRow(tr('Rejected'), rejected,
                        totalRequests == 0 ? 1 : totalRequests, AppColors.danger),
                  ],
                ),
              ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _summarySectionShell({
    required String title,
    required String badge,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withValues(alpha: 0.45),
              border: const Border(
                bottom: BorderSide(color: AppColors.border),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _heroMetricBox({
    required String label,
    required String value,
    required IconData icon,
    required Color backgroundColor,
    required Color borderColor,
    required Color valueColor,
    required Color iconBgColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: valueColor,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: iconColor),
          ),
        ],
      ),
    );
  }

  Widget _miniMetricCard({
    required Color dotColor,
    required String label,
    required String value,
    required double progress,
    required String caption,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: dotColor.withValues(alpha: 0.16),
              valueColor: AlwaysStoppedAnimation<Color>(dotColor),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            caption,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportDownloadTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.download_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kpiTile({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportSectionCard({
    required String title,
    String? badge,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (badge != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _barRow(String label, int value, int max, Color color) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
              Text('$value',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.background,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
