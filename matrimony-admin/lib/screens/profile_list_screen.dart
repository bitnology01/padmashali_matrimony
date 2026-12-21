import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'profile_detail_screen.dart';

class ProfileListScreen extends StatefulWidget {
  final ProfileGender gender;

  const ProfileListScreen({super.key, required this.gender});

  @override
  State<ProfileListScreen> createState() => _ProfileListScreenState();
}

class _ProfileListScreenState extends State<ProfileListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  int _page = 0;
  static const int _pageSize = 6;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    final isBride = widget.gender == ProfileGender.bride;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final base = isBride ? store.brides : store.grooms;
        final filtered = base.where((p) {
          if (_query.trim().isNotEmpty) {
            final q = _query.toLowerCase();
            return p.fullName.toLowerCase().contains(q) ||
                p.uniqueId.toLowerCase().contains(q) ||
                p.id.toLowerCase().contains(q) ||
                p.contactNumber.toLowerCase().contains(q);
          }
          return true;
        }).toList()
          ..sort((a, b) {
            final ua = a.uniqueId.trim();
            final ub = b.uniqueId.trim();
            if (ua.isEmpty && ub.isEmpty) {
              return a.id.compareTo(b.id);
            }
            if (ua.isEmpty) return 1;
            if (ub.isEmpty) return -1;
            final na = int.tryParse(ua);
            final nb = int.tryParse(ub);
            if (na != null && nb != null) return na.compareTo(nb);
            return ua.toLowerCase().compareTo(ub.toLowerCase());
          });

        final totalPages =
            (filtered.length / _pageSize).ceil().clamp(1, 999);
        final safePage = _page.clamp(0, totalPages - 1);
        final start = safePage * _pageSize;
        final pageItems = filtered.skip(start).take(_pageSize).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() {
                  _query = v;
                  _page = 0;
                }),
                decoration: InputDecoration(
                  hintText: tr(isBride
                      ? 'Search Brides by name or mobile...'
                      : 'Search Grooms by name or mobile...'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _query = '';
                              _page = 0;
                            });
                          },
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: pageItems.isEmpty
                  ? Center(
                      child: Text(
                        tr('No profiles match your search.'),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: pageItems.length,
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 260,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        mainAxisExtent: 252,
                      ),
                      itemBuilder: (context, index) {
                        final p = pageItems[index];
                        return ProfileShowcaseCard(
                          profile: p,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProfileDetailScreen(profileId: p.id),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
            // Pagination bar (PRD 6.6)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: PaginationBar(
                currentPage: safePage,
                totalPages: totalPages,
                totalItems: filtered.length,
                startItem: filtered.isEmpty ? 0 : start + 1,
                endItem: start + pageItems.length,
                onPageChanged: (p) => setState(() => _page = p),
              ),
            ),
          ],
        );
      },
    );
  }
}
