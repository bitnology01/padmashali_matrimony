import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'payments_screen.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen>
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
                    hintText: 'Search by Name or Mobile...',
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
                  tabs: const [
                    Tab(text: 'Active'),
                    Tab(text: 'Expiring Soon'),
                    Tab(text: 'Expired'),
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
                  _buildList(store, SubscriptionStatus.active),
                  _buildList(store, SubscriptionStatus.expiringSoon),
                  _buildList(store, SubscriptionStatus.expired),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildList(DemoStore store, SubscriptionStatus? statusFilter) {
    final items = store.profiles.where((p) {
      if (statusFilter != null &&
          p.effectiveSubscriptionStatus != statusFilter) {
        return false;
      }
      if (_query.trim().isNotEmpty) {
        final q = _query.toLowerCase();
        return p.fullName.toLowerCase().contains(q) ||
            p.contactNumber.toLowerCase().contains(q) ||
            p.username.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    if (items.isEmpty) {
      return const Center(
        child: Text(
          'No subscriptions in this category.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final p = items[index];
        final effectiveStatus = p.effectiveSubscriptionStatus;
        final daysLeft = p.daysRemaining;
        final daysLabel = daysLeft == 0
            ? 'Expires today'
            : daysLeft == 1
                ? '1 day left'
                : '$daysLeft days left';
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: p.primaryImageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                p.primaryImageUrl!,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                                errorBuilder: (_, __, ___) => Icon(
                                  p.gender == ProfileGender.bride
                                      ? Icons.person_3_rounded
                                      : Icons.person_rounded,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                              ),
                            )
                          : p.avatarAsset != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.asset(
                                    p.avatarAsset!,
                                    fit: BoxFit.cover,
                                    alignment: Alignment.topCenter,
                                  ),
                                )
                              : Icon(
                                  p.gender == ProfileGender.bride
                                      ? Icons.person_3_rounded
                                      : Icons.person_rounded,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 8,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Start: ${formatDate(p.subscriptionStart)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Expiry: ${formatDate(p.subscriptionExpiry)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (effectiveStatus ==
                                SubscriptionStatus.expiringSoon) ...[
                              const SizedBox(height: 6),
                              StatusBadge(
                                label: daysLabel,
                                color: AppColors.warning,
                                backgroundColor: AppColors.warningBg,
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (effectiveStatus != SubscriptionStatus.active) ...[
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (_) =>
                                  RecordPaymentDialog(initialProfileId: p.id),
                            );
                          },
                          child: const Text('Renew'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _range = 'Last 30 Days';

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final totalRevenue = store.payments
            .where((p) => p.status != PaymentStatus.refunded)
            .fold<double>(0, (sum, p) => sum + p.amount);
        final paidCount = store.payments
            .where((p) => p.status == PaymentStatus.paid)
            .length;
        final accepted = store.requests
            .where((r) => r.status == MatchRequestStatus.accepted)
            .length;
        final pending = store.requests
            .where((r) => r.status == MatchRequestStatus.pending)
            .length;
        final rejected = store.requests
            .where((r) => r.status == MatchRequestStatus.rejected)
            .length;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Reports & Statistics',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
                DropdownButton<String>(
                  value: _range,
                  items: const [
                    DropdownMenuItem(
                        value: 'Last 7 Days', child: Text('Last 7 Days')),
                    DropdownMenuItem(
                        value: 'Last 30 Days', child: Text('Last 30 Days')),
                    DropdownMenuItem(
                        value: 'This Quarter', child: Text('This Quarter')),
                    DropdownMenuItem(
                        value: 'All Time', child: Text('All Time')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _range = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: '1. Registrations Summary ($_range)',
              child: Column(
                children: [
                  _barRow('Total Profiles', store.profiles.length, 12,
                      AppColors.primary),
                  _barRow('Brides Registered', store.brides.length, 12,
                      const Color(0xFF0284C7)),
                  _barRow('Grooms Registered', store.grooms.length, 12,
                      const Color(0xFF0369A1)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: '2. Payments & Revenue ($_range)',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Net Collected Revenue: ₹${totalRevenue.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _barRow('Paid Receipts', paidCount, store.payments.length,
                      AppColors.success),
                  _barRow('Total Transactions', store.payments.length, 10,
                      AppColors.info),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              title: '3. Matchmaking Activity ($_range)',
              child: Column(
                children: [
                  _barRow('Accepted', accepted, store.requests.length,
                      AppColors.success),
                  _barRow('Pending', pending, store.requests.length,
                      AppColors.warning),
                  _barRow('Rejected', rejected, store.requests.length,
                      AppColors.danger),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _barRow(String label, int value, int max, Color color) {
    final ratio = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
              Text('$value',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.background,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
