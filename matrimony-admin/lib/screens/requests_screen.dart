import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'profile_detail_screen.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late final TabController _tabController =
      TabController(length: 4, vsync: this);
  String _query = '';
  String? _busyRequestId;
  String? _busyAction;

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
                    hintText: tr('Search Bride or Groom name in connections...'),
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
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: AppColors.primary,
                  indicatorColor: AppColors.primary,
                  tabs: [
                    Tab(text: tr('Admin Review')),
                    Tab(text: tr('Pending')),
                    Tab(text: tr('Accepted')),
                    Tab(text: tr('Rejected')),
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
                  _buildList(store, MatchRequestStatus.adminPending),
                  _buildList(store, MatchRequestStatus.pending),
                  _buildList(store, MatchRequestStatus.accepted),
                  _buildList(store, MatchRequestStatus.rejected),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildList(DemoStore store, MatchRequestStatus? statusFilter) {
    final items = store.requests.where((r) {
      if (statusFilter != null && r.status != statusFilter) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.toLowerCase();
        return r.brideName.toLowerCase().contains(q) ||
            r.brideId.toLowerCase().contains(q) ||
            r.groomName.toLowerCase().contains(q) ||
            r.groomId.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    if (items.isEmpty) {
      return Center(
        child: Text(
          tr('No match requests in this category.'),
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => store.loadAllFromBackend(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final req = items[index];
        final brideProfile = store.getProfileById(req.brideId);
        final groomProfile = store.getProfileById(req.groomId);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (brideProfile != null && groomProfile != null)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 242,
                          child: ProfileShowcaseCard(
                            profile: brideProfile,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProfileDetailScreen(profileId: req.brideId),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 242,
                          child: ProfileShowcaseCard(
                            profile: groomProfile,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProfileDetailScreen(profileId: req.groomId),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                _ConnectionTimeline(req: req),
                if (req.status == MatchRequestStatus.adminPending) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            side: const BorderSide(color: AppColors.danger),
                          ),
                          onPressed: _busyRequestId == req.id
                              ? null
                              : () async {
                                  setState(() {
                                    _busyRequestId = req.id;
                                    _busyAction = 'reject';
                                  });
                                  try {
                                    await store.rejectMatchRequestRemote(req);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              tr('Request rejected by Admin.')),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(content: Text('Error: $e')),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        _busyRequestId = null;
                                        _busyAction = null;
                                      });
                                    }
                                  }
                                },
                          icon: (_busyRequestId == req.id &&
                                  _busyAction == 'reject')
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.danger,
                                  ),
                                )
                              : const Icon(Icons.close_rounded, size: 18),
                          label: Text(tr('Reject')),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busyRequestId == req.id
                              ? null
                              : () async {
                                  setState(() {
                                    _busyRequestId = req.id;
                                    _busyAction = 'process';
                                  });
                                  try {
                                    await store.processMatchRequestRemote(req);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              tr('Request forwarded to Groom.')),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(content: Text('Error: $e')),
                                      );
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        _busyRequestId = null;
                                        _busyAction = null;
                                      });
                                    }
                                  }
                                },
                          icon: (_busyRequestId == req.id &&
                                  _busyAction == 'process')
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: Text(
                            (_busyRequestId == req.id &&
                                    _busyAction == 'process')
                                ? tr('Processing...')
                                : tr('Process'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
      ),
    );
  }
}

class _ConnectionTimeline extends StatelessWidget {
  final MatchRequest req;

  const _ConnectionTimeline({required this.req});

  @override
  Widget build(BuildContext context) {
    final isAdminPending = req.status == MatchRequestStatus.adminPending;
    final isPending = req.status == MatchRequestStatus.pending;
    final isAccepted = req.status == MatchRequestStatus.accepted;
    final isRejected = req.status == MatchRequestStatus.rejected;

    final adminDone = !isAdminPending;
    final Color line1Color =
        isAdminPending ? AppColors.warning : AppColors.success;
    final Color line2Color = isAccepted
        ? AppColors.success
        : isRejected
            ? AppColors.danger
            : isPending
                ? AppColors.warning
                : AppColors.border;

    final Color adminColor =
        isAdminPending ? AppColors.warning : AppColors.success;
    final String adminLabel =
        isAdminPending ? tr('Admin Review') : tr('Admin Processed');

    final Color stage3Color = isAccepted
        ? AppColors.success
        : isRejected
            ? AppColors.danger
            : isPending
                ? AppColors.warning
                : AppColors.textSecondary;

    final String stage3Label = isAccepted
        ? tr('Groom Accepted')
        : isRejected
            ? tr('Rejected')
            : isPending
                ? tr('With Groom')
                : tr('Groom');

    final String stage3Sub = req.responseDate != null
        ? formatDateTime(req.responseDate!)
        : isAdminPending
            ? tr('Awaiting Admin')
            : tr('Awaiting Groom');

    Widget dot({
      required Color bg,
      required Color border,
      IconData? icon,
    }) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: 2),
        ),
        child: icon != null ? Icon(icon, color: Colors.white, size: 14) : null,
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              // Stage 1: Bride Sent
              dot(
                bg: AppColors.success,
                border: AppColors.success,
                icon: Icons.check_rounded,
              ),
              Expanded(child: Container(height: 3, color: line1Color)),
              // Stage 2: Admin (Mediator)
              dot(
                bg: adminDone ? AppColors.success : Colors.white,
                border: adminColor,
                icon: adminDone ? Icons.check_rounded : null,
              ),
              Expanded(child: Container(height: 3, color: line2Color)),
              // Stage 3: Groom
              dot(
                bg: isAccepted
                    ? AppColors.success
                    : isRejected
                        ? AppColors.danger
                        : Colors.white,
                border: stage3Color,
                icon: isAccepted
                    ? Icons.check_rounded
                    : isRejected
                        ? Icons.close_rounded
                        : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Bride Sent'),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                  Text(
                    formatDateTime(req.requestDate),
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    adminLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: adminColor,
                    ),
                  ),
                  Text(
                    tr('Mediator'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    stage3Label,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: stage3Color,
                    ),
                  ),
                  Text(
                    stage3Sub,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
