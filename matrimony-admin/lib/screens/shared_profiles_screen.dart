import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../utils/image_cache_helper.dart';
import '../widgets/common_widgets.dart';
import 'profile_detail_screen.dart';

class SharedProfilesScreen extends StatefulWidget {
  const SharedProfilesScreen({super.key});

  @override
  State<SharedProfilesScreen> createState() => _SharedProfilesScreenState();
}

class _SharedProfilesScreenState extends State<SharedProfilesScreen>
    with SingleTickerProviderStateMixin {
  String _search = '';
  bool _deleting = false;
  late final TabController _tabController =
      TabController(length: 3, vsync: this);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _confirmDeleteShare(
    BuildContext context,
    SharedProfileRecord item,
  ) async {
    if (_deleting) return;
    final sharedName =
        item.sharedProfile?.fullName ?? 'Profile #${item.sharedProfileId}';
    final recipientName =
        item.recipientProfile?.fullName ?? 'Profile #${item.recipientProfileId}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Remove Shared Profile?')),
        content: Text(
          'Remove $sharedName shared with $recipientName? $recipientName will no longer see full profile details.',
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
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await DemoStore.instance.deleteSharedProfileRemote(item.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Shared profile removed.'))),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to remove shared profile: $e')),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Widget _miniProfileCard(BuildContext context, Profile? profile, String fallbackLabel) {
    final imageUrl = profile?.primaryThumbnailUrl;
    final name = profile?.fullName ?? fallbackLabel;
    final uid = profile?.uniqueId.trim() ?? '';
    final code = uid.isNotEmpty ? uid : (profile?.id ?? '—');
    final initials = _initials(name);

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: profile == null
            ? null
            : () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProfileDetailScreen(profileId: profile.id),
                  ),
                );
              },
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: AppColors.primaryContainer,
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: imageUrl != null && imageUrl.isNotEmpty
                    ? cachedNetworkImage(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (_, _, _) => Text(
                          initials,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                      )
                    : Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0369A1),
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([store, AppLanguage.instance]),
      builder: (context, _) {
        final q = _search.trim().toLowerCase();
        final list = store.sharedProfiles.where((item) {
          if (q.isEmpty) return true;
          final sName = item.sharedProfile?.fullName.toLowerCase() ?? '';
          final sId = item.sharedProfile?.id.toLowerCase() ?? '';
          final sUid = item.sharedProfile?.uniqueId.toLowerCase() ?? '';
          final rName = item.recipientProfile?.fullName.toLowerCase() ?? '';
          final rId = item.recipientProfile?.id.toLowerCase() ?? '';
          final rUid = item.recipientProfile?.uniqueId.toLowerCase() ?? '';
          return sName.contains(q) ||
              sId.contains(q) ||
              sUid.contains(q) ||
              rName.contains(q) ||
              rId.contains(q) ||
              rUid.contains(q);
        }).toList();

        final pendingList = list
            .where((e) => e.status.toUpperCase() == 'PENDING' || e.status.isEmpty)
            .toList();
        final acceptedList =
            list.where((e) => e.status.toUpperCase() == 'ACCEPTED').toList();
        final rejectedList =
            list.where((e) => e.status.toUpperCase() == 'REJECTED').toList();

        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFBEE7FB),
                    Color(0xFFE0F2FE),
                  ],
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        tr('Profiles shared directly by Admin with users'),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0C4A6E),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        onChanged: (v) => setState(() => _search = v),
                        decoration: InputDecoration(
                          hintText: tr('Search by name or profile ID...'),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          labelColor: AppColors.primary,
                          unselectedLabelColor: const Color(0xFF0C4A6E),
                          indicatorColor: AppColors.primary,
                          indicatorWeight: 2.5,
                          dividerColor: Colors.transparent,
                          labelStyle: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                          tabs: [
                            Tab(text: tr('Pending')),
                            Tab(text: tr('Accepted')),
                            Tab(text: tr('Rejected')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildShareList(
                    context,
                    store,
                    pendingList,
                    tr('No pending shared profiles.'),
                  ),
                  _buildShareList(
                    context,
                    store,
                    acceptedList,
                    tr('No accepted shared profiles.'),
                  ),
                  _buildShareList(
                    context,
                    store,
                    rejectedList,
                    tr('No rejected shared profiles.'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildShareList(
    BuildContext context,
    DemoStore store,
    List<SharedProfileRecord> list,
    String emptyMessage,
  ) {
    return RefreshIndicator(
      onRefresh: () => store.loadAllFromBackend(),
      child: list.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 80),
                Center(
                  child: Text(
                    emptyMessage,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              itemCount: list.length,
              itemBuilder: (context, idx) {
                final item = list[idx];
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Card(
                      color: Colors.white,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _miniProfileCard(
                                  context,
                                  item.sharedProfile,
                                  'Profile #${item.sharedProfileId}',
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        color: AppColors.primary,
                                        size: 22,
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Shared to',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _miniProfileCard(
                                  context,
                                  item.recipientProfile,
                                  'Profile #${item.recipientProfileId}',
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                TextButton.icon(
                                  onPressed: _deleting
                                      ? null
                                      : () =>
                                          _confirmDeleteShare(context, item),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                  ),
                                  label: Text(
                                    tr('Delete'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'Shared on ${formatDate(item.sharedAt)}',
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                _statusBadge(item.status),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _statusBadge(String status) {
    final normalized = status.toUpperCase();
    final Color bg;
    final Color fg;
    final String label;
    if (normalized == 'ACCEPTED') {
      bg = const Color(0xFFDCFCE7);
      fg = const Color(0xFF166534);
      label = tr('Accepted');
    } else if (normalized == 'REJECTED') {
      bg = const Color(0xFFFEE2E2);
      fg = const Color(0xFF991B1B);
      label = tr('Rejected');
    } else {
      bg = const Color(0xFFFEF3C7);
      fg = const Color(0xFF92400E);
      label = tr('Pending');
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class SendProfileSelectScreen extends StatefulWidget {
  final Profile sharedProfile;

  const SendProfileSelectScreen({super.key, required this.sharedProfile});

  @override
  State<SendProfileSelectScreen> createState() => _SendProfileSelectScreenState();
}

class _SendProfileSelectScreenState extends State<SendProfileSelectScreen> {
  String _search = '';
  bool _sending = false;

  Future<void> _confirmAndShare(Profile recipient) async {
    if (_sending) return;
    final sourceUid = widget.sharedProfile.uniqueId.trim().isNotEmpty
        ? widget.sharedProfile.uniqueId.trim()
        : '—';
    final recUid = recipient.uniqueId.trim().isNotEmpty
        ? recipient.uniqueId.trim()
        : '—';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Share Profile?')),
        content: Text(
          'Share ${widget.sharedProfile.fullName} ($sourceUid) with ${recipient.fullName} ($recUid)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Share')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _sending = true);
    try {
      await DemoStore.instance.shareProfileRemote(
        sharedProfile: widget.sharedProfile,
        recipientProfile: recipient,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Shared ${widget.sharedProfile.fullName} with ${recipient.fullName}.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share profile: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    final isSourceGroom = widget.sharedProfile.gender == ProfileGender.groom;
    final targetGenderLabel = isSourceGroom ? 'Bride' : 'Groom';

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Select $targetGenderLabel')),
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([store, AppLanguage.instance]),
        builder: (context, _) {
          final pool = isSourceGroom ? store.brides : store.grooms;
          final alreadySharedIds = store.sharedProfiles
              .where((s) => s.sharedProfileId == widget.sharedProfile.backendId)
              .map((s) => s.recipientProfileId)
              .toSet();

          final q = _search.trim().toLowerCase();
          final filtered = pool.where((p) {
            if (p.accountStatus != AccountStatus.active) return false;
            if (q.isEmpty) return true;
            return p.fullName.toLowerCase().contains(q) ||
                p.id.toLowerCase().contains(q) ||
                p.uniqueId.toLowerCase().contains(q) ||
                p.city.toLowerCase().contains(q) ||
                p.occupation.toLowerCase().contains(q);
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: InputDecoration(
                        hintText: tr('Search $targetGenderLabel by name, ID, city...'),
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          tr('No matching profiles found.'),
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final p = filtered[idx];
                          final isShared =
                              p.backendId != null && alreadySharedIds.contains(p.backendId);
                          final imgUrl = p.primaryThumbnailUrl;
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(color: AppColors.border),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          color: AppColors.primaryContainer,
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: imgUrl != null && imgUrl.isNotEmpty
                                            ? cachedNetworkImage(
                                                imgUrl,
                                                fit: BoxFit.cover,
                                                errorWidget: (_, _, _) => const Icon(
                                                  Icons.person_outline,
                                                  color: AppColors.primary,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.person_outline,
                                                color: AppColors.primary,
                                              ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              p.fullName,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${p.uniqueId.trim().isNotEmpty ? p.uniqueId.trim() : '—'} • ${p.age} yrs${p.city.isNotEmpty ? ' • ${p.city}' : ''}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton.icon(
                                        onPressed: (_sending || isShared)
                                            ? null
                                            : () => _confirmAndShare(p),
                                        icon: Icon(
                                          isShared
                                              ? Icons.check_rounded
                                              : Icons.share_outlined,
                                          size: 16,
                                        ),
                                        label: Text(isShared ? tr('Shared') : tr('Share')),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
