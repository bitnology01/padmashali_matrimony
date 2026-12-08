import 'dart:async';

import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';
import 'dashboard_screen.dart';
import 'info_screen.dart';
import 'login_screen.dart';
import 'my_profile_screen.dart';
import 'notifications_screen.dart';
import 'payment_screen.dart';

class _NavDestination {
  const _NavDestination({
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    required this.role,
  });

  final UserRole role;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;
  Timer? _sessionCheckTimer;

  ClientStore get _store => ClientStore.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store.addListener(_onStoreChanged);
    if (_store.currentUser == null && !_store.isLoading) {
      _store.loadAll(widget.role);
    }
    _sessionCheckTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => ClientApiClient.instance.verifySession(),
    );
  }

  @override
  void dispose() {
    _sessionCheckTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ClientApiClient.instance.verifySession();
      if (!_store.isLoading) {
        _store.loadAll(widget.role);
      }
    }
  }

  void _onStoreChanged() {
    if (mounted) setState(() {});
  }

  List<_NavDestination> get _destinations => [
        _NavDestination(
          title: tr('Dashboard'),
          icon: Icons.dashboard_outlined,
        ),
        _NavDestination(
          title: tr('Your Profile'),
          icon: Icons.person_outline,
        ),
        _NavDestination(
          title: tr('Payment'),
          icon: Icons.payment_outlined,
        ),
        _NavDestination(
          title: tr('Info'),
          icon: Icons.info_outline,
        ),
      ];

  Future<void> _sendRequest(ProfileModel groom) async {
    try {
      await _store.sendMatchRequest(groom);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Match request sent to ${groom.fullName}.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send request: $e')),
        );
      }
    }
  }

  Future<void> _respondRequest(String requestId, RequestStatus status) async {
    try {
      await _store.respondToRequest(requestId, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request ${status.label.toLowerCase()}.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update request: $e')),
        );
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Confirm Logout')),
        content: Text(
          tr('Are you sure you want to logout from your account?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Logout')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ClientApiClient.instance.logout();
    _store.clearAll();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
      ),
      (_) => false,
    );
  }

  Future<void> _confirmAndSetLanguage(
    BuildContext sheetCtx,
    String code,
    String label,
  ) async {
    final lang = AppLanguage.instance;
    if (lang.code == code) {
      Navigator.pop(sheetCtx);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: sheetCtx,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Change Language?')),
        content: Text(
          '${tr('Are you sure you want to change the app language to')} $label?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Confirm')),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await lang.setLanguage(code);
      if (sheetCtx.mounted) Navigator.pop(sheetCtx);
    }
  }

  void _showLanguagePicker() {
    Navigator.of(context).pop();
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final lang = AppLanguage.instance;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Choose App Language'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0C4A6E),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selected: !lang.isMarathi,
                  selectedTileColor: const Color(0xFFE0F2FE),
                  leading: const Icon(Icons.language_rounded),
                  title: const Text('English'),
                  trailing: !lang.isMarathi
                      ? const Icon(Icons.check_circle_rounded,
                          color: Color(0xFF0284C7))
                      : null,
                  onTap: () => _confirmAndSetLanguage(ctx, 'en', 'English'),
                ),
                const SizedBox(height: 6),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selected: lang.isMarathi,
                  selectedTileColor: const Color(0xFFE0F2FE),
                  leading: const Icon(Icons.translate_rounded),
                  title: const Text('मराठी (Marathi)'),
                  trailing: lang.isMarathi
                      ? const Icon(Icons.check_circle_rounded,
                          color: Color(0xFF0284C7))
                      : null,
                  onTap: () =>
                      _confirmAndSetLanguage(ctx, 'mr', 'मराठी (Marathi)'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _selectIndex(int index) {
    setState(() => _selectedIndex = index);
    Navigator.of(context).pop();
    ClientApiClient.instance.verifySession();
    if (!_store.isLoading) {
      _store.loadAll(widget.role);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_store.isLoading && _store.currentUser == null) {
      return const _ClientDashboardSkeleton();
    }

    if (_store.currentUser == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 48,
                  color: Color(0xFF0284C7),
                ),
                const SizedBox(height: 12),
                Text(
                  _store.lastError ?? 'Could not load your account.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => _store.loadAll(widget.role),
                  child: const Text('Retry'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _handleLogout,
                  child: const Text('Back to Login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentUser = _store.currentUser!;
    final colorScheme = Theme.of(context).colorScheme;
    final unreadCount = _store.notifications.where((n) => !n.isRead).length;
    final firstName = currentUser.fullName.split(' ').first;

    final pages = [
      DashboardScreen(
        role: widget.role,
        currentUser: currentUser,
        grooms: _store.grooms,
        requests: _store.requests,
        onNavigateToBrowseOrAssigned: () => setState(() => _selectedIndex = 2),
        onNavigateToRequests: () => setState(() => _selectedIndex = 2),
        onSendRequest: _sendRequest,
        onRespondRequest: _respondRequest,
      ),
      MyProfileScreen(
        profile: currentUser,
        onUpdateProfile: (updated) {
          _store.updateMyProfile(updated);
        },
      ),
      PaymentScreen(currentUser: currentUser),
      InfoScreen(currentUser: currentUser),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Hi $firstName',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh'),
            onPressed: _store.isLoading
                ? null
                : () => _store.loadAll(widget.role),
            icon: _store.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NotificationsScreen(
                    notifications: _store.notifications,
                    onMarkRead: _store.markNotificationRead,
                    onMarkAllRead: _store.markAllNotificationsRead,
                  ),
                ),
              );
            },
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: Column(
          children: [
            _SidebarProfileHeader(
              user: currentUser,
              onTap: () => _selectIndex(1),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                itemCount: _destinations.length,
                itemBuilder: (context, index) {
                  final item = _destinations[index];
                  final isSelected = index == _selectedIndex;
                  return ListTile(
                    leading: Icon(item.icon),
                    title: Text(item.title),
                    selected: isSelected,
                    selectedTileColor: colorScheme.secondaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onTap: () => _selectIndex(index),
                  );
                },
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.language_rounded,
                  color: Color(0xFF0284C7)),
              title: Text(tr('Language')),
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  AppLanguage.instance.displayName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0C4A6E),
                  ),
                ),
              ),
              onTap: _showLanguagePicker,
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: Text(
                tr('Logout'),
                style: const TextStyle(color: Colors.red),
              ),
              onTap: _handleLogout,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
      body: pages[_selectedIndex],
    );
  }
}

class _SidebarProfileHeader extends StatelessWidget {
  const _SidebarProfileHeader({
    required this.user,
    required this.onTap,
  });

  final ProfileModel user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    const bannerHeight = 112.0;
    const avatarRadius = 42.0;

    return InkWell(
      onTap: onTap,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            SizedBox(
              height: topPadding + bannerHeight + avatarRadius,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  // Top Sky-Blue Banner
                  Container(
                    height: topPadding + bannerHeight,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF38BDF8),
                          Color(0xFF0284C7),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: topPadding - 10,
                          right: -24,
                          child: Transform.rotate(
                            angle: -0.45,
                            child: Container(
                              width: 110,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 16,
                          left: -20,
                          child: Transform.rotate(
                            angle: -0.45,
                            child: Container(
                              width: 90,
                              height: 30,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Overlapping Centered Circular Avatar
                  Positioned(
                    top: topPadding + bannerHeight - avatarRadius,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: avatarRadius - 4,
                        backgroundColor: user.avatarColor,
                        backgroundImage: _avatarImageProvider(user.primaryPhoto),
                        child: _avatarImageProvider(user.primaryPhoto) != null
                            ? null
                            : Text(
                                user.initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                user.fullName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                user.currentLocation,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

ImageProvider<Object>? _avatarImageProvider(String? photo) {
  if (photo == null || photo.isEmpty) return null;
  if (photo.startsWith('http://') || photo.startsWith('https://')) {
    return NetworkImage(photo);
  }
  if (photo.startsWith('assets/')) {
    return AssetImage(photo);
  }
  return null;
}

class _ClientDashboardSkeleton extends StatefulWidget {
  const _ClientDashboardSkeleton();

  @override
  State<_ClientDashboardSkeleton> createState() =>
      _ClientDashboardSkeletonState();
}

class _ClientDashboardSkeletonState extends State<_ClientDashboardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: _SkeletonBox(
          animation: _controller,
          width: 120,
          height: 20,
          radius: 8,
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _SkeletonBox(
              animation: _controller,
              width: 28,
              height: 28,
              radius: 14,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Center(
                    child: _SkeletonBox(
                      animation: _controller,
                      width: 78,
                      height: 14,
                      radius: 6,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _SkeletonBox(
                      animation: _controller,
                      width: 78,
                      height: 14,
                      radius: 6,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: _SkeletonBox(
                      animation: _controller,
                      width: 78,
                      height: 14,
                      radius: 6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.72,
              ),
              itemCount: 6,
              itemBuilder: (_, _) => Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE0F2FE)),
                ),
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _SkeletonBox(
                        animation: _controller,
                        width: double.infinity,
                        height: double.infinity,
                        radius: 18,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _SkeletonBox(
                      animation: _controller,
                      width: 110,
                      height: 14,
                      radius: 6,
                    ),
                    const SizedBox(height: 6),
                    _SkeletonBox(
                      animation: _controller,
                      width: 75,
                      height: 11,
                      radius: 5,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    required this.animation,
    required this.width,
    required this.height,
    required this.radius,
  });

  final Animation<double> animation;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, _) {
        final color = Color.lerp(
          const Color(0xFFE0F2FE),
          const Color(0xFFF0F9FF),
          animation.value,
        );
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radius),
          ),
        );
      },
    );
  }
}
