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

        final visitors = store.loggedInVisitors.where((v) {
          if (q.isEmpty) return true;
          return v.username.toLowerCase().contains(q) ||
              v.mobileNumber.toLowerCase().contains(q) ||
              'visitor'.contains(q);
        }).toList();
        final totalOnlineCount = loggedIn.length + visitors.length;

        return Scaffold(
          appBar: AppBar(
            title: Text(tr('Logged-In Users')),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.successBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      '$totalOnlineCount ${tr('Online')}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: tr('Search by name or ID'),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              )
                            : null,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => store.loadAllFromBackend(),
                  child: totalOnlineCount == 0
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 60),
                            Icon(
                              Icons.person_off_outlined,
                              size: 48,
                              color: AppColors.textSecondary
                                  .withValues(alpha: 0.5),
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
                              itemCount: totalOnlineCount,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                if (index < visitors.length) {
                                  final v = visitors[index];
                                  final isBusy =
                                      _busyUserIds.contains(v.userId);
                                  return Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border:
                                          Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 26,
                                          backgroundColor:
                                              const Color(0xFFE0F2FE),
                                          child: const Text(
                                            'VIS',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12,
                                              color: Color(0xFF0369A1),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    v.username,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                          0xFFE0F2FE),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              999),
                                                    ),
                                                    child: const Text(
                                                      'VISITOR',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color:
                                                            Color(0xFF0369A1),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                v.mobileNumber,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: isBusy
                                              ? null
                                              : () async {
                                                  setState(() => _busyUserIds
                                                      .add(v.userId));
                                                  try {
                                                    await store
                                                        .forceLogoutUserRemote(
                                                            v.userId);
                                                  } finally {
                                                    if (mounted) {
                                                      setState(() =>
                                                          _busyUserIds
                                                              .remove(v.userId));
                                                    }
                                                  }
                                                },
                                          icon: const Icon(Icons.logout_rounded,
                                              size: 16),
                                          label: Text(tr('Force Logout')),
                                        ),
                                      ],
                                    ),
                                  );
                                }
                                final p = loggedIn[index - visitors.length];
                                final isBusy = _busyUserIds.contains(p.userId);
                                final displayId = p.uniqueId.trim().isNotEmpty
                                    ? p.uniqueId.trim()
                                    : p.id;
                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          ProfileAvatar(
                                            profile: p,
                                            radius: 26,
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  p.fullName,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    height: 1.25,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Row(
                                                  children: [
                                                    StatusBadge(
                                                      label: p.gender ==
                                                              ProfileGender
                                                                  .bride
                                                          ? tr('Bride')
                                                          : tr('Groom'),
                                                      color: AppColors.primary,
                                                      backgroundColor: AppColors
                                                          .primaryContainer,
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Flexible(
                                                      child: Text(
                                                        'ID: $displayId',
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 13.5,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                          color: AppColors
                                                              .textSecondary,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      Divider(
                                        height: 24,
                                        thickness: 1,
                                        color: AppColors.border
                                            .withValues(alpha: 0.6),
                                      ),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  tr('Logged in'),
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w400,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  p.lastLoginAt != null
                                                      ? formatDateTime(
                                                          p.lastLoginAt!,
                                                          includeSeconds: false,
                                                        )
                                                      : '—',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w600,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppColors.danger,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 10),
                                              side: BorderSide(
                                                color: AppColors.danger
                                                    .withValues(alpha: 0.35),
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
                                                    child:
                                                        CircularProgressIndicator(
                                                            strokeWidth: 2),
                                                  )
                                                : const Icon(
                                                    Icons.logout_rounded,
                                                    size: 16),
                                            label: Text(
                                              tr('Logout'),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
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
