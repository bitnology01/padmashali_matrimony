import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/user_role.dart';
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

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;
  late ProfileModel _currentUser;
  late List<MatchRequestModel> _requests;
  late List<NotificationModel> _notifications;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.role == UserRole.bride
        ? DemoData.currentBride
        : DemoData.currentGroom;
    _requests = widget.role == UserRole.bride
        ? DemoData.initialBrideRequests()
        : DemoData.initialGroomRequests();
    _notifications = DemoData.initialNotifications(widget.role);
  }

  List<_NavDestination> get _destinations => [
        const _NavDestination(
          title: 'Dashboard',
          icon: Icons.dashboard_outlined,
        ),
        const _NavDestination(
          title: 'Your Profile',
          icon: Icons.person_outline,
        ),
        const _NavDestination(
          title: 'Payment',
          icon: Icons.payment_outlined,
        ),
        const _NavDestination(
          title: 'Info',
          icon: Icons.info_outline,
        ),
      ];

  void _sendRequest(ProfileModel groom) {
    final alreadySent = _requests.any(
      (r) => r.profile.profileCode == groom.profileCode,
    );
    if (alreadySent) return;

    setState(() {
      _requests = [
        MatchRequestModel(
          id: 'REQ-${210 + _requests.length}',
          profile: groom,
          requestDate: '30 Nov 2026',
          status: RequestStatus.pending,
        ),
        ..._requests,
      ];
      _notifications = [
        NotificationModel(
          id: 'N-${DateTime.now().millisecondsSinceEpoch}',
          title: 'Request Sent',
          message:
              'Your match request to ${groom.fullName} is pending.',
          timeAgo: 'Just now',
        ),
        ..._notifications,
      ];
    });
  }

  void _respondRequest(String requestId, RequestStatus status) {
    setState(() {
      _requests = _requests
          .map(
            (r) => r.id == requestId
                ? r.copyWith(status: status, responseDate: '30 Nov 2026')
                : r,
          )
          .toList();
    });
  }

  void _selectIndex(int index) {
    setState(() => _selectedIndex = index);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final unreadCount = _notifications.where((n) => !n.isRead).length;
    final firstName = _currentUser.fullName.split(' ').first;

    final pages = [
      DashboardScreen(
        role: widget.role,
        currentUser: _currentUser,
        grooms: DemoData.eligibleGrooms,
        requests: _requests,
        onNavigateToBrowseOrAssigned: () => setState(() => _selectedIndex = 2),
        onNavigateToRequests: () => setState(() => _selectedIndex = 2),
        onSendRequest: _sendRequest,
        onRespondRequest: _respondRequest,
      ),
      MyProfileScreen(
        profile: _currentUser,
        onUpdateProfile: (updated) {
          setState(() => _currentUser = updated);
        },
      ),
      PaymentScreen(currentUser: _currentUser),
      InfoScreen(currentUser: _currentUser),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Hi $firstName (${widget.role.label})',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NotificationsScreen(
                    notifications: _notifications,
                    onMarkRead: (id) {
                      setState(() {
                        _notifications = _notifications
                            .map(
                              (n) => n.id == id ? n.copyWith(isRead: true) : n,
                            )
                            .toList();
                      });
                    },
                    onMarkAllRead: () {
                      setState(() {
                        _notifications = _notifications
                            .map((n) => n.copyWith(isRead: true))
                            .toList();
                      });
                    },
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
              user: _currentUser,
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
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: const Text(
                'Switch Role / Logout',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                    builder: (_) => const LoginScreen(),
                  ),
                  (_) => false,
                );
              },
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
                        backgroundImage: user.primaryPhoto != null &&
                                user.primaryPhoto!.startsWith('assets/')
                            ? AssetImage(user.primaryPhoto!)
                            : null,
                        child: user.primaryPhoto != null &&
                                user.primaryPhoto!.startsWith('assets/')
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
