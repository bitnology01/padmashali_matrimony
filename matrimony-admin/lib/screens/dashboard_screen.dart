import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../utils/image_cache_helper.dart';
import '../widgets/common_widgets.dart';
import 'create_profile_flow.dart';
import 'profile_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  late final TabController _tabController =
      TabController(length: 2, vsync: this)
        ..addListener(() {
          if (!_tabController.indexIsChanging) {
            setState(() => _page = 0);
          }
        });
  String _query = '';
  Timer? _searchDebounce;
  int _page = 0;
  static const int _pageSize = 6;
  static const int _maxSearchCards = 12;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _openCreateFlow({
    ProfileGender? gender,
    bool startWithOcr = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateProfileFlowScreen(
          initialGender: gender,
          initialUseOcr: startWithOcr,
        ),
      ),
    );
  }

  void _openProfile(Profile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileDetailScreen(profileId: profile.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([store, AppLanguage.instance]),
      builder: (context, _) {
        final profiles = store.profiles;
        final bridesCount = store.brides.length;
        final groomsCount = store.grooms.length;

        final searchResults = _query.trim().isEmpty
            ? <Profile>[]
            : profiles.where((p) {
                final q = _query.toLowerCase();
                return p.uniqueId.toLowerCase().contains(q) ||
                    p.id.toLowerCase().contains(q) ||
                    p.fullName.toLowerCase().contains(q) ||
                    p.contactNumber.toLowerCase().contains(q);
              }).toList();

        final isSearching = _query.trim().isNotEmpty;
        final isInitialLoading = store.isLoading && profiles.isEmpty;
        final tabProfiles =
            _tabController.index == 0 ? store.brides : store.grooms;
        final totalPages =
            (tabProfiles.length / _pageSize).ceil().clamp(1, 999);
        final safePage = _page.clamp(0, totalPages - 1);
        final start = safePage * _pageSize;
        final pageItems = tabProfiles.skip(start).take(_pageSize).toList();

        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () => store.loadAllFromBackend(),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
            // Search Box (Profile ID, Name, or Mobile Number)
            TextField(
              controller: _searchController,
              onChanged: (v) {
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 150), () {
                  if (mounted) setState(() => _query = v);
                });
              },
              decoration: InputDecoration(
                hintText: tr('Search by Name or Mobile...'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchDebounce?.cancel();
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
            if (_query.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                searchResults.length > _maxSearchCards
                    ? '${tr('Search Results')} (${searchResults.length} — showing $_maxSearchCards)'
                    : '${tr('Search Results')} (${searchResults.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              if (searchResults.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    tr('No matching profiles found.'),
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                GridView.builder(
                  itemCount: searchResults.length > _maxSearchCards
                      ? _maxSearchCards
                      : searchResults.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 252,
                  ),
                  itemBuilder: (_, i) {
                    final p = searchResults[i];
                    return ProfileShowcaseCard(
                      profile: p,
                      onTap: () => _openProfile(p),
                    );
                  },
                ),
            ] else ...[
            const SizedBox(height: 16),

            // Quick Actions (PRD 6.2)
            Text(
              tr('Quick Actions'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _openCreateFlow(gender: ProfileGender.bride),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: Text(tr('Add Bride')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _openCreateFlow(gender: ProfileGender.groom),
                    icon: const Icon(Icons.person_add_rounded, size: 18),
                    label: Text(tr('Add Groom')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0369A1),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Count Cards: 1 row, 3 cards (Total Users, Total Brides, Total Grooms)
            if (isInitialLoading)
              const Row(
                children: [
                  Expanded(child: SkySkeletonBox(height: 82, borderRadius: 14)),
                  SizedBox(width: 10),
                  Expanded(child: SkySkeletonBox(height: 82, borderRadius: 14)),
                  SizedBox(width: 10),
                  Expanded(child: SkySkeletonBox(height: 82, borderRadius: 14)),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: KpiStatCard(
                      title: tr('Total Users'),
                      value: '${profiles.length}',
                      icon: Icons.people_outline_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KpiStatCard(
                      title: tr('Total Brides'),
                      value: '$bridesCount',
                      icon: Icons.female_rounded,
                      color: const Color(0xFF0284C7),
                      onTap: () => _tabController.animateTo(0),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KpiStatCard(
                      title: tr('Total Grooms'),
                      value: '$groomsCount',
                      icon: Icons.male_rounded,
                      color: const Color(0xFF0369A1),
                      onTap: () => _tabController.animateTo(1),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),

            // Profile Cards with sliding Brides / Grooms tabs (2 per row, 6 per page)
            Text(
              tr('Profiles'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 42,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: false,
                  padding: EdgeInsets.zero,
                  labelPadding: EdgeInsets.zero,
                  dividerColor: Colors.transparent,
                  splashBorderRadius: BorderRadius.circular(999),
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: [
                    Tab(text: '${tr('Brides')} ($bridesCount)'),
                    Tab(text: '${tr('Grooms')} ($groomsCount)'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (isInitialLoading)
              GridView.builder(
                itemCount: 6,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 252,
                ),
                itemBuilder: (_, __) => const ProfileShowcaseSkeletonCard(),
              )
            else
              GridView.builder(
                itemCount: pageItems.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 260,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 252,
                ),
                itemBuilder: (_, i) {
                  final p = pageItems[i];
                  return ProfileShowcaseCard(
                    profile: p,
                    onTap: () => _openProfile(p),
                  );
                },
              ),
              if (!isSearching) ...[
                const SizedBox(height: 16),
                PaginationBar(
                  currentPage: safePage,
                  totalPages: totalPages,
                  totalItems: tabProfiles.length,
                  startItem: tabProfiles.isEmpty ? 0 : start + 1,
                  endItem: start + pageItems.length,
                  onPageChanged: (p) => setState(() => _page = p),
                ),
              ],
            ],
            if (store.advertisements.isNotEmpty) ...[
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 12.0;
                  final cols =
                      ((constraints.maxWidth + spacing) / (260.0 + spacing))
                          .ceil()
                          .clamp(1, 12);
                  final colWidth =
                      (constraints.maxWidth - spacing * (cols - 1)) / cols;
                  final twoColWidth = cols >= 2
                      ? (colWidth * 2) + spacing
                      : constraints.maxWidth;
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: twoColWidth,
                      height: 260,
                      child: _AdminSponsoredAdsCard(ads: store.advertisements),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
              ),
      ),
    ],
  );
      },
    );
  }
}

class _AdminSponsoredAdsCard extends StatefulWidget {
  final List<AdvertisementItem> ads;

  const _AdminSponsoredAdsCard({required this.ads});

  @override
  State<_AdminSponsoredAdsCard> createState() => _AdminSponsoredAdsCardState();
}

class _AdminSponsoredAdsCardState extends State<_AdminSponsoredAdsCard> {
  int _idx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _AdminSponsoredAdsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ads.isEmpty) {
      _idx = 0;
    } else if (_idx >= widget.ads.length) {
      _idx = 0;
    }
    if (oldWidget.ads.length != widget.ads.length) {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.ads.length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || widget.ads.length <= 1) return;
      setState(() {
        _idx = (_idx + 1) % widget.ads.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openZoomDialog(BuildContext context, AdvertisementItem ad) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                color: const Color(0xFF0F172A),
                constraints: BoxConstraints(
                  maxWidth: 680,
                  maxHeight: MediaQuery.of(ctx).size.height * 0.85,
                ),
                child: ad.imageUrl.startsWith('data:')
                    ? Image.memory(
                        base64Decode(ad.imageUrl.split(';base64,').last),
                        fit: BoxFit.contain,
                      )
                    : cachedNetworkImage(
                        ad.imageUrl,
                        fit: BoxFit.contain,
                      ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: CircleAvatar(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0F172A),
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.ads.isEmpty) return const SizedBox.shrink();
    final safeIdx = _idx % widget.ads.length;
    final current = widget.ads[safeIdx];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.13),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openZoomDialog(context, current),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: const Color(0xFFF0F9FF),
                    child: current.imageUrl.startsWith('data:')
                        ? Image.memory(
                            base64Decode(
                                current.imageUrl.split(';base64,').last),
                            fit: BoxFit.contain,
                          )
                        : cachedNetworkImage(
                            (current.thumbnailUrl != null &&
                                    current.thumbnailUrl!.isNotEmpty)
                                ? current.thumbnailUrl!
                                : current.imageUrl,
                            fit: BoxFit.contain,
                            errorWidget: (_, __, ___) => const Center(
                              child: Icon(Icons.broken_image_outlined,
                                  color: AppColors.textSecondary),
                            ),
                          ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xB80F172A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Sponsored',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                  if (widget.ads.length > 1) ...[
                    Positioned(
                      left: 6,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: Material(
                          color: const Color(0xD90F172A),
                          shape: const CircleBorder(
                            side: BorderSide(
                                color: Color(0x40FFFFFF), width: 1),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => setState(() => _idx =
                                (safeIdx - 1 + widget.ads.length) %
                                    widget.ads.length),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.chevron_left_rounded,
                                  size: 18, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 6,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: Material(
                          color: const Color(0xD90F172A),
                          shape: const CircleBorder(
                            side: BorderSide(
                                color: Color(0x40FFFFFF), width: 1),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => setState(() =>
                                _idx = (safeIdx + 1) % widget.ads.length),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.chevron_right_rounded,
                                  size: 18, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      'Tap to view',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                  if (widget.ads.length > 1)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(widget.ads.length, (i) {
                        final active = i == safeIdx;
                        return GestureDetector(
                          onTap: () => setState(() => _idx = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(left: 4),
                            width: active ? 12 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFF0284C7)
                                  : const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        );
                      }),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
