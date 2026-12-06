import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/demo_data.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/image_crop_dialog.dart';
import 'login_screen.dart';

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
                              tr('Padmashali Matrimony'),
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
                          onPressed: () => launchUrl(
                            Uri.parse('https://bitnology.in'),
                            mode: LaunchMode.externalApplication,
                          ),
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

void showEditCompanyDetailsDialog(BuildContext context) {
  final c = DemoStore.instance.companyDetails;
  final nameCtrl = TextEditingController(text: c.companyName);
  final phoneCtrl = TextEditingController(text: c.phone);
  final addrCtrl = TextEditingController(text: c.address);

  showDialog(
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
            try {
              await DemoStore.instance.updateCompanyDetailsRemote(
                c.copyWith(
                  companyName: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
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
        final c = store.companyDetails;
        final hasSig = c.digitalSignatureUrl.trim().isNotEmpty;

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

                // 0. App Language
                _sectionCard(
                  title: tr('App Language'),
                  children: [
                    _settingRow(
                      title: tr('App Language'),
                      subtitle: tr(
                          'Choose between English and Marathi for the Admin portal'),
                      trailing: _pillDropdown<String>(
                        value: AppLanguage.instance.code,
                        items: const [
                          DropdownMenuItem(
                            value: 'en',
                            child: Text('English'),
                          ),
                          DropdownMenuItem(
                            value: 'mr',
                            child: Text('मराठी (Marathi)'),
                          ),
                        ],
                        onChanged: (v) async {
                          if (v == null || v == AppLanguage.instance.code) {
                            return;
                          }
                          final targetLabel =
                              v == 'mr' ? 'मराठी (Marathi)' : 'English';
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(tr('Change Language?')),
                              content: Text(
                                '${tr('Are you sure you want to change the app language to')} $targetLabel?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: Text(tr('Cancel')),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text(tr('Confirm')),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await AppLanguage.instance.setLanguage(v);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1. App Configuration
                _sectionCard(
                  title: tr('App Configuration'),
                  children: [
                    _settingRow(
                      title: tr('Expiry Reminder'),
                      subtitle: tr('Days before expiry to highlight accounts'),
                      trailing: _pillDropdown<int>(
                        value: [3, 7, 10, 14].contains(s.reminderLeadDays)
                            ? s.reminderLeadDays
                            : 7,
                        items: [
                          DropdownMenuItem(value: 3, child: Text('3 ${tr('Days')}')),
                          DropdownMenuItem(value: 7, child: Text('7 ${tr('Days')}')),
                          DropdownMenuItem(value: 10, child: Text('10 ${tr('Days')}')),
                          DropdownMenuItem(value: 14, child: Text('14 ${tr('Days')}')),
                        ],
                        onChanged: (v) async {
                          if (v != null) {
                            await _saveSettings(
                              context,
                              s.copyWith(reminderLeadDays: v),
                            );
                          }
                        },
                      ),
                    ),
                    const Divider(height: 24, color: AppColors.border),
                    _settingRow(
                      title: tr('Max Photos Per Profile'),
                      subtitle: tr('Limit across Admin and member uploads'),
                      trailing: _pillDropdown<int>(
                        value: s.maxPhotosPerProfile.clamp(1, 10),
                        items: List.generate(
                          10,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('${i + 1} ${tr('photos')}'),
                          ),
                        ),
                        onChanged: (v) async {
                          if (v != null) {
                            await _saveSettings(
                              context,
                              s.copyWith(maxPhotosPerProfile: v),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Digital Bill & Signature
                _sectionCard(
                  title: tr('Digital Bill & Signature'),
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr('Digital Signature'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    hasSig
                                        ? tr('Signature uploaded (shown on digital bills)')
                                        : tr('Required before generating digital bills'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: hasSig
                                    ? AppColors.successBg
                                    : const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: hasSig
                                      ? AppColors.success.withValues(alpha: 0.4)
                                      : const Color(0xFFFDE68A),
                                ),
                              ),
                              child: Text(
                                hasSig ? 'Uploaded' : 'Missing',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: hasSig
                                      ? AppColors.success
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: hasSig
                                    ? Align(
                                        alignment: Alignment.centerLeft,
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          onTap: () => _openSignatureFullScreen(
                                              context, c.digitalSignatureUrl),
                                          child: c.digitalSignatureUrl
                                                  .startsWith('http')
                                              ? Image.network(
                                                  c.digitalSignatureUrl,
                                                  height: 44,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (_, _, _) =>
                                                      Text(
                                                    tr('Signature preview unavailable'),
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                )
                                              : (c.digitalSignatureUrl
                                                      .startsWith('data:')
                                                  ? Image.memory(
                                                      base64Decode(c
                                                          .digitalSignatureUrl
                                                          .split(';base64,')
                                                          .last),
                                                      height: 44,
                                                      fit: BoxFit.contain,
                                                    )
                                                  : const SizedBox(height: 44)),
                                        ),
                                      )
                                    : Text(
                                        tr('No signature uploaded yet'),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 12),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final file = await FilePicker.pickFile(
                                    type: FileType.image,
                                  );
                                  if (file == null) return;
                                  final rawBytes = await file.xFile.readAsBytes();
                                  if (!context.mounted) return;
                                  final cropped = await showImageCropDialog(
                                    context,
                                    bytes: rawBytes,
                                    filename: file.name,
                                    title: 'Crop Signature',
                                  );
                                  if (cropped == null || !context.mounted) return;
                                  try {
                                    await store.uploadDigitalSignatureRemote(
                                        cropped.bytes, cropped.filename);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(tr(
                                              'Digital signature uploaded successfully.')),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                '${tr('Signature upload failed')}: $e')),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.upload_rounded, size: 18),
                                label: Text(hasSig
                                    ? tr('Change Signature')
                                    : tr('Upload Signature')),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 3. Security & Session
                _sectionCard(
                  title: tr('Security & Session'),
                  children: [
                    _settingRow(
                      title: tr('Admin Password'),
                      subtitle: tr('Change your Admin Portal password'),
                      trailing: OutlinedButton(
                        onPressed: () => _showChangePasswordDialog(context),
                        child: Text(tr('Change')),
                      ),
                    ),
                    const Divider(height: 24, color: AppColors.border),
                    SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFFFEF2F2),
                          foregroundColor: AppColors.danger,
                          side: BorderSide(
                            color: AppColors.danger.withValues(alpha: 0.4),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(tr('Confirm Sign Out')),
                              content: Text(
                                tr('Are you sure you want to sign out from the Admin portal?'),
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
                                  child: Text(tr('Sign Out')),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true || !context.mounted) return;
                          await ApiClient.instance.logout();
                          DemoStore.instance.clearAll();
                          if (!context.mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                            (_) => false,
                          );
                        },
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: Text(
                          tr('Sign Out'),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 4. Recent Activity
                _sectionCard(
                  title: tr('Recent Activity'),
                  badge: '${store.activityLogs.length}',
                  children: store.activityLogs.isEmpty
                      ? [
                          Text(
                            tr('No recent admin activity recorded.'),
                            style: const TextStyle(color: AppColors.textSecondary),
                          ),
                        ]
                      : store.activityLogs
                          .take(8)
                          .map(
                            (log) => Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          log.action,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          log.target,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    formatDateTime(log.timestamp),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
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

  void _showChangePasswordDialog(BuildContext context) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(tr('Change Admin Password')),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentCtrl,
                  obscureText: true,
                  decoration:
                      InputDecoration(labelText: tr('Current Password')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: tr('New Password')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration:
                      InputDecoration(labelText: tr('Confirm New Password')),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(error!,
                      style: const TextStyle(
                          color: AppColors.danger, fontSize: 12.5)),
                ],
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
                      if (newCtrl.text.length < 8) {
                        setDialogState(() => error =
                            tr('New password must be at least 8 characters.'));
                        return;
                      }
                      if (newCtrl.text != confirmCtrl.text) {
                        setDialogState(
                            () => error = tr('New passwords do not match.'));
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        await ApiClient.instance.changePassword(
                          currentPassword: currentCtrl.text,
                          newPassword: newCtrl.text,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content:
                                    Text(tr('Password updated successfully.'))),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          saving = false;
                          error = e.toString();
                        });
                      }
                    },
              child: Text(tr('Update')),
            ),
          ],
        ),
      ),
    );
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
