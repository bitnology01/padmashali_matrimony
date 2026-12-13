import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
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
  int _page = 0;
  static const int _pageSize = 6;

  @override
  void dispose() {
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
      animation: store,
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
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: tr('Search by Name or Mobile...'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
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
            if (_query.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '${tr('Search Results')} (${searchResults.length})',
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
                  itemCount: searchResults.length,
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
            ],
          ],
        ),
              ),
      ),
      if (!isSearching)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            top: false,
            child: PaginationBar(
              currentPage: safePage,
              totalPages: totalPages,
              totalItems: tabProfiles.length,
              startItem: tabProfiles.isEmpty ? 0 : start + 1,
              endItem: start + pageItems.length,
              onPageChanged: (p) => setState(() => _page = p),
            ),
          ),
        ),
    ],
  );
      },
    );
  }
}
