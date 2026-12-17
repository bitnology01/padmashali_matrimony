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
import 'logged_in_users_screen.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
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
                            _infoRow(Icons.person_outline_rounded, 'Name',
                                c.companyName),
                            const Divider(height: 22, color: AppColors.border),
                            _infoRow(Icons.phone_outlined, 'Phone', c.phone),
                            const Divider(height: 22, color: AppColors.border),
                            _infoRow(Icons.location_on_outlined, 'Address',
                                c.address),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _LegalManagementSection(),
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
  final nameCtrl = TextEditingController(text: c.companyName);
  final phoneCtrl = TextEditingController(text: c.phone);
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
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: skyInputDecoration(tr('Name'))
                    .copyWith(labelText: tr('Name')),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: skyInputDecoration(tr('Phone'))
                    .copyWith(labelText: tr('Phone')),
              ),
              const SizedBox(height: 12),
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
            final nameVal = nameCtrl.text.trim();
            final phoneVal = phoneCtrl.text.trim();
            if (nameVal.isEmpty || phoneVal.isEmpty) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text(tr('Name and phone are required.')),
                ),
              );
              return;
            }
            try {
              await DemoStore.instance.updateCompanyDetailsRemote(
                c.copyWith(
                  companyName: nameVal,
                  phone: phoneVal,
                  address: addrCtrl.text.trim(),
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
  nameCtrl.dispose();
  phoneCtrl.dispose();
  addrCtrl.dispose();
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Widget _sectionCard({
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

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.settings;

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
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: Color(0xFF0C4A6E),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr('Manage app preferences, organization details, signature, and security.'),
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
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [

                // 1. App Configuration
                _sectionCard(
                  title: tr('App Configuration'),
                  children: [
                    _AppLinksEditor(
                      settings: s,
                      onSave: (next) => _saveSettings(context, next),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Recent Activity
                _sectionCard(
                  title: tr('Recent Activity'),
                  badge: '${store.activityLogs.length}',
                  children: [
                    Text(
                      tr('View all admin actions and export the activity log to Excel.'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const _ActivityLogsDetailScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.history_rounded, size: 18),
                        label: Text(
                          tr('See Recent Activity Log'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 4. Logged-In Users
                _sectionCard(
                  title: tr('Logged-In Users'),
                  badge:
                      '${store.profiles.where((p) => p.isLoggedIn && p.userId != null).length}',
                  children: [
                    Text(
                      tr('View currently logged-in members and force log out active sessions.'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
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
                        icon: const Icon(Icons.people_alt_outlined, size: 18),
                        label: Text(
                          tr('See Logged-In Users'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 5. Advertisements (up to 10 images)
                _sectionCard(
                  title: tr('Advertisements'),
                  badge: '${store.advertisements.length} / 10',
                  children: [
                    Text(
                      tr('Upload up to 10 advertisement images (A4 or banner) to display on the user dashboard.'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: store.advertisements.length >= 10
                            ? null
                            : () async {
                                final file = await FilePicker.pickFile(
                                  type: FileType.image,
                                );
                                if (file == null) return;
                                final bytes = await file.xFile.readAsBytes();
                                if (!context.mounted) return;
                                try {
                                  await store.uploadAdvertisementRemote(
                                      bytes, file.name);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(tr(
                                            'Advertisement image uploaded successfully.')),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            '${tr('Upload failed')}: $e'),
                                      ),
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.add_photo_alternate_outlined,
                            size: 18),
                        label: Text(
                          store.advertisements.length >= 10
                              ? tr('Maximum 10 Images Reached')
                              : tr('Add Advertisement Image'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (store.advertisements.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      ...List.generate(store.advertisements.length, (index) {
                        final ad = store.advertisements[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: () =>
                                    _openSignatureFullScreen(context, ad.imageUrl),
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: ad.imageUrl.startsWith('data:')
                                      ? Image.memory(
                                          base64Decode(ad.imageUrl
                                              .split(';base64,')
                                              .last),
                                          fit: BoxFit.contain,
                                        )
                                      : Image.network(
                                          ad.imageUrl,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, _, _) => const Icon(
                                            Icons.broken_image_outlined,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${tr('Ad')} #${index + 1}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tr('Tap image to preview'),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: tr('Replace'),
                                onPressed: () =>
                                    _confirmReplaceAd(context, store, ad, index),
                                icon: const Icon(
                                  Icons.swap_horiz_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                              IconButton(
                                tooltip: tr('Delete'),
                                onPressed: () =>
                                    _confirmDeleteAd(context, store, ad, index),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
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

  void _openSignatureFullScreen(BuildContext context, String sigUrl) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(tr('Digital Signature')),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5,
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: sigUrl.startsWith('http')
                    ? Image.network(sigUrl, fit: BoxFit.contain)
                    : (sigUrl.startsWith('data:')
                        ? Image.memory(
                            base64Decode(sigUrl.split(';base64,').last),
                            fit: BoxFit.contain,
                          )
                        : const SizedBox.shrink()),
              ),
            ),
          ),
        ),
      ),
    );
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
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _bitnologyCtrl =
        TextEditingController(text: widget.settings.bitnologyWebsiteUrl);
    _appLinkCtrl =
        TextEditingController(text: widget.settings.appDownloadLink);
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
  }

  @override
  void dispose() {
    _bitnologyCtrl.dispose();
    _appLinkCtrl.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _bitnologyCtrl.text.trim() != widget.settings.bitnologyWebsiteUrl ||
      _appLinkCtrl.text.trim() != widget.settings.appDownloadLink;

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

  Future<void> _confirmAndSave() async {
    if (!_isValidUrl(_bitnologyCtrl.text) || !_isValidUrl(_appLinkCtrl.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Please enter valid website URLs.'))),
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
      _bitnologyCtrl.text = nextBitnology;
      _appLinkCtrl.text = nextAppLink;
      await widget.onSave(
        widget.settings.copyWith(
          bitnologyWebsiteUrl: nextBitnology,
          appDownloadLink: nextAppLink,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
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
          keyboardType: TextInputType.url,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'https://padmashalimatrimony.in/app',
            prefixIcon: Icon(Icons.link_rounded, size: 18),
            isDense: true,
          ),
        ),
        if (_hasChanges) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _confirmAndSave,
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
        ],
      ],
    );
  }
}

class _ActivityLogsDetailScreen extends StatelessWidget {
  const _ActivityLogsDetailScreen();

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
      TextCellValue('Timestamp'),
    ]);

    for (final log in logs) {
      sheet.appendRow([
        TextCellValue(log.id),
        TextCellValue(log.adminUser),
        TextCellValue(log.action),
        TextCellValue(log.target),
        TextCellValue(formatDateTime(log.timestamp)),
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

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final logs = store.activityLogs;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Recent Activity Log')),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: TextButton.icon(
                  onPressed: () => _exportLogsExcel(context, logs),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(tr('Export Excel')),
                ),
              ),
            ],
          ),
          body: logs.isEmpty
              ? Center(
                  child: Text(
                    tr('No recent admin activity recorded.'),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: logs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final log = logs[index];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  log.action,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                formatDateTime(log.timestamp),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${tr('Target')}: ${log.target}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (log.adminUser.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              '${tr('Admin')}: ${log.adminUser}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        );
      },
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
  final TextEditingController _termsCtrl = TextEditingController();
  String _privacyFileName = '';
  String _privacyPreview = '';
  bool _loading = true;
  bool _savingPrivacy = false;
  bool _savingTerms = false;

  @override
  void initState() {
    super.initState();
    _loadLegal();
  }

  @override
  void dispose() {
    _termsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLegal() async {
    try {
      final data = await ApiClient.instance.fetchLegalDocuments();
      if (!mounted) return;
      setState(() {
        _termsCtrl.text = (data['terms_and_conditions'] ?? '').toString();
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

  Future<void> _saveTermsAndConditions() async {
    final text = _termsCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Terms & Conditions content cannot be empty.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Terms & Conditions?'),
        content: const Text(
          'This will update the Terms & Conditions page content for all users. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes, Save'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _savingTerms = true);
    try {
      await ApiClient.instance.updateTermsAndConditions(text);
      if (!mounted) return;
      setState(() => _savingTerms = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Terms & Conditions updated successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingTerms = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update Terms & Conditions: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Privacy Policy (.txt File)'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _privacyFileName.isNotEmpty
                    ? 'Uploaded: $_privacyFileName'
                    : (_privacyPreview.isNotEmpty
                        ? 'Current Privacy Policy is active (${_privacyPreview.length} chars).'
                        : 'Upload a .txt file to set the Privacy Policy.'),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed:
                      _savingPrivacy ? null : _pickAndUploadPrivacyPolicy,
                  icon: _savingPrivacy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_file_rounded, size: 18),
                  label: Text(
                    _savingPrivacy
                        ? tr('Uploading...')
                        : tr('Upload Privacy Policy (.txt)'),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('Terms & Conditions'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                TextField(
                  controller: _termsCtrl,
                  maxLines: 6,
                  minLines: 4,
                  decoration: InputDecoration(
                    hintText: tr('Enter Terms & Conditions content...'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: (_loading || _savingTerms)
                      ? null
                      : _saveTermsAndConditions,
                  icon: _savingTerms
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 18),
                  label: Text(
                    _savingTerms
                        ? tr('Saving...')
                        : tr('Save Terms & Conditions'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
