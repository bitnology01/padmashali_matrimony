import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/image_crop_dialog.dart';
import 'activity_logs_screen.dart';
import 'logged_in_users_screen.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([store, AppLanguage.instance]),
      builder: (context, _) {
        final c = store.companyDetails;
        return Column(
          children: [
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
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: Color(0xFF0C4A6E),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr('Organization contact details & developer info.'),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF0C4A6E),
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
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                Container(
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(17)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr('Namo Matrimony'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            IconButton(
                              tooltip: tr('Edit Details'),
                              onPressed: () =>
                                  showEditCompanyDetailsDialog(context),
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ...() {
                              final admins = c.adminContacts.isNotEmpty
                                  ? c.adminContacts
                                  : [
                                      AdminContact(
                                        name: c.companyName,
                                        phone: c.phone,
                                      ),
                                    ];
                              final widgets = <Widget>[];
                              for (var i = 0; i < admins.length; i++) {
                                final a = admins[i];
                                if (i > 0) {
                                  widgets.add(const Divider(
                                      height: 22, color: AppColors.border));
                                }
                                widgets.add(_infoRow(
                                  Icons.person_outline_rounded,
                                  'Admin ${i + 1} Name',
                                  a.name,
                                ));
                                const SizedBox(height: 10);
                                widgets.add(const SizedBox(height: 10));
                                widgets.add(_infoRow(
                                  Icons.phone_outlined,
                                  'Admin ${i + 1} Phone',
                                  a.phone,
                                ));
                              }
                              return widgets;
                            }(),
                            const Divider(height: 22, color: AppColors.border),
                            _infoRow(Icons.location_on_outlined, 'Address',
                                c.address),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Column(
                  children: [
                    Text(
                      tr('Made with'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Image(
                      image:
                          ExactAssetImage('assets/images/bitnology_logo.png'),
                      height: 64,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'bitnology01@gmail.com',
                          onPressed: () => launchUrl(
                            Uri(
                                scheme: 'mailto',
                                path: 'bitnology01@gmail.com'),
                            mode: LaunchMode.externalApplication,
                          ),
                          icon: const Icon(Icons.email_outlined,
                              color: AppColors.primary),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Visit Website',
                          onPressed: () {
                            final raw = store.settings.bitnologyWebsiteUrl.trim();
                            final normalized = raw.isEmpty
                                ? 'https://bitnology.in'
                                : (raw.startsWith('http://') ||
                                        raw.startsWith('https://'))
                                    ? raw
                                    : 'https://$raw';
                            launchUrl(
                              Uri.parse(normalized),
                              mode: LaunchMode.externalApplication,
                            );
                          },
                          icon: const Icon(Icons.language_rounded,
                              color: AppColors.primary),
                        ),
                      ],
                    ),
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

  Widget _infoRow(IconData icon, String label, String text) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(label),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text.isEmpty ? '—' : text,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> showEditCompanyDetailsDialog(BuildContext context) async {
  final c = DemoStore.instance.companyDetails;
  final existing = c.adminContacts;
  final nameCtrls = List.generate(4, (i) {
    if (i < existing.length) {
      return TextEditingController(text: existing[i].name);
    }
    if (i == 0 && existing.isEmpty) {
      return TextEditingController(text: c.companyName);
    }
    return TextEditingController();
  });
  final phoneCtrls = List.generate(4, (i) {
    if (i < existing.length) {
      return TextEditingController(text: existing[i].phone);
    }
    if (i == 0 && existing.isEmpty) {
      return TextEditingController(text: c.phone);
    }
    return TextEditingController();
  });
  final addrCtrl = TextEditingController(text: c.address);

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text(
        tr('Edit Details'),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < 4; i++) ...[
                Text(
                  'Admin ${i + 1}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameCtrls[i],
                  decoration: skyInputDecoration('Admin ${i + 1} Name')
                      .copyWith(labelText: 'Admin ${i + 1} Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrls[i],
                  keyboardType: TextInputType.phone,
                  decoration: skyInputDecoration('Admin ${i + 1} Phone')
                      .copyWith(labelText: 'Admin ${i + 1} Phone'),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: addrCtrl,
                maxLines: 2,
                decoration: skyInputDecoration(tr('Address'))
                    .copyWith(labelText: tr('Address')),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(tr('Cancel')),
        ),
        ElevatedButton(
          onPressed: () async {
            final admins = <AdminContact>[];
            for (var i = 0; i < 4; i++) {
              final n = nameCtrls[i].text.trim();
              final p = phoneCtrls[i].text.trim();
              if (n.isNotEmpty || p.isNotEmpty) {
                admins.add(AdminContact(name: n, phone: p));
              }
            }
            if (admins.isEmpty ||
                admins.first.name.isEmpty ||
                admins.first.phone.isEmpty) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text(tr('Admin 1 name and phone are required.')),
                ),
              );
              return;
            }
            try {
              await DemoStore.instance.updateCompanyDetailsRemote(
                c.copyWith(
                  companyName: admins.first.name,
                  phone: admins.first.phone,
                  address: addrCtrl.text.trim(),
                  adminContacts: admins,
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            } catch (e) {
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('${tr('Failed to save')}: $e')),
                );
              }
            }
          },
          child: Text(tr('Save')),
        ),
      ],
    ),
  );
  for (final ctrl in nameCtrls) {
    ctrl.dispose();
  }
  for (final ctrl in phoneCtrls) {
    ctrl.dispose();
  }
  addrCtrl.dispose();
}

Widget _settingsCardShell({
  required IconData icon,
  required String title,
  String? badge,
  bool badgeSuccess = false,
  required List<Widget> children,
}) {
  return Container(
    padding: const EdgeInsets.all(18),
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
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (badge != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeSuccess
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: badgeSuccess
                        ? const Color(0xFF16A34A)
                        : AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([store, AppLanguage.instance]),
      builder: (context, _) {
        final s = store.settings;
        final onlineCount = store.profiles
                .where((p) => p.isLoggedIn && p.userId != null)
                .length +
            store.loggedInVisitors.length;

        return Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      // 1. App configuration
                      _settingsCardShell(
                        icon: Icons.settings_outlined,
                        title: tr('App Configuration'),
                        children: [
                          _AppLinksEditor(
                            settings: s,
                            onSave: (next) => _saveSettings(context, next),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 2. Recent activity
                      _settingsCardShell(
                        icon: Icons.history_rounded,
                        title: tr('Recent Activity'),
                        badge: '${store.activityLogs.length}',
                        children: [
                          Text(
                            tr('View detailed admin activity logs or download as an Excel report.'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: ElevatedButton.icon(
                                    onPressed: () => _exportLogsExcel(
                                        context, store.activityLogs),
                                    icon: const Icon(Icons.download_rounded,
                                        size: 18),
                                    label: Text(
                                      tr('Download'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => ActivityLogsScreen(
                                            onDownloadExcel: _exportLogsExcel,
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.visibility_outlined,
                                        size: 18),
                                    label: Text(
                                      tr('View'),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 3. Logged-in users
                      _settingsCardShell(
                        icon: Icons.people_alt_outlined,
                        title: tr('Logged-In Users'),
                        badge: '$onlineCount ${tr('online')}',
                        badgeSuccess: true,
                        children: [
                          Text(
                            tr('View currently logged-in members and force log out active sessions.'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 46,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const LoggedInUsersScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.people_alt_outlined,
                                  size: 18),
                              label: Text(
                                tr('See Logged-In Users'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 4. Privacy policy & Terms and conditions
                      const _LegalManagementSection(),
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

  Future<void> _exportLogsExcel(
    BuildContext context,
    List<ActivityLogEntry> logs,
  ) async {
    if (logs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('No recent admin activity recorded.'))),
      );
      return;
    }

    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];

    sheet.appendRow([
      TextCellValue('ID'),
      TextCellValue('Admin User'),
      TextCellValue('Action'),
      TextCellValue('Target'),
      TextCellValue('Details'),
      TextCellValue('Timestamp'),
    ]);

    for (final log in logs) {
      final detailsText = log.details == null || log.details!.isEmpty
          ? '—'
          : log.details!.entries
              .map((e) => '${e.key}: ${e.value}')
              .join(', ');
      sheet.appendRow([
        TextCellValue(log.id),
        TextCellValue(log.adminUser),
        TextCellValue(log.action),
        TextCellValue(log.target),
        TextCellValue(detailsText),
        TextCellValue(formatDateTime(log.timestamp, includeSeconds: true)),
      ]);
    }

    final encoded = excel.encode();
    if (encoded == null) return;
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${now.year}-${two(now.month)}-${two(now.day)}_${two(now.hour)}-${two(now.minute)}-${two(now.second)}';
    final fileName = 'admin_activity_logs_$stamp.xlsx';
    final savedPath = await FilePicker.saveFile(
      dialogTitle: tr('Save Activity Logs Excel Report'),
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
            content: Text(trArgs('Exported {count} activity log(s) to {file}.',
                {'count': '${logs.length}', 'file': fileName})),
          ),
        );
      }
    }
  }

  Future<void> _saveSettings(
      BuildContext context, dynamic nextSettings) async {
    try {
      await DemoStore.instance.updateSettingsRemote(nextSettings);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Settings saved to server.'))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Failed to update settings')}: $e')),
        );
      }
    }
  }

  Widget _settingRow({
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final info = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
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
        );
        if (constraints.maxWidth < 340) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              info,
              const SizedBox(height: 10),
              Align(alignment: Alignment.centerRight, child: trailing),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: info),
            const SizedBox(width: 10),
            trailing,
          ],
        );
      },
    );
  }

  Widget _pillDropdown<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _AppLinksEditor extends StatefulWidget {
  final AppSettingsData settings;
  final Future<void> Function(AppSettingsData next) onSave;

  const _AppLinksEditor({
    required this.settings,
    required this.onSave,
  });

  @override
  State<_AppLinksEditor> createState() => _AppLinksEditorState();
}

class _AppLinksEditorState extends State<_AppLinksEditor> {
  late final TextEditingController _bitnologyCtrl;
  late final TextEditingController _appLinkCtrl;
  late final TextEditingController _videoUrlCtrl;
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _bitnologyCtrl =
        TextEditingController(text: widget.settings.bitnologyWebsiteUrl);
    _appLinkCtrl =
        TextEditingController(text: widget.settings.appDownloadLink);
    _videoUrlCtrl = TextEditingController(
        text: widget.settings.applicationWorkingVideoUrl);
  }

  @override
  void didUpdateWidget(covariant _AppLinksEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.bitnologyWebsiteUrl !=
            widget.settings.bitnologyWebsiteUrl &&
        _bitnologyCtrl.text.trim() == oldWidget.settings.bitnologyWebsiteUrl) {
      _bitnologyCtrl.text = widget.settings.bitnologyWebsiteUrl;
    }
    if (oldWidget.settings.appDownloadLink != widget.settings.appDownloadLink &&
        _appLinkCtrl.text.trim() == oldWidget.settings.appDownloadLink) {
      _appLinkCtrl.text = widget.settings.appDownloadLink;
    }
    if (oldWidget.settings.applicationWorkingVideoUrl !=
            widget.settings.applicationWorkingVideoUrl &&
        _videoUrlCtrl.text.trim() ==
            oldWidget.settings.applicationWorkingVideoUrl) {
      _videoUrlCtrl.text = widget.settings.applicationWorkingVideoUrl;
    }
  }

  @override
  void dispose() {
    _bitnologyCtrl.dispose();
    _appLinkCtrl.dispose();
    _videoUrlCtrl.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _bitnologyCtrl.text.trim() != widget.settings.bitnologyWebsiteUrl ||
      _appLinkCtrl.text.trim() != widget.settings.appDownloadLink ||
      _videoUrlCtrl.text.trim() != widget.settings.applicationWorkingVideoUrl;

  String _normalizeUrl(String raw, String fallback) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallback;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  bool _isValidUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return true;
    final normalized =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
            ? trimmed
            : 'https://$trimmed';
    final uri = Uri.tryParse(normalized);
    return uri != null && uri.host.isNotEmpty && uri.host.contains('.');
  }

  bool _isValidYouTubeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return true;
    final normalized =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
            ? trimmed
            : 'https://$trimmed';
    final uri = Uri.tryParse(normalized);
    if (uri == null || uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    return host == 'youtu.be' ||
        host.endsWith('youtube.com') ||
        host.endsWith('youtube-nocookie.com');
  }

  Future<void> _confirmAndSave() async {
    if (!_isValidUrl(_bitnologyCtrl.text) || !_isValidUrl(_appLinkCtrl.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please enter valid website URLs.'))),
      );
      return;
    }
    if (!_isValidYouTubeUrl(_videoUrlCtrl.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please enter a valid YouTube video URL.'))),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Save Link Changes?')),
        content: Text(
          tr('Are you sure you want to update these links in the database?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final nextBitnology =
          _normalizeUrl(_bitnologyCtrl.text, 'https://bitnology.in');
      final nextAppLink = _normalizeUrl(
          _appLinkCtrl.text, 'https://padmashalimatrimony.in/app');
      final nextVideoUrl = _videoUrlCtrl.text.trim().isEmpty
          ? ''
          : _normalizeUrl(_videoUrlCtrl.text, '');
      _bitnologyCtrl.text = nextBitnology;
      _appLinkCtrl.text = nextAppLink;
      _videoUrlCtrl.text = nextVideoUrl;
      await widget.onSave(
        widget.settings.copyWith(
          bitnologyWebsiteUrl: nextBitnology,
          appDownloadLink: nextAppLink,
          applicationWorkingVideoUrl: nextVideoUrl,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _editing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppLanguage.instance,
      builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr('Bitnology Solution Website Link'),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _bitnologyCtrl,
          enabled: _editing && !_saving,
          keyboardType: TextInputType.url,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'https://bitnology.in',
            prefixIcon: Icon(Icons.language_rounded, size: 18),
            isDense: true,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          tr('Application Download Link'),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _appLinkCtrl,
          enabled: _editing && !_saving,
          keyboardType: TextInputType.url,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'https://padmashalimatrimony.in/app',
            prefixIcon: Icon(Icons.link_rounded, size: 18),
            isDense: true,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          tr('Application Working Video URL'),
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _videoUrlCtrl,
          enabled: _editing && !_saving,
          keyboardType: TextInputType.url,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'https://www.youtube.com/watch?v=...',
            prefixIcon: Icon(Icons.play_circle_outline_rounded, size: 18),
            isDense: true,
          ),
        ),
        const SizedBox(height: 14),
        if (!_editing)
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => setState(() => _editing = true),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(
                tr('Edit links'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () {
                            _bitnologyCtrl.text =
                                widget.settings.bitnologyWebsiteUrl;
                            _appLinkCtrl.text = widget.settings.appDownloadLink;
                            _videoUrlCtrl.text =
                                widget.settings.applicationWorkingVideoUrl;
                            setState(() => _editing = false);
                          },
                    child: Text(
                      tr('Cancel'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: (_saving || !_hasChanges) ? null : _confirmAndSave,
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save_rounded, size: 18),
                    label: Text(
                      tr('Save Changes'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
      ),
    );
  }
}

class _LegalManagementSection extends StatefulWidget {
  const _LegalManagementSection();

  @override
  State<_LegalManagementSection> createState() =>
      _LegalManagementSectionState();
}

class _LegalManagementSectionState extends State<_LegalManagementSection> {
  String _privacyFileName = '';
  String _privacyPreview = '';
  String _termsFileName = '';
  String _termsPreview = '';
  bool _loading = true;
  bool _savingPrivacy = false;
  bool _savingTerms = false;

  @override
  void initState() {
    super.initState();
    _loadLegal();
  }

  Future<void> _loadLegal() async {
    try {
      final data = await ApiClient.instance.fetchLegalDocuments();
      if (!mounted) return;
      setState(() {
        _termsPreview = (data['terms_and_conditions'] ?? '').toString();
        _privacyPreview = (data['privacy_policy'] ?? '').toString();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _pickAndUploadPrivacyPolicy() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['txt'],
    );
    if (file == null) return;
    final bytes = await file.xFile.readAsBytes();
    if (bytes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selected file is empty.')),
      );
      return;
    }

    final decodedText = utf8.decode(bytes, allowMalformed: true).trim();
    if (decodedText.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Privacy policy text file is empty.')),
      );
      return;
    }

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Privacy Policy?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('File: ${file.name}'),
            const SizedBox(height: 8),
            const Text(
              'This will replace the Privacy Policy shown to all users. Continue?',
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes, Upload'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _savingPrivacy = true);
    try {
      await ApiClient.instance.uploadPrivacyPolicyFile(bytes, file.name);
      if (!mounted) return;
      setState(() {
        _privacyFileName = file.name;
        _privacyPreview = decodedText;
        _savingPrivacy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Privacy Policy updated successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingPrivacy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to upload Privacy Policy: $e')),
      );
    }
  }

  Future<void> _pickAndUploadTermsFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['txt'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final decodedText = utf8.decode(bytes, allowMalformed: true).trim();
    if (decodedText.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Terms & Conditions text file is empty.')),
      );
      return;
    }

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Terms & Conditions?'),
        content: Text(
          'File: ${file.name}\n\n'
          'This will replace the Terms & Conditions shown to all users. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Upload & Replace'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _savingTerms = true);
    try {
      await ApiClient.instance.uploadTermsFile(bytes, file.name);
      if (!mounted) return;
      setState(() {
        _termsFileName = file.name;
        _termsPreview = decodedText;
        _savingTerms = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Terms & Conditions updated successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingTerms = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to upload Terms & Conditions: $e')),
      );
    }
  }

  void _showLegalPreviewDialog(String title, String content) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 680,
            maxHeight: MediaQuery.of(ctx).size.height * 0.82,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: const Color(0xFFE0F2FE),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(
                  children: [
                    const Icon(Icons.visibility_outlined,
                        size: 20, color: Color(0xFF0284C7)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.of(ctx).pop(),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: SelectableText(
                    content.trim().isEmpty
                        ? tr('No document uploaded yet.')
                        : content.trim(),
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.65,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(tr('Close')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppLanguage.instance,
      builder: (context, _) {
        final hasPrivacy =
            _privacyPreview.isNotEmpty || _privacyFileName.isNotEmpty;
        final hasTerms =
            _termsPreview.isNotEmpty || _termsFileName.isNotEmpty;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _settingsCardShell(
              icon: Icons.verified_user_outlined,
              title: tr('Privacy Policy'),
              badge: hasPrivacy ? tr('Active') : null,
              badgeSuccess: true,
              children: [
                Text(
                  _privacyFileName.isNotEmpty
                      ? 'Uploaded: $_privacyFileName'
                      : (_privacyPreview.isNotEmpty
                          ? 'Current .txt file is live (${_privacyPreview.length} characters).'
                          : 'Upload a .txt file to set the Privacy Policy.'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: _savingPrivacy
                              ? null
                              : _pickAndUploadPrivacyPolicy,
                          icon: _savingPrivacy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  hasPrivacy
                                      ? Icons.sync_rounded
                                      : Icons.upload_file_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            _savingPrivacy
                                ? tr('Uploading...')
                                : hasPrivacy
                                    ? tr('Replace Privacy Policy (.txt)')
                                    : tr('Upload Privacy Policy (.txt)'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: _privacyPreview.trim().isEmpty
                            ? null
                            : () => _showLegalPreviewDialog(
                                  tr('Privacy Policy'),
                                  _privacyPreview,
                                ),
                        icon: const Icon(Icons.visibility_outlined, size: 17),
                        label: Text(tr('Preview')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            _settingsCardShell(
              icon: Icons.description_outlined,
              title: tr('Terms & Conditions'),
              badge: hasTerms ? tr('Active') : null,
              badgeSuccess: true,
              children: [
                Text(
                  _termsFileName.isNotEmpty
                      ? 'Uploaded: $_termsFileName'
                      : (_termsPreview.isNotEmpty
                          ? 'Current .txt file is live (${_termsPreview.length} characters).'
                          : 'Upload a .txt file to set the Terms & Conditions.'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 44,
                        child: OutlinedButton.icon(
                          onPressed: (_loading || _savingTerms)
                              ? null
                              : _pickAndUploadTermsFile,
                          icon: _savingTerms
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Icon(
                                  hasTerms
                                      ? Icons.sync_rounded
                                      : Icons.upload_file_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            _savingTerms
                                ? tr('Uploading...')
                                : hasTerms
                                    ? tr('Replace Terms & Conditions (.txt)')
                                    : tr('Upload Terms & Conditions (.txt)'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: _termsPreview.trim().isEmpty
                            ? null
                            : () => _showLegalPreviewDialog(
                                  tr('Terms & Conditions'),
                                  _termsPreview,
                                ),
                        icon: const Icon(Icons.visibility_outlined, size: 17),
                        label: Text(tr('Preview')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
