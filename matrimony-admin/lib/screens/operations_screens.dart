import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'bride_biodata_export_screen.dart';
import 'payments_screen.dart';
import 'profile_detail_screen.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen>
    with SingleTickerProviderStateMixin {
  static const int _pageSize = 10;

  final _searchController = TextEditingController();
  late final TabController _tabController =
      TabController(length: 3, vsync: this)
        ..addListener(() {
          if (!_tabController.indexIsChanging && mounted) {
            setState(() => _page = 0);
          }
        });
  String _query = '';
  int _page = 0;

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

    return AnimatedBuilder(
      animation: Listenable.merge([store, AppLanguage.instance]),
      builder: (context, _) {
        final subscribedProfiles = store.profiles
            .where((p) => store.hasSubscriptionForUser(p.userId))
            .toList();
        final activeCount = subscribedProfiles
            .where((p) =>
                p.effectiveSubscriptionStatus == SubscriptionStatus.active)
            .length;
        final expiringSoonCount = subscribedProfiles
            .where((p) =>
                p.effectiveSubscriptionStatus ==
                SubscriptionStatus.expiringSoon)
            .length;
        final expiredCount = subscribedProfiles
            .where((p) =>
                p.effectiveSubscriptionStatus == SubscriptionStatus.expired)
            .length;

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
                      onChanged: (v) => setState(() {
                        _query = v;
                        _page = 0;
                      }),
                      decoration: InputDecoration(
                        hintText: tr('Search by name only'),
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: isSearching
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _query = '';
                                    _page = 0;
                                  });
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
                      tabs: [
                        Tab(text: '${tr('Active')} $activeCount'),
                        Tab(text: '${tr('Expiring Soon')} $expiringSoonCount'),
                        Tab(text: '${tr('Expired')} $expiredCount'),
                      ],
                    ),
                ],
              ),
            ),
            Expanded(
              child: isSearching
                  ? _buildList(store, null)
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildList(store, SubscriptionStatus.active),
                        _buildList(store, SubscriptionStatus.expiringSoon),
                        _buildList(store, SubscriptionStatus.expired),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildList(DemoStore store, SubscriptionStatus? statusFilter) {
    final items = store.profiles.where((p) {
      if (!store.hasSubscriptionForUser(p.userId)) {
        return false;
      }
      if (statusFilter != null &&
          p.effectiveSubscriptionStatus != statusFilter) {
        return false;
      }
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        return p.fullName.toLowerCase().contains(q);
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

    final totalPages = (items.length / _pageSize).ceil().clamp(1, 9999);
    final safePage = _page.clamp(0, totalPages - 1);
    final start = safePage * _pageSize;
    final pageItems = items.skip(start).take(_pageSize).toList();
    final showPagination = items.length > _pageSize;

    return RefreshIndicator(
      onRefresh: () => DemoStore.instance.loadAllFromBackend(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: pageItems.length + (showPagination ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (showPagination && index == pageItems.length) {
            return Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 12),
              child: PaginationBar(
                currentPage: safePage,
                totalPages: totalPages,
                totalItems: items.length,
                startItem: start + 1,
                endItem: start + pageItems.length,
                onPageChanged: (p) => setState(() => _page = p),
              ),
            );
          }
          final p = pageItems[index];
        final effectiveStatus = p.effectiveSubscriptionStatus;
        final daysLeft = p.daysRemaining;
        final daysLabel = daysLeft == 0
            ? tr('Expires today')
            : daysLeft == 1
                ? tr('1 day left')
                : trArgs('{days} days left', {'days': '$daysLeft'});
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ProfileDetailScreen(profileId: p.id),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(14),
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
                ],
              ),
            ),
          ),
        );
      },
      ),
    );
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _profileFilter = 'All';

  String _reportTimestamp() {
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${now.year}-${two(now.month)}-${two(now.day)}_${two(now.hour)}-${two(now.minute)}-${two(now.second)}';
  }

  Future<void> _exportUserReportExcel(
    BuildContext context,
    DemoStore store,
  ) async {
    try {
      await store.loadAllFromBackend();
    } catch (_) {
      // Fall back to current store profiles if refresh fails
    }
    if (!context.mounted) return;

    final list = List<Profile>.from(store.profiles)
      ..sort((a, b) {
        final ua = a.uniqueId.trim();
        final ub = b.uniqueId.trim();
        if (ua.isEmpty && ub.isEmpty) return a.id.compareTo(b.id);
        if (ua.isEmpty) return 1;
        if (ub.isEmpty) return -1;
        final na = int.tryParse(ua);
        final nb = int.tryParse(ub);
        if (na != null && nb != null) return na.compareTo(nb);
        return ua.toLowerCase().compareTo(ub.toLowerCase());
      });

    if (list.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('No profiles available to export.'))),
      );
      return;
    }

    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];

    sheet.appendRow([
      TextCellValue('Unique ID'),
      TextCellValue('Full Name'),
      TextCellValue('Date of Birth (DOB)'),
      TextCellValue('Mobile 1'),
      TextCellValue('Mobile 2'),
      TextCellValue('Mobile 3'),
    ]);

    for (final p in list) {
      sheet.appendRow([
        TextCellValue(p.uniqueId.trim()),
        TextCellValue(p.fullName),
        TextCellValue(formatDate(p.dateOfBirth)),
        TextCellValue(p.contactNumber),
        TextCellValue(p.contactNumber2),
        TextCellValue(p.contactNumber3),
      ]);
    }

    final stamp = _reportTimestamp();
    await _saveExcelFile(
      context,
      excel: excel,
      dialogTitle: tr('Save User Report'),
      fileName: 'user_report_$stamp.xlsx',
      fallbackMessage:
          'Exported ${list.length} user(s) to user_report_$stamp.xlsx.',
    );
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
      'Unique ID',
      'Gender',
      'Username',
      'Full Name',
      'Date of Birth',
      'Age',
      'Height',
      'Marital Status',
      'Mother Tongue',
      'Known Languages',
      'Religion',
      'Caste',
      'Gotra',
      'Time of Birth',
      'Place of Birth',
      'Rashi',
      'Qualification',
      'College / Institution',
      'Education Field',
      'Occupation',
      'Company / Employer',
      'Work Location',
      'Income',
      'Father',
      'Mother',
      'Brothers',
      'Brother Details',
      'Sisters',
      'Sister Details',
      'Native Place',
      'Family Type & Location',
      'City',
      'State',
      'Country',
      'Phone 1',
      'Phone 2',
      'Phone 3',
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
        TextCellValue(p.uniqueId.trim().isNotEmpty ? p.uniqueId.trim() : '—'),
        TextCellValue(p.gender == ProfileGender.bride ? 'Female' : 'Male'),
        TextCellValue(p.username),
        TextCellValue(p.fullName),
        TextCellValue(formatDate(p.dateOfBirth)),
        IntCellValue(p.age),
        TextCellValue(p.height),
        TextCellValue(p.maritalStatus),
        TextCellValue(p.motherTongue),
        TextCellValue(p.knownLanguages),
        TextCellValue(p.religion),
        TextCellValue(p.caste),
        TextCellValue(p.gotra),
        TextCellValue(p.timeOfBirth),
        TextCellValue(p.placeOfBirth),
        TextCellValue(p.rashi),
        TextCellValue(p.qualification),
        TextCellValue(p.institution),
        TextCellValue(p.educationField),
        TextCellValue(p.occupation),
        TextCellValue(p.employerOrBusiness),
        TextCellValue(p.workLocation),
        TextCellValue(p.annualIncome),
        TextCellValue(p.fatherNameAndOccupation),
        TextCellValue(p.motherNameAndOccupation),
        TextCellValue(p.brothers),
        TextCellValue(p.brotherDetails),
        TextCellValue(p.sisters),
        TextCellValue(p.sisterDetails),
        TextCellValue(p.nativePlace),
        TextCellValue(p.familyTypeAndLocation),
        TextCellValue(p.city),
        TextCellValue(p.state),
        TextCellValue(p.country),
        TextCellValue(p.contactNumber),
        TextCellValue(p.contactNumber2),
        TextCellValue(p.contactNumber3),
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
      if (savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(trArgs('Saved {file} to {path}',
                {'file': fileName, 'path': savedPath.toString()})),
          ),
        );
      } else if (kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(trArgs('Exported {count} profile(s) to {file}.',
                {'count': '${list.length}', 'file': fileName})),
          ),
        );
      }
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
      if (savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(trArgs('Saved {file} to {path}',
                {'file': fileName, 'path': savedPath.toString()})),
          ),
        );
      } else if (kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(fallbackMessage)),
        );
      }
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
      TextCellValue('Unique ID'),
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
        TextCellValue(p.uniqueId.trim().isNotEmpty ? p.uniqueId.trim() : '—'),
        TextCellValue(p.fullName),
        TextCellValue(p.gender == ProfileGender.bride ? 'Female' : 'Male'),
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

  Future<void> _exportSharedProfilesExcel(
    BuildContext context,
    DemoStore store,
  ) async {
    final shared = store.sharedProfiles;
    if (shared.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('No shared profile records available to export.'))),
      );
      return;
    }

    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];

    sheet.appendRow([
      TextCellValue('Shared Unique ID'),
      TextCellValue('Shared Profile Name'),
      TextCellValue('Shared Profile Gender'),
      TextCellValue('Shared To Unique ID'),
      TextCellValue('Shared To Name'),
      TextCellValue('Shared To Gender'),
      TextCellValue('Shared Date'),
    ]);

    for (final s in shared) {
      final sp = s.sharedProfile;
      final rp = s.recipientProfile;
      sheet.appendRow([
        TextCellValue(sp != null && sp.uniqueId.trim().isNotEmpty ? sp.uniqueId.trim() : '—'),
        TextCellValue(sp?.fullName ?? 'Profile #${s.sharedProfileId}'),
        TextCellValue(
          sp == null
              ? '—'
              : (sp.gender == ProfileGender.bride ? 'Female' : 'Male'),
        ),
        TextCellValue(rp != null && rp.uniqueId.trim().isNotEmpty ? rp.uniqueId.trim() : '—'),
        TextCellValue(rp?.fullName ?? 'Profile #${s.recipientProfileId}'),
        TextCellValue(
          rp == null
              ? '—'
              : (rp.gender == ProfileGender.bride ? 'Female' : 'Male'),
        ),
        TextCellValue(formatDate(s.sharedAt)),
      ]);
    }

    final fileName = 'profiles_shared_report_${_reportTimestamp()}.xlsx';
    await _saveExcelFile(
      context,
      excel: excel,
      dialogTitle: tr('Save Profiles Shared Excel Report'),
      fileName: fileName,
      fallbackMessage: trArgs('Exported {count} shared profile(s) to {file}.',
          {'count': '${shared.length}', 'file': fileName}),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([store, AppLanguage.instance]),
      builder: (context, _) {
        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => store.loadAllFromBackend(),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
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
                              icon: Icons.table_chart_outlined,
                              title: tr('Download Report'),
                              subtitle: tr(
                                  'All Brides & Grooms (Unique ID, Full Name, DOB, Mobile 1-3)'),
                              onTap: () =>
                                  _exportUserReportExcel(context, store),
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
                              icon: Icons.send_and_archive_outlined,
                              title: tr('Profiles shared report'),
                              subtitle: tr('Shared profiles with shared date'),
                              onTap: () =>
                                  _exportSharedProfilesExcel(context, store),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Formatted Biodata (Separate Card)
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
                                    tr('Formatted Biodata'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    tr('Printable biodata image for offline distribution'),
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
                                '.png',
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
                          children: [
                            _reportDownloadTile(
                              icon: Icons.badge_outlined,
                              title: tr('Formatted Biodata (Bride)'),
                              subtitle: tr(
                                  'Select brides & download printable biodata image'),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const BrideBiodataExportScreen(
                                      gender: ProfileGender.bride,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 10),
                            _reportDownloadTile(
                              icon: Icons.badge_outlined,
                              title: tr('Formatted Biodata (Groom)'),
                              subtitle: tr(
                                  'Select grooms & download printable biodata image'),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const BrideBiodataExportScreen(
                                      gender: ProfileGender.groom,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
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

class _AutoRotatingAdsPreview extends StatefulWidget {
  final List<AdvertisementItem> ads;
  final void Function(String imageUrl) onOpenFullScreen;

  const _AutoRotatingAdsPreview({
    required this.ads,
    required this.onOpenFullScreen,
  });

  @override
  State<_AutoRotatingAdsPreview> createState() =>
      _AutoRotatingAdsPreviewState();
}

class _AutoRotatingAdsPreviewState extends State<_AutoRotatingAdsPreview> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentIndex = 0;
  bool _isPaused = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _AutoRotatingAdsPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ads.isEmpty) {
      _currentIndex = 0;
    } else if (_currentIndex >= widget.ads.length) {
      _currentIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
    if (oldWidget.ads.length != widget.ads.length) {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.ads.length <= 1 || _isPaused) return;
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || widget.ads.length <= 1 || _isPaused) return;
      final next = (_currentIndex + 1) % widget.ads.length;
      _goToPage(next);
    });
  }

  void _goToPage(int index) {
    if (!mounted || widget.ads.isEmpty) return;
    setState(() => _currentIndex = index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _togglePause() {
    setState(() => _isPaused = !_isPaused);
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ads.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
            padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withValues(alpha: 0.45),
              border: const Border(
                bottom: BorderSide(color: AppColors.border),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.slideshow_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('Auto-Rotating Preview'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (widget.ads.length > 1)
                  IconButton(
                    tooltip: _isPaused ? tr('Resume') : tr('Pause'),
                    onPressed: _togglePause,
                    icon: Icon(
                      _isPaused
                          ? Icons.play_circle_outline_rounded
                          : Icons.pause_circle_outline_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                SizedBox(
                  height: 220,
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          color: AppColors.background,
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: widget.ads.length,
                            onPageChanged: (idx) {
                              setState(() => _currentIndex = idx);
                            },
                            itemBuilder: (context, idx) {
                              final ad = widget.ads[idx];
                              return InkWell(
                                onTap: () =>
                                    widget.onOpenFullScreen(ad.imageUrl),
                                child: ad.imageUrl.startsWith('data:')
                                    ? Image.memory(
                                        base64Decode(
                                            ad.imageUrl.split(';base64,').last),
                                        fit: BoxFit.contain,
                                      )
                                    : Image.network(
                                        ad.imageUrl,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.broken_image_outlined,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                              );
                            },
                          ),
                        ),
                      ),
                      if (widget.ads.length > 1) ...[
                        Positioned(
                          left: 8,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: Material(
                              color: Colors.black.withValues(alpha: 0.45),
                              shape: const CircleBorder(),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.chevron_left_rounded,
                                  color: Colors.white,
                                ),
                                onPressed: () => _goToPage(
                                  (_currentIndex - 1 + widget.ads.length) %
                                      widget.ads.length,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 8,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: Material(
                              color: Colors.black.withValues(alpha: 0.45),
                              shape: const CircleBorder(),
                              child: IconButton(
                                icon: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white,
                                ),
                                onPressed: () => _goToPage(
                                  (_currentIndex + 1) % widget.ads.length,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.ads.length > 1) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(widget.ads.length, (i) {
                      final active = i == _currentIndex;
                      return GestureDetector(
                        onTap: () => _goToPage(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: active ? 20 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary
                                : AppColors.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AdvertisementsScreen extends StatelessWidget {
  const AdvertisementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([store, AppLanguage.instance]),
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: () => store.loadAllFromBackend(),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  _AutoRotatingAdsPreview(
                    ads: store.advertisements,
                    onOpenFullScreen: (url) => _openAdFullScreen(context, url),
                  ),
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
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer
                                .withValues(alpha: 0.45),
                            border: const Border(
                              bottom: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tr('Advertisements'),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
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
                                child: Text(
                                  '${store.advertisements.length} / 10',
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                tr('Upload up to 10 advertisement images (A4 or banner) to display on the user dashboard.'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final crossAxisCount =
                                      constraints.maxWidth >= 660 ? 5 : 2;
                                  return GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: 10,
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      childAspectRatio: 0.78,
                                    ),
                                    itemBuilder: (context, index) {
                                      if (index < store.advertisements.length) {
                                        final ad = store.advertisements[index];
                                        return _buildFilledAdSlot(
                                            context, store, ad, index);
                                      }
                                      return _buildEmptyAdSlot(
                                          context, store, index);
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilledAdSlot(
    BuildContext context,
    DemoStore store,
    AdvertisementItem ad,
    int index,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InkWell(
              onTap: () => _openAdFullScreen(context, ad.imageUrl),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppColors.background,
                    child: ad.imageUrl.startsWith('data:')
                        ? Image.memory(
                            base64Decode(ad.imageUrl.split(';base64,').last),
                            fit: BoxFit.contain,
                          )
                        : Image.network(
                            ad.imageUrl,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.textSecondary,
                            ),
                          ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${tr('Ad')} #${index + 1}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => _confirmReplaceAd(context, store, ad, index),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.swap_horiz_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => _confirmDeleteAd(context, store, ad, index),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.danger,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAdSlot(
    BuildContext context,
    DemoStore store,
    int index,
  ) {
    return CustomPaint(
      painter: _DashedSlotPainter(
        color: const Color(0xFF7DD3FC),
        radius: 14,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            final file = await FilePicker.pickFile(type: FileType.image);
            if (file == null) return;
            final bytes = await file.xFile.readAsBytes();
            if (!context.mounted) return;
            try {
              await store.uploadAdvertisementRemote(bytes, file.name);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        tr('Advertisement image uploaded successfully.')),
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${tr('Upload failed')}: $e')),
                );
              }
            }
          },
          child: Stack(
            children: [
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE0F2FE),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 22,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        trArgs('Upload image {n}', {'n': '${index + 1}'}),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr('A4 or banner'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReplaceAd(
    BuildContext context,
    DemoStore store,
    AdvertisementItem ad,
    int index,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Replace Advertisement?')),
        content: Text(
          tr('Are you sure you want to replace Ad #${index + 1} with a new image?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Replace')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final bytes = await file.xFile.readAsBytes();
    if (!context.mounted) return;
    try {
      await store.replaceAdvertisementRemote(ad.id, bytes, file.name);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Advertisement replaced successfully.'))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Replace failed')}: $e')),
        );
      }
    }
  }

  Future<void> _confirmDeleteAd(
    BuildContext context,
    DemoStore store,
    AdvertisementItem ad,
    int index,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Delete Advertisement?')),
        content: Text(
          tr('Are you sure you want to delete Ad #${index + 1}?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await store.deleteAdvertisementRemote(ad.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Advertisement deleted.'))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Delete failed')}: $e')),
        );
      }
    }
  }

  void _openAdFullScreen(BuildContext context, String imageUrl) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(tr('Advertisements')),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5,
              child: imageUrl.startsWith('data:')
                  ? Image.memory(
                      base64Decode(imageUrl.split(';base64,').last),
                      fit: BoxFit.contain,
                    )
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 48,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedSlotPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedSlotPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedSlotPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
