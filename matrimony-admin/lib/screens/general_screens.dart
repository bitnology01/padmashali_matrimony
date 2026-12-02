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
              title: 'Company Details',
              trailing: OutlinedButton.icon(
                onPressed: () => _editCompanyDialog(context),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit Content'),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.companyName,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    c.tagline,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const Divider(height: 24),
                  _infoRow(Icons.phone_outlined, c.phone),
                  const SizedBox(height: 8),
                  _infoRow(Icons.email_outlined, c.email),
                  const SizedBox(height: 8),
                  _infoRow(Icons.location_on_outlined, c.address),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'Terms & Service Policy',
              child: Text(c.termsSummary),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: 'Privacy & Data Protection',
              child: Text(c.privacySummary),
            ),
          ],
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    );
  }

  void _editCompanyDialog(BuildContext context) {
    final c = DemoStore.instance.companyDetails;
    final nameCtrl = TextEditingController(text: c.companyName);
    final taglineCtrl = TextEditingController(text: c.tagline);
    final phoneCtrl = TextEditingController(text: c.phone);
    final emailCtrl = TextEditingController(text: c.email);
    final addrCtrl = TextEditingController(text: c.address);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit About Us Content'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Company Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: taglineCtrl,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'About Text / Tagline'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: addrCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Address'),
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
                    tagline: taglineCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    email: emailCtrl.text.trim(),
                    address: addrCtrl.text.trim(),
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
                // Admin profile header card
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings_rounded,
                            color: AppColors.primary,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Padmashali Admin',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${ApiClient.instance.username ?? "admin"} • Full Access',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: 'Active',
                          color: AppColors.success,
                          backgroundColor: AppColors.successBg,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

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
                          icon: Icons.calendar_month_outlined,
                          title: 'Default Subscription',
                          subtitle: 'Used when creating new accounts',
                          trailing: _pillDropdown<int>(
                            value: [3, 6, 12, 24]
                                    .contains(s.defaultSubscriptionMonths)
                                ? s.defaultSubscriptionMonths
                                : 12,
                            items: const [
                              DropdownMenuItem(
                                  value: 3, child: Text('3 Months')),
                              DropdownMenuItem(
                                  value: 6, child: Text('6 Months')),
                              DropdownMenuItem(
                                  value: 12, child: Text('12 Months')),
                              DropdownMenuItem(
                                  value: 24, child: Text('24 Months')),
                            ],
                            onChanged: (v) async {
                              if (v != null) {
                                await _saveSettings(
                                  context,
                                  s.copyWith(defaultSubscriptionMonths: v),
                                );
                              }
                            },
                          ),
                        ),
                        const Divider(height: 22, color: AppColors.border),
                        _settingRow(
                          icon: Icons.notifications_active_outlined,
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
                          icon: Icons.verified_user_outlined,
                          title: 'Require Groom Subscription',
                          subtitle:
                              'Require active subscription for Groom actions',
                          trailing: Switch(
                            value: s.requireGroomSubscription,
                            onChanged: (v) => _saveSettings(
                              context,
                              s.copyWith(requireGroomSubscription: v),
                            ),
                          ),
                        ),
                        const Divider(height: 22, color: AppColors.border),
                        _settingRow(
                          icon: Icons.photo_library_outlined,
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
                          icon: Icons.lock_reset_rounded,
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
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: AppColors.background,
                                        borderRadius: BorderRadius.circular(10),
                                        border:
                                            Border.all(color: AppColors.border),
                                      ),
                                      child: const Icon(
                                        Icons.history_rounded,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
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
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(width: 12),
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
