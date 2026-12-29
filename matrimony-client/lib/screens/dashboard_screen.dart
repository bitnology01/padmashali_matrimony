import 'package:flutter/material.dart';

import '../services/client_store.dart';

import '../models/user_role.dart';
import '../services/app_language.dart';
import '../widgets/profile_grid_card.dart';
import 'profile_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.role,
    required this.currentUser,
    required this.grooms,
    required this.requests,
    required this.onSendRequest,
    required this.onRespondRequest,
  });

  final UserRole role;
  final ProfileModel currentUser;
  final List<ProfileModel> grooms;
  final List<MatchRequestModel> requests;
  final Future<void> Function(ProfileModel groom) onSendRequest;
  final Future<void> Function(String requestId, RequestStatus status)
      onRespondRequest;

  RequestStatus? _requestStatusForProfile(String profileCode) {
    for (final req in requests) {
      if (req.profile.profileCode == profileCode) return req.status;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser.isDeactivated) {
      return RefreshIndicator(
        onRefresh: () => ClientStore.instance.loadAll(role),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 80),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Icon(
                      Icons.pause_circle_outline_rounded,
                      size: 34,
                      color: Color(0xFFB45309),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('Account Deactivated'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('Your account has been deactivated by admin. Contact the admin for activation.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (role == UserRole.bride) {
      return _BrideDashboardTabs(
        grooms: grooms,
        requests: requests,
        statusLookup: _requestStatusForProfile,
        onSendRequest: onSendRequest,
      );
    }

    final pendingGroomRequests = requests
        .where((r) => r.status == RequestStatus.pending)
        .toList();
    final acceptedGroomRequests = requests
        .where((r) => r.status == RequestStatus.accepted)
        .toList();

    return RefreshIndicator(
      onRefresh: () => ClientStore.instance.loadAll(role),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            tr("Admin suggested Bride's"),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        const SizedBox(height: 8),
        _PaginatedProfileGrid(
          profiles: pendingGroomRequests.map((r) => r.profile).toList(),
          emptyMessage: tr('No pending bride requests.'),
          shrinkWrap: true,
          onReviewTap: (bride) {
            final req = pendingGroomRequests.firstWhere(
              (r) => r.profile.profileCode == bride.profileCode,
            );
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfileDetailScreen(
                  profile: bride,
                  viewerRole: UserRole.groom,
                  requestStatus: req.status,
                  requestDate: req.requestDate,
                  responseDate: req.responseDate,
                  onRespond: (decision) => onRespondRequest(req.id, decision),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            tr('Your connected with'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        const SizedBox(height: 10),
        _PaginatedProfileGrid(
          profiles: acceptedGroomRequests.map((r) => r.profile).toList(),
          emptyMessage: tr('No accepted connections yet.'),
          shrinkWrap: true,
          onReviewTap: (bride) {
            final req = acceptedGroomRequests.firstWhere(
              (r) => r.profile.profileCode == bride.profileCode,
            );
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProfileDetailScreen(
                  profile: bride,
                  viewerRole: UserRole.groom,
                  requestStatus: req.status,
                  requestDate: req.requestDate,
                  responseDate: req.responseDate,
                  onRespond: (decision) => onRespondRequest(req.id, decision),
                ),
              ),
            );
          },
        ),
      ],
      ),
    );
  }
}

class _BrideDashboardTabs extends StatelessWidget {
  const _BrideDashboardTabs({
    required this.grooms,
    required this.requests,
    required this.statusLookup,
    required this.onSendRequest,
  });

  final List<ProfileModel> grooms;
  final List<MatchRequestModel> requests;
  final RequestStatus? Function(String profileCode) statusLookup;
  final Future<void> Function(ProfileModel groom) onSendRequest;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final acceptedProfiles = requests
        .where((r) => r.status == RequestStatus.accepted)
        .map((r) => r.profile)
        .toList();
    final pendingProfiles = requests
        .where(
          (r) =>
              r.status == RequestStatus.pending ||
              r.status == RequestStatus.adminPending,
        )
        .map((r) => r.profile)
        .toList();

    void openGroomDetail(ProfileModel groom) {
      MatchRequestModel? matchReq;
      for (final r in requests) {
        if (r.profile.profileCode == groom.profileCode) {
          matchReq = r;
          break;
        }
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProfileDetailScreen(
            profile: groom,
            viewerRole: UserRole.bride,
            requestStatus: matchReq?.status ?? statusLookup(groom.profileCode),
            requestDate: matchReq?.requestDate,
            responseDate: matchReq?.responseDate,
            onSendRequest: () => onSendRequest(groom),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              isScrollable: false,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              labelColor: colorScheme.primary,
              unselectedLabelColor: const Color(0xFF64748B),
              indicatorColor: colorScheme.primary,
              indicatorWeight: 3,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
              tabs: [
                Tab(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${tr('Added')} (${grooms.length})'),
                  ),
                ),
                Tab(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${tr('Accepted')} (${acceptedProfiles.length})'),
                  ),
                ),
                Tab(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('${tr('Pending')} (${pendingProfiles.length})'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _PaginatedProfileGrid(
                  profiles: grooms,
                  heading: tr('Available Grooms'),
                  emptyMessage: tr('No groom profiles added yet.'),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                  showLoadMoreFromServer: true,
                  onReviewTap: openGroomDetail,
                ),
                _PaginatedProfileGrid(
                  profiles: acceptedProfiles,
                  emptyMessage: tr('No accepted profiles yet.'),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                  onReviewTap: openGroomDetail,
                ),
                _PaginatedProfileGrid(
                  profiles: pendingProfiles,
                  emptyMessage: tr('No pending requests sent.'),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                  statusLookup: statusLookup,
                  onReviewTap: openGroomDetail,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaginatedProfileGrid extends StatefulWidget {
  const _PaginatedProfileGrid({
    required this.profiles,
    required this.emptyMessage,
    required this.onReviewTap,
    this.heading,
    this.statusLookup,
    this.showLoadMoreFromServer = false,
    this.shrinkWrap = false,
    this.padding = EdgeInsets.zero,
  });

  final List<ProfileModel> profiles;
  final String emptyMessage;
  final void Function(ProfileModel profile) onReviewTap;
  final String? heading;
  final RequestStatus? Function(String profileCode)? statusLookup;
  final bool showLoadMoreFromServer;
  final bool shrinkWrap;
  final EdgeInsetsGeometry padding;

  @override
  State<_PaginatedProfileGrid> createState() => _PaginatedProfileGridState();
}

class _PaginatedProfileGridState extends State<_PaginatedProfileGrid> {
  static const int _pageSize = 6;
  int _currentPage = 0;

  @override
  void didUpdateWidget(covariant _PaginatedProfileGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profiles.length != widget.profiles.length) {
      _currentPage = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.profiles.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text(widget.emptyMessage)),
      );
    }

    final totalPages = (widget.profiles.length / _pageSize).ceil();
    final safePage = _currentPage.clamp(0, totalPages - 1);
    final start = safePage * _pageSize;
    final end = (start + _pageSize).clamp(0, widget.profiles.length);
    final pageItems = widget.profiles.sublist(start, end);
    final showPagination = widget.profiles.length > _pageSize;

    final grid = GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: pageItems.length,
      itemBuilder: (context, index) {
        final profile = pageItems[index];
        return ProfileGridCard(
          profile: profile,
          statusBadge: widget.statusLookup?.call(profile.profileCode),
          onReviewTap: () => widget.onReviewTap(profile),
        );
      },
    );

    final paginationBar = showPagination
        ? Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: safePage > 0
                      ? () => setState(() => _currentPage = safePage - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left, size: 18),
                  label: const Text('Prev'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    'Page ${safePage + 1} of $totalPages',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0C4A6E),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: safePage < totalPages - 1
                      ? () => setState(() => _currentPage = safePage + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right, size: 18),
                  iconAlignment: IconAlignment.end,
                  label: const Text('Next'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          )
        : const SizedBox.shrink();

    if (widget.shrinkWrap) {
      return Padding(
        padding: widget.padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [grid, paginationBar],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: widget.padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.heading != null && widget.heading!.isNotEmpty) ...[
                  Text(
                    widget.heading!,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0C4A6E),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                grid,
                if (widget.showLoadMoreFromServer &&
                    ClientStore.instance.hasMoreGrooms) ...[
                  const SizedBox(height: 14),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: ClientStore.instance.isLoadingMoreGrooms
                          ? null
                          : () => ClientStore.instance.loadMoreGrooms(),
                      icon: ClientStore.instance.isLoadingMoreGrooms
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.expand_more_rounded, size: 18),
                      label: Text(
                        ClientStore.instance.isLoadingMoreGrooms
                            ? tr('Loading...')
                            : tr('Load More'),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (showPagination)
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Color(0xFFE0F2FE)),
                ),
              ),
              child: paginationBar,
            ),
          ),
      ],
    );
  }
}
