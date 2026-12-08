import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'dashboard_screen.dart';
import 'general_screens.dart';
import 'login_screen.dart';
import 'operations_screens.dart';
import 'payments_screen.dart';
import 'requests_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> with WidgetsBindingObserver {
  int _selectedIndex = 1;
  DateTime _lastTabRefresh = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final store = DemoStore.instance;
      if (!store.isLoading) {
        store.loadAllFromBackend();
      }
    }
  }

  static const List<({String label, IconData icon})> _navItems = [
    (label: 'Dashboard', icon: Icons.dashboard_outlined),
    (label: 'Connections', icon: Icons.favorite_border_rounded),
    (label: 'Payments', icon: Icons.receipt_long_outlined),
    (label: 'Subscriptions', icon: Icons.card_membership_outlined),
    (label: 'Reports', icon: Icons.bar_chart_rounded),
    (label: 'Settings', icon: Icons.settings_outlined),
    (label: 'About Us', icon: Icons.info_outline_rounded),
  ];

  void _selectIndex(int index) {
    setState(() => _selectedIndex = index);
    final store = DemoStore.instance;
    if (!store.isLoading &&
        DateTime.now().difference(_lastTabRefresh).inSeconds >= 30) {
      _lastTabRefresh = DateTime.now();
      store.loadAllFromBackend();
    }
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return DashboardScreen(onNavigateTab: _selectIndex);
      case 1:
        return const RequestsScreen();
      case 2:
        return const PaymentsScreen();
      case 3:
        return const SubscriptionsScreen();
      case 4:
        return const ReportsScreen();
      case 5:
        return const SettingsScreen();
      case 6:
        return const AboutUsScreen();
      default:
        return DashboardScreen(onNavigateTab: _selectIndex);
    }
  }

  void _openNotificationsPage() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;
    final store = DemoStore.instance;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(_navItems[_selectedIndex].label)),
        actions: [
          AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              return IconButton(
                tooltip: tr('Refresh'),
                onPressed: store.isLoading
                    ? null
                    : () => store.loadAllFromBackend(),
                icon: store.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              );
            },
          ),
          AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              final unread = store.unreadNotificationCount;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: tr('Notifications'),
                      onPressed: _openNotificationsPage,
                      icon: const Icon(Icons.notifications_outlined),
                    ),
                    if (unread > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      drawer: isWide
          ? null
          : Drawer(
              child: _SidebarContent(
                items: _navItems,
                selectedIndex: _selectedIndex,
                onSelect: (i) {
                  Navigator.pop(context);
                  _selectIndex(i);
                },
              ),
            ),
      body: Column(
        children: [
          AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              if (store.lastError == null) return const SizedBox.shrink();
              return MaterialBanner(
                backgroundColor: AppColors.dangerBg,
                content: Text(
                  store.lastError!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
                ),
                actions: [
                  TextButton(
                    onPressed: () => store.loadAllFromBackend(),
                    child: Text(tr('Retry')),
                  ),
                ],
              );
            },
          ),
          Expanded(
            child: Row(
              children: [
                if (isWide)
                  Container(
                    width: 230,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(right: BorderSide(color: AppColors.border)),
                    ),
                    child: _SidebarContent(
                      items: _navItems,
                      selectedIndex: _selectedIndex,
                      onSelect: _selectIndex,
                    ),
                  ),
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  final List<({String label, IconData icon})> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _SidebarContent({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final headerHeight = constraints.maxHeight * 0.30;
        return Column(
          children: [
            Container(
              height: headerHeight,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.primary,
                    Color(0xFF0369A1),
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('Padmashali Matrimony'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr('Admin Portal'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final selected = index == selectedIndex;
                  return ListTile(
                    dense: true,
                    selected: selected,
                    selectedTileColor: AppColors.primaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    leading: Icon(
                      item.icon,
                      color:
                          selected ? AppColors.primary : AppColors.textSecondary,
                    ),
                    title: Text(
                      tr(item.label),
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color:
                            selected ? AppColors.primary : AppColors.textPrimary,
                      ),
                    ),
                    onTap: () => onSelect(index),
                  );
                },
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                  ),
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(tr('Confirm Logout')),
                        content: Text(
                          tr('Are you sure you want to logout from the Admin portal?'),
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
                    await ApiClient.instance.logout();
                    DemoStore.instance.clearAll();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: Text(tr('Logout')),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('Notifications')),
        actions: [
          AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              return IconButton(
                tooltip: tr('Refresh'),
                onPressed: store.isLoading
                    ? null
                    : () => store.loadAllFromBackend(),
                icon: store.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              );
            },
          ),
          AnimatedBuilder(
            animation: store,
            builder: (context, _) {
              if (store.unreadNotificationCount == 0) {
                return const SizedBox.shrink();
              }
              return TextButton(
                onPressed: () => store.markAllNotificationsReadRemote(),
                child: Text(tr('Mark all read')),
              );
            },
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final items = store.notifications;
          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => store.loadAllFromBackend(),
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 160),
                      Center(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.notifications_none_rounded,
                              size: 48,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              tr('No notifications yet.'),
                              style: const TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final n = items[idx];
                      return Card(
                        color: n.isRead
                            ? Colors.white
                            : AppColors.primaryContainer.withValues(alpha: 0.45),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: n.isRead
                                ? AppColors.background
                                : AppColors.primaryContainer,
                            child: Icon(
                              n.isRead
                                  ? Icons.notifications_none_rounded
                                  : Icons.notifications_active_rounded,
                              color: n.isRead
                                  ? AppColors.textSecondary
                                  : AppColors.primary,
                            ),
                          ),
                          title: Text(
                            n.title,
                            style: TextStyle(
                              fontWeight:
                                  n.isRead ? FontWeight.w600 : FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${n.message}\n${formatDateTime(n.timestamp)}',
                          ),
                          isThreeLine: true,
                          onTap: n.isRead
                              ? null
                              : () => store.markNotificationReadRemote(n.id),
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
