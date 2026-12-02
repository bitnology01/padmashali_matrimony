import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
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

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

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

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      appBar: AppBar(
        title: Text(_navItems[_selectedIndex].label),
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
      body: Row(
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
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Padmashali Matrimony',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Admin Portal',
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
                      item.label,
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
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Logout'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
