import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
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
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              title: 'Padmashali Matrimony',
              trailing: OutlinedButton.icon(
                onPressed: () => showEditCompanyDetailsDialog(context),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit Content'),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoRow(Icons.person_outline_rounded, 'Name', c.companyName),
                  const SizedBox(height: 10),
                  _infoRow(Icons.phone_outlined, 'Phone', c.phone),
                  const SizedBox(height: 10),
                  _infoRow(Icons.location_on_outlined, 'Address', c.address),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    decoration: const BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(17)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.gavel_rounded,
                            size: 20, color: AppColors.primary),
                        SizedBox(width: 10),
                        Text(
                          'Terms & Conditions',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      c.termsSummary,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const Column(
              children: [
                Text(
                  'Made with',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                SizedBox(height: 6),
                Image(
                  image: ExactAssetImage('assets/images/bitnology_logo.png'),
                  height: 36,
                  fit: BoxFit.contain,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String label, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            text.isEmpty ? '—' : text,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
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
  final termsCtrl = TextEditingController(text: c.termsSummary);

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Edit Padmashali Matrimony Details'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addrCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: termsCtrl,
                maxLines: 4,
                decoration:
                    const InputDecoration(labelText: 'Terms & Conditions'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            try {
              await DemoStore.instance.updateCompanyDetailsRemote(
                c.copyWith(
                  companyName: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  address: addrCtrl.text.trim(),
                  termsSummary: termsCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            } catch (e) {
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text('Failed to save: $e')),
                );
              }
            }
          },
          child: const Text('Save'),
        ),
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
      animation: store,
      builder: (context, _) {
        final s = store.settings;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // App Configuration card
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'App Configuration',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _settingRow(
                          title: 'Expiry Reminder',
                          subtitle: 'Days before expiry to highlight accounts',
                          trailing: _pillDropdown<int>(
                            value: [3, 7, 10, 14].contains(s.reminderLeadDays)
                                ? s.reminderLeadDays
                                : 7,
                            items: const [
                              DropdownMenuItem(value: 3, child: Text('3 Days')),
                              DropdownMenuItem(value: 7, child: Text('7 Days')),
                              DropdownMenuItem(
                                  value: 10, child: Text('10 Days')),
                              DropdownMenuItem(
                                  value: 14, child: Text('14 Days')),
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
                        const Divider(height: 22, color: AppColors.border),
                        _settingRow(
                          title: 'Max Photos Per Profile',
                          subtitle: 'Limit across Admin and member uploads',
                          trailing: _pillDropdown<int>(
                            value: s.maxPhotosPerProfile.clamp(1, 10),
                            items: List.generate(
                              10,
                              (i) => DropdownMenuItem(
                                value: i + 1,
                                child: Text('${i + 1} photos'),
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
                        const Divider(height: 22, color: AppColors.border),
                        _settingRow(
                          title: 'Padmashali Matrimony Details',
                          subtitle: 'Edit Name, Phone, Address & Terms',
                          trailing: OutlinedButton(
                            onPressed: () =>
                                showEditCompanyDetailsDialog(context),
                            child: const Text('Edit'),
                          ),
                        ),
                        const Divider(height: 22, color: AppColors.border),
                        _settingRow(
                          title: 'Digital Signature',
                          subtitle: store.companyDetails.digitalSignatureUrl
                                  .isNotEmpty
                              ? 'Signature uploaded (shown on digital bills)'
                              : 'Required before generating digital bills',
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (store.companyDetails.digitalSignatureUrl
                                  .startsWith('http')) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.network(
                                    store.companyDetails.digitalSignatureUrl,
                                    width: 60,
                                    height: 28,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ] else if (store.companyDetails.digitalSignatureUrl
                                  .startsWith('data:')) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.memory(
                                    base64Decode(store
                                        .companyDetails.digitalSignatureUrl
                                        .split(';base64,')
                                        .last),
                                    width: 60,
                                    height: 28,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              OutlinedButton(
                                onPressed: () async {
                                  final file = await FilePicker.pickFile(
                                    type: FileType.image,
                                  );
                                  if (file == null) return;
                                  final bytes = await file.xFile.readAsBytes();
                                  try {
                                    await store.uploadDigitalSignatureRemote(
                                        bytes, file.name);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              'Digital signature uploaded successfully.'),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'Signature upload failed: $e')),
                                      );
                                    }
                                  }
                                },
                                child: Text(store.companyDetails
                                        .digitalSignatureUrl.isNotEmpty
                                    ? 'Change Signature'
                                    : 'Upload Signature'),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 22, color: AppColors.border),
                        _settingRow(
                          title: 'Admin Password',
                          subtitle: 'Change your Admin Portal password',
                          trailing: OutlinedButton(
                            onPressed: () => _showChangePasswordDialog(context),
                            child: const Text('Change'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Recent Activity Log card
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Recent Activity',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...store.activityLogs.take(8).map(
                              (log) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 7),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            log.action,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13.5,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${log.target} • ${formatDateTime(log.timestamp)}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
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
                const SizedBox(height: 16),

                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                  ),
                  onPressed: () async {
                    await ApiClient.instance.logout();
                    DemoStore.instance.clearAll();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Sign Out'),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveSettings(
      BuildContext context, dynamic nextSettings) async {
    try {
      await DemoStore.instance.updateSettingsRemote(nextSettings);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved to server.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update settings: $e')),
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
          title: const Text('Change Admin Password'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentCtrl,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Current Password'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New Password'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Confirm New Password'),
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
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (newCtrl.text.length < 8) {
                        setDialogState(() => error =
                            'New password must be at least 8 characters.');
                        return;
                      }
                      if (newCtrl.text != confirmCtrl.text) {
                        setDialogState(
                            () => error = 'New passwords do not match.');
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
                            const SnackBar(
                                content:
                                    Text('Password updated successfully.')),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          saving = false;
                          error = e.toString();
                        });
                      }
                    },
              child: const Text('Update'),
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
    return Row(
      children: [
        Expanded(
          child: Column(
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
          ),
        ),
        const SizedBox(width: 10),
        trailing,
      ],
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
