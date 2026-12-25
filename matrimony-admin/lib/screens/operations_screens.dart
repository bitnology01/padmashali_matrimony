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
import '../utils/image_cache_helper.dart';
import '../widgets/common_widgets.dart';
import 'bride_biodata_export_screen.dart';
import 'profile_detail_screen.dart';
import 'well_formed_biodata_export_screen.dart';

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

  String _pdfEsc(String input) {
    final clean = input
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return clean
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)');
  }

  List<String> _wrapText(String input, int maxChars) {
    final clean = input.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty) return ['-'];
    if (clean.length <= maxChars) return [clean];

    final lines = <String>[];
    var remaining = clean;
    while (remaining.length > maxChars) {
      var splitAt = remaining.lastIndexOf(' ', maxChars);
      if (splitAt <= 0) {
        splitAt = maxChars;
      }
      lines.add(remaining.substring(0, splitAt).trim());
      remaining = remaining.substring(splitAt).trim();
    }
    if (remaining.isNotEmpty) {
      lines.add(remaining);
    }
    return lines;
  }

  Uint8List _buildBlackAndWhiteUserReportPdf(
    List<Profile> profiles,
    String generatedAt,
  ) {
    const double pageW = 595.0;
    const double marginX = 24.0;
    const double topY = 808.0;
    const double bottomY = 42.0;
    const double headerRowH = 22.0;
    const double lineH = 10.5;
    const double cellPadY = 5.5;

    final cols = <(String, double, int)>[
      ('#', 32.0, 4),
      ('Unique ID', 60.0, 10),
      ('Full Name', 158.0, 29),
      ('DOB', 65.0, 11),
      ('Mobile 1', 77.0, 13),
      ('Mobile 2', 77.0, 13),
      ('Mobile 3', 78.0, 13),
    ];

    final pages = <String>[];
    var idx = 0;

    while (idx < profiles.length || pages.isEmpty) {
      final sb = StringBuffer();
      var y = topY;

      if (pages.isEmpty) {
        sb.writeln('0 0 0 rg');
        sb.writeln(
          'BT /F2 14 Tf $marginX $y Td (${_pdfEsc('NAMO MATRIMONY - USER REPORT')}) Tj ET',
        );
        y -= 15;
        sb.writeln('0.2 0.2 0.2 rg');
        sb.writeln(
          'BT /F1 8.5 Tf $marginX $y Td (${_pdfEsc('Generated: $generatedAt   |   Total Profiles: ${profiles.length}')}) Tj ET',
        );
        y -= 9;
        sb.writeln('0.07 0.07 0.07 RG 1.2 w $marginX $y m ${pageW - marginX} $y l S');
        y -= 13;
      }

      // Draw table header row
      var x = marginX;
      for (var c = 0; c < cols.length; c++) {
        final col = cols[c];
        final colW = col.$2;
        sb.writeln('0.90 0.91 0.92 rg $x ${y - headerRowH} $colW $headerRowH re f');
        sb.writeln('0.13 0.13 0.13 RG 0.8 w $x ${y - headerRowH} $colW $headerRowH re S');
        sb.writeln('0 0 0 rg');
        final tx = c == 0 ? x + 12 : x + 5;
        sb.writeln('BT /F2 8.5 Tf $tx ${y - 14.5} Td (${_pdfEsc(col.$1)}) Tj ET');
        x += colW;
      }
      y -= headerRowH;

      var rowIdx = 0;
      while (idx < profiles.length) {
        final p = profiles[idx];
        final values = <String>[
          '${idx + 1}',
          p.uniqueId.trim().isEmpty ? '-' : p.uniqueId.trim(),
          p.fullName.trim().isEmpty ? '-' : p.fullName.trim(),
          formatDate(p.dateOfBirth),
          p.contactNumber.trim().isEmpty ? '-' : p.contactNumber.trim(),
          p.contactNumber2.trim().isEmpty ? '-' : p.contactNumber2.trim(),
          p.contactNumber3.trim().isEmpty ? '-' : p.contactNumber3.trim(),
        ];

        final wrappedCells = <List<String>>[
          for (var c = 0; c < cols.length; c++) _wrapText(values[c], cols[c].$3),
        ];
        final maxLines = wrappedCells.fold<int>(
          1,
          (m, lines) => lines.length > m ? lines.length : m,
        );
        final rowH = (maxLines * lineH + cellPadY * 2).clamp(19.0, 200.0);

        if ((y - rowH) < bottomY && rowIdx > 0) {
          break;
        }

        final shaded = rowIdx.isOdd;
        x = marginX;
        for (var c = 0; c < cols.length; c++) {
          final colW = cols[c].$2;
          if (shaded) {
            sb.writeln('0.965 0.969 0.973 rg $x ${y - rowH} $colW $rowH re f');
          } else {
            sb.writeln('1 1 1 rg $x ${y - rowH} $colW $rowH re f');
          }
          sb.writeln('0.27 0.27 0.27 RG 0.5 w $x ${y - rowH} $colW $rowH re S');
          sb.writeln(c == 0 ? '0.27 0.27 0.27 rg' : '0 0 0 rg');

          final font = c == 1 ? '/F2' : '/F1';
          final lines = wrappedCells[c];
          for (var l = 0; l < lines.length; l++) {
            final textY = y - cellPadY - 7.5 - (l * lineH);
            final textX = c == 0
                ? x + ((colW - lines[l].length * 4.4) / 2).clamp(3.0, colW - 6.0)
                : x + 5;
            sb.writeln('BT $font 8 Tf $textX $textY Td (${_pdfEsc(lines[l])}) Tj ET');
          }
          x += colW;
        }
        y -= rowH;
        rowIdx++;
        idx++;
      }

      pages.add(sb.toString());
      if (profiles.isEmpty) break;
    }

    // Add footer left title & right page numbers
    final totalPages = pages.length;
    for (var p = 0; p < totalPages; p++) {
      pages[p] =
          '${pages[p]}0.4 0.4 0.4 rg\n'
          'BT /F1 8 Tf $marginX 20 Td (${_pdfEsc('Namo Matrimony - Admin User Report')}) Tj ET\n'
          'BT /F1 8 Tf ${pageW - marginX - 52} 20 Td (Page ${p + 1} of $totalPages) Tj ET\n';
    }

    // Assemble PDF objects: 1=Catalog, 2=Pages, 3=Helvetica, 4=Helvetica-Bold, 5..=Page+Content pairs
    final out = BytesBuilder();
    void writeAscii(String s) => out.add(latin1.encode(s));

    final offsets = <int>[0]; // 1-based object offsets
    writeAscii('%PDF-1.4\n');

    final pageObjIds = <int>[];
    final firstPageObjId = 5;
    for (var i = 0; i < totalPages; i++) {
      pageObjIds.add(firstPageObjId + i * 2);
    }

    void startObj(int id, String body) {
      offsets.add(out.length);
      writeAscii('$id 0 obj\n$body\nendobj\n');
    }

    startObj(1, '<< /Type /Catalog /Pages 2 0 R >>');
    startObj(
      2,
      '<< /Type /Pages /Kids [${pageObjIds.map((id) => '$id 0 R').join(' ')}] /Count $totalPages >>',
    );
    startObj(3, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
    startObj(4, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>');

    for (var i = 0; i < totalPages; i++) {
      final pageId = firstPageObjId + i * 2;
      final contentId = pageId + 1;
      final streamBytes = latin1.encode(pages[i]);

      startObj(
        pageId,
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
        '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> '
        '/Contents $contentId 0 R >>',
      );
      offsets.add(out.length);
      writeAscii('$contentId 0 obj\n<< /Length ${streamBytes.length} >>\nstream\n');
      out.add(streamBytes);
      writeAscii('\nendstream\nendobj\n');
    }

    final xrefOffset = out.length;
    final objCount = offsets.length;
    writeAscii('xref\n0 $objCount\n0000000000 65535 f \n');
    for (var i = 1; i < objCount; i++) {
      writeAscii('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    writeAscii(
      'trailer\n<< /Size $objCount /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF\n',
    );

    return out.toBytes();
  }

  Future<void> _exportUserReportPdf(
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

    final stamp = _reportTimestamp();
    final pdfBytes = _buildBlackAndWhiteUserReportPdf(
      list,
      formatDateTime(DateTime.now()),
    );
    final fileName = 'user_report_$stamp.pdf';
    final savedPath = await FilePicker.saveFile(
      dialogTitle: tr('Save User Report (PDF)'),
      fileName: fileName,
      bytes: pdfBytes,
    );
    if (!context.mounted) return;
    if (savedPath != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            trArgs('Saved {file} to {path}', {
              'file': fileName,
              'path': savedPath.toString(),
            }),
          ),
        ),
      );
    } else if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Exported ${list.length} user(s) to $fileName.',
          ),
        ),
      );
    }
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
      'Occupation',
      'Company / Employer',
      'Income',
      'Father',
      'Mother',
      'Brothers',
      'Brother Details',
      'Sisters',
      'Sister Details',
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
        TextCellValue(p.occupation),
        TextCellValue(p.employerOrBusiness),
        TextCellValue(p.annualIncome),
        TextCellValue(p.fatherNameAndOccupation),
        TextCellValue(p.motherNameAndOccupation),
        TextCellValue(p.brothers),
        TextCellValue(p.brotherDetails),
        TextCellValue(p.sisters),
        TextCellValue(p.sisterDetails),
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
                              icon: Icons.picture_as_pdf_outlined,
                              title: tr('Download Report'),
                              subtitle: tr(
                                  'All Brides & Grooms PDF Table (Unique ID, Name, DOB, Mobile 1-3)'),
                              onTap: () =>
                                  _exportUserReportPdf(context, store),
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
                            const SizedBox(height: 10),
                            _reportDownloadTile(
                              icon: Icons.assignment_ind_outlined,
                              title: tr('Well-Formed Biodata'),
                              subtitle: tr(
                                  'Select brides & grooms by unique ID & download admin record PNG'),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const WellFormedBiodataExportScreen(),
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
                        : cachedNetworkImage(
                            (ad.thumbnailUrl != null &&
                                    ad.thumbnailUrl!.isNotEmpty)
                                ? ad.thumbnailUrl!
                                : ad.imageUrl,
                            fit: BoxFit.contain,
                            errorWidget: (_, __, ___) => const Icon(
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
                  : cachedNetworkImage(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorWidget: (_, __, ___) => const Icon(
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
