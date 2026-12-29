import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class LoggedInUsersScreen extends StatefulWidget {
  const LoggedInUsersScreen({super.key});

  @override
  State<LoggedInUsersScreen> createState() => _LoggedInUsersScreenState();
}

class _LoggedInUsersScreenState extends State<LoggedInUsersScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  final Set<int> _busyUserIds = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmAndLogout(
    BuildContext context,
    DemoStore store,
    Profile profile,
  ) async {
    final userId = profile.userId;
    if (userId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Force Logout Account?')),
        content: Text(
          trArgs(
            'Are you sure you want to log out {name} from their active session?',
            {'name': profile.fullName},
          ),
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
            child: Text(tr('Logout')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    setState(() => _busyUserIds.add(userId));
    try {
      await store.forceLogoutUserRemote(userId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              trArgs('{name} logged out.', {'name': profile.fullName}),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Logout failed')}: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busyUserIds.remove(userId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final q = _query.trim().toLowerCase();
        final loggedIn = store.profiles.where((p) {
          if (!p.isLoggedIn || p.userId == null) return false;
          if (q.isEmpty) return true;
          return p.fullName.toLowerCase().contains(q) ||
              p.uniqueId.toLowerCase().contains(q) ||
              p.id.toLowerCase().contains(q) ||
              p.username.toLowerCase().contains(q) ||
              p.contactNumber.toLowerCase().contains(q);
        }).toList()
          ..sort((a, b) {
            final ta = a.lastLoginAt;
            final tb = b.lastLoginAt;
            if (ta != null && tb != null) {
              final cmp = tb.compareTo(ta);
              if (cmp != 0) return cmp;
            } else if (tb != null) {
              return 1;
            } else if (ta != null) {
              return -1;
            }
            return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
          });

        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Logged-In Users')),
          ),
          body: Column(
            children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchCtrl,
                              onChanged: (v) => setState(() => _query = v),
                              decoration: InputDecoration(
                                hintText: tr('Search logged-in users...'),
                                prefixIcon:
                                    const Icon(Icons.search_rounded, size: 20),
                                suffixIcon: _query.isNotEmpty
                                    ? IconButton(
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          setState(() => _query = '');
                                        },
                                        icon: const Icon(Icons.close_rounded,
                                            size: 18),
                                      )
                                    : null,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.successBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.success.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Text(
                              '${loggedIn.length} ${tr('Online')}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => store.loadAllFromBackend(),
                child: loggedIn.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          const SizedBox(height: 60),
                          Icon(
                            Icons.person_off_outlined,
                            size: 48,
                            color:
                                AppColors.textSecondary.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            q.isEmpty
                                ? tr('No users are currently logged in.')
                                : tr('No logged-in users match your search.'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      )
                    : Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 920),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: loggedIn.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final p = loggedIn[index];
                              final isBusy = _busyUserIds.contains(p.userId);
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    ProfileAvatar(
                                      profile: p,
                                      radius: 22,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  p.fullName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              StatusBadge(
                                                label: p.gender ==
                                                        ProfileGender.bride
                                                    ? tr('Bride')
                                                    : tr('Groom'),
                                                color: AppColors.primary,
                                                backgroundColor:
                                                    AppColors.primaryContainer,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            p.uniqueId.trim().isNotEmpty
                                                ? p.uniqueId.trim()
                                                : '—',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.access_time_rounded,
                                                size: 13.5,
                                                color: AppColors.textSecondary,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  p.lastLoginAt != null
                                                      ? '${tr('Login')}: ${formatDateTime(p.lastLoginAt!, includeSeconds: true)}'
                                                      : '${tr('Login')}: —',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.danger,
                                        side: BorderSide(
                                          color: AppColors.danger
                                              .withValues(alpha: 0.4),
                                        ),
                                        shape: const StadiumBorder(),
                                      ),
                                      onPressed: isBusy
                                          ? null
                                          : () => _confirmAndLogout(
                                              context, store, p),
                                      icon: isBusy
                                          ? const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2),
                                            )
                                          : const Icon(Icons.logout_rounded,
                                              size: 16),
                                      label: Text(tr('Logout')),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
              ),
            ),
          ],
          ),
        );
      },
    );
  }
}
