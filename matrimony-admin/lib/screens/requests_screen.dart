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
      TabController(length: 3, vsync: this);
  String _query = '';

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
                  labelColor: AppColors.primary,
                  indicatorColor: AppColors.primary,
                  tabs: [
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

    return ListView.separated(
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
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ConnectionTimeline extends StatelessWidget {
  final MatchRequest req;

  const _ConnectionTimeline({required this.req});

  @override
  Widget build(BuildContext context) {
    final isAccepted = req.status == MatchRequestStatus.accepted;
    final isRejected = req.status == MatchRequestStatus.rejected;

    final Color lineColor = isAccepted
        ? AppColors.success
        : isRejected
            ? AppColors.danger
            : AppColors.border;

    final Color stage2Color = isAccepted
        ? AppColors.success
        : isRejected
            ? AppColors.danger
            : AppColors.textSecondary;

    final String stage2Label = isAccepted
        ? tr('Groom Accepted')
        : isRejected
            ? tr('Groom Rejected')
            : tr('Pending');

    final String stage2Sub = req.responseDate != null
        ? formatDateTime(req.responseDate!)
        : tr('Awaiting response');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            children: [
              // Stage 1: Request Sent (Bride) - always green & marked
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 15),
              ),
              Expanded(
                child: Container(
                  height: 3,
                  color: lineColor,
                ),
              ),
              // Stage 2: Groom Accepted (green), Rejected (red), or Pending (blank)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isAccepted
                      ? AppColors.success
                      : isRejected
                          ? AppColors.danger
                          : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isAccepted
                        ? AppColors.success
                        : isRejected
                            ? AppColors.danger
                            : AppColors.textSecondary.withValues(alpha: 0.45),
                    width: 2,
                  ),
                ),
                child: isAccepted
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 15)
                    : isRejected
                        ? const Icon(Icons.close_rounded,
                            color: Colors.white, size: 15)
                        : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Request Sent (Bride)'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                  Text(
                    formatDateTime(req.requestDate),
                    style: const TextStyle(
                      fontSize: 11.5,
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
                    stage2Label,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: stage2Color,
                    ),
                  ),
                  Text(
                    stage2Sub,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 11.5,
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
