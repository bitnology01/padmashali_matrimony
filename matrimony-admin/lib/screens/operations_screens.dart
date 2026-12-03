import 'dart:typed_data';

import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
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
                    hintText: 'Search by Name or Mobile...',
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
      return const Center(
        child: Text(
          'No subscriptions in this category.',
          style: TextStyle(color: AppColors.textSecondary),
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
            ? 'Expires today'
            : daysLeft == 1
                ? '1 day left'
                : '$daysLeft days left';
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
                              'Start: ${formatDate(p.subscriptionStart)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Expiry: ${formatDate(p.subscriptionExpiry)}',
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
                          child: const Text('Renew'),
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
  String _range = 'Last 30 Days';
  String _profileFilter = 'All';

  Future<void> _exportProfilesExcel(
    BuildContext context,
    DemoStore store,
    String filter,
  ) async {
    final List<Profile> list;
    final String fileName;
    if (filter == 'Bride') {
      list = store.brides;
      fileName = 'bride_profiles_report.xlsx';
    } else if (filter == 'Groom') {
      list = store.grooms;
      fileName = 'groom_profiles_report.xlsx';
    } else {
      list = store.profiles;
      fileName = 'all_profiles_report.xlsx';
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
      dialogTitle: 'Save Profiles Excel Report',
      fileName: fileName,
      bytes: Uint8List.fromList(encoded),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'Saved $fileName to $savedPath'
                : 'Exported ${list.length} profile(s) to $fileName.',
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
        const SnackBar(content: Text('No payment records available to export.')),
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
    const fileName = 'payment_report.xlsx';
    final savedPath = await FilePicker.saveFile(
      dialogTitle: 'Save Payment Excel Report',
      fileName: fileName,
      bytes: Uint8List.fromList(encoded),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'Saved $fileName to $savedPath'
                : 'Exported ${payments.length} payment(s) to $fileName.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final totalRevenue = store.payments
            .where((p) => p.status != PaymentStatus.refunded)
            .fold<double>(0, (sum, p) => sum + p.amount);
        final paidCount = store.payments
            .where((p) => p.status == PaymentStatus.paid)
            .length;
        final accepted = store.requests
            .where((r) => r.status == MatchRequestStatus.accepted)
            .length;
        final pending = store.requests
            .where((r) => r.status == MatchRequestStatus.pending)
            .length;
        final rejected = store.requests
            .where((r) => r.status == MatchRequestStatus.rejected)
            .length;

        final totalProfiles = store.profiles.length;
        final totalPayments = store.payments.length;
        final totalRequests = store.requests.length;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              children: [
                // Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reports & Analytics',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Registrations, revenue, matches & Excel exports.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _range,
                          isDense: true,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          items: const [
                            DropdownMenuItem(
                                value: 'Last 7 Days',
                                child: Text('Last 7 Days')),
                            DropdownMenuItem(
                                value: 'Last 30 Days',
                                child: Text('Last 30 Days')),
                            DropdownMenuItem(
                                value: 'This Quarter',
                                child: Text('This Quarter')),
                            DropdownMenuItem(
                                value: 'All Time', child: Text('All Time')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _range = v);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Top KPI Grid
                Row(
                  children: [
                    Expanded(
                      child: _kpiTile(
                        label: 'Total Profiles',
                        value: '$totalProfiles',
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _kpiTile(
                        label: 'Net Revenue',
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
                        label: 'Paid Receipts',
                        value: '$paidCount',
                        color: const Color(0xFF0284C7),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _kpiTile(
                        label: 'Accepted Matches',
                        value: '$accepted',
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1. Export Excel Reports
                _reportSectionCard(
                  title: 'Download Excel Reports',
                  badge: '.xlsx',
                  children: [
                    const Text(
                      'Export Profiles Table',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _profileFilter,
                      isExpanded: true,
                      decoration: skyInputDecoration('Select profile filter'),
                      items: const [
                        DropdownMenuItem(
                            value: 'All', child: Text('All Profiles')),
                        DropdownMenuItem(
                            value: 'Bride', child: Text('Bride Profiles')),
                        DropdownMenuItem(
                            value: 'Groom', child: Text('Groom Profiles')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _profileFilter = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 44,
                      child: ElevatedButton.icon(
                        onPressed: () => _exportProfilesExcel(
                            context, store, _profileFilter),
                        icon: const Icon(Icons.table_view_rounded, size: 18),
                        label: const Text('Download Profiles (.xlsx)'),
                      ),
                    ),
                    const Divider(height: 24, color: AppColors.border),
                    const Text(
                      'Export Payment Report',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: () => _exportPaymentsExcel(context, store),
                        icon: const Icon(Icons.receipt_long_rounded, size: 18),
                        label: const Text('Download Payment Report (.xlsx)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Registrations Summary
                _reportSectionCard(
                  title: 'Registrations Summary',
                  badge: _range,
                  children: [
                    _barRow('Total Profiles', totalProfiles,
                        totalProfiles == 0 ? 1 : totalProfiles, AppColors.primary),
                    _barRow('Brides Registered', store.brides.length,
                        totalProfiles == 0 ? 1 : totalProfiles,
                        const Color(0xFF0284C7)),
                    _barRow('Grooms Registered', store.grooms.length,
                        totalProfiles == 0 ? 1 : totalProfiles,
                        const Color(0xFF0369A1)),
                  ],
                ),
                const SizedBox(height: 16),

                // 3. Payments & Revenue
                _reportSectionCard(
                  title: 'Payments & Revenue',
                  badge: _range,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.successBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Net Collected Revenue',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '₹${totalRevenue.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _barRow('Paid Receipts', paidCount,
                        totalPayments == 0 ? 1 : totalPayments, AppColors.success),
                    _barRow('Total Transactions', totalPayments,
                        totalPayments == 0 ? 1 : totalPayments, AppColors.info),
                  ],
                ),
                const SizedBox(height: 16),

                // 4. Matchmaking Activity
                _reportSectionCard(
                  title: 'Matchmaking Activity',
                  badge: _range,
                  children: [
                    _barRow('Accepted', accepted,
                        totalRequests == 0 ? 1 : totalRequests, AppColors.success),
                    _barRow('Pending', pending,
                        totalRequests == 0 ? 1 : totalRequests, AppColors.warning),
                    _barRow('Rejected', rejected,
                        totalRequests == 0 ? 1 : totalRequests, AppColors.danger),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
