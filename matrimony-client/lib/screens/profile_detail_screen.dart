import 'package:flutter/material.dart';

import '../models/user_role.dart';

class ProfileDetailScreen extends StatefulWidget {
  const ProfileDetailScreen({
    super.key,
    required this.profile,
    required this.viewerRole,
    this.requestStatus,
    this.onSendRequest,
    this.onRespond,
  });

  final ProfileModel profile;
  final UserRole viewerRole;
  final RequestStatus? requestStatus;
  final VoidCallback? onSendRequest;
  final void Function(RequestStatus status)? onRespond;

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  late int _currentPhotoIndex;
  late RequestStatus? _status;

  @override
  void initState() {
    super.initState();
    _currentPhotoIndex = widget.profile.primaryPhotoIndex;
    _status = widget.requestStatus;
  }

  void _confirmSendRequest() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send Match Request'),
        content: Text(
          'Send a match request to ${widget.profile.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _status = RequestStatus.pending;
              });
              widget.onSendRequest?.call();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Request sent to ${widget.profile.fullName}'),
                ),
              );
            },
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
  }

  void _confirmRespond(RequestStatus decision) {
    final actionLabel = decision == RequestStatus.accepted ? 'Accept' : 'Reject';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$actionLabel Request'),
        content: Text(
          'Are you sure you want to $actionLabel the request from ${widget.profile.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: decision == RequestStatus.accepted
                  ? Colors.green
                  : Colors.red,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _status = decision;
              });
              widget.onRespond?.call(decision);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Request ${decision.label.toLowerCase()} for ${widget.profile.fullName}',
                  ),
                ),
              );
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(p.fullName),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Photo Gallery Card (Max 3 photos per PRD)
          InkWell(
            onTap: p.photos.isEmpty
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _ProfileFullViewPhotoPage(
                          profile: p,
                          initialIndex:
                              _currentPhotoIndex % p.photos.length,
                        ),
                      ),
                    );
                  },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 220,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    p.avatarColor.withValues(alpha: 0.85),
                    p.avatarColor.withValues(alpha: 0.55),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (p.photos.isNotEmpty &&
                        p.photos[_currentPhotoIndex % p.photos.length]
                            .startsWith('assets/'))
                      Image.asset(
                        p.photos[_currentPhotoIndex % p.photos.length],
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      )
                    else
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 44,
                              backgroundColor: Colors.white24,
                              child: Text(
                                p.initials,
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              p.photos.isNotEmpty
                                  ? p.photos[
                                      _currentPhotoIndex % p.photos.length]
                                  : 'No Photo',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (p.photos.isNotEmpty)
                      const Positioned(
                        top: 12,
                        right: 12,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.black38,
                          child: Icon(
                            Icons.fullscreen_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    if (p.photos.length > 1)
                      Positioned(
                        bottom: 12,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(p.photos.length, (i) {
                            final active = i == _currentPhotoIndex;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _currentPhotoIndex = i),
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      active ? Colors.white : Colors.black38,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        active ? p.avatarColor : Colors.white,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Screenshot Protection Notice (PRD 7.4)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Privacy protected view • For matchmaking review only',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _SectionCard(
            title: 'Personal Details',
            icon: Icons.person_outline,
            rows: [
              ('Full Name', p.fullName),
              ('Age / DOB', '${p.age} yrs (${p.dob})'),
              ('Height', p.height),
              ('Marital Status', p.maritalStatus),
              ('Community', p.community),
              ('Mother Tongue', p.motherTongue),
              ('Native Place', p.nativePlace),
              ('Current Location', p.currentLocation),
            ],
          ),
          _SectionCard(
            title: 'Education & Occupation',
            icon: Icons.work_outline,
            rows: [
              ('Qualification', p.education),
              ('Institution', p.institution),
              ('Occupation', p.occupation),
              ('Employer', p.employer),
              ('Work Location', p.workLocation),
              ('Annual Income', p.annualIncome),
            ],
          ),
          _SectionCard(
            title: 'Family Details',
            icon: Icons.family_restroom_outlined,
            rows: [
              ('Father', '${p.fatherName} (${p.fatherOccupation})'),
              ('Mother', '${p.motherName} (${p.motherOccupation})'),
              ('Brothers', p.brothers),
              ('Sisters', p.sisters),
              ('Family Type', p.familyType),
              ('Family Location', p.familyLocation),
            ],
          ),
          _SectionCard(
            title: 'Partner Preferences',
            icon: Icons.favorite_border,
            rows: [
              ('Age Range', p.partnerAgeRange),
              ('Height Range', p.partnerHeightRange),
              ('Education', p.partnerEducation),
              ('Preferred Location', p.partnerLocation),
            ],
          ),
          _SectionCard(
            title: 'About & Hobbies',
            icon: Icons.notes_outlined,
            rows: [
              ('About Me', p.aboutMe),
              ('Hobbies', p.hobbies),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget? _buildBottomBar() {
    if (widget.viewerRole == UserRole.bride) {
      if (_status != null) return null;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _confirmSendRequest,
            icon: const Icon(Icons.send_rounded),
            label: const Text('Send Match Request'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      );
    }

    // Groom viewing an Assigned Bride
    if (_status == RequestStatus.pending) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _confirmRespond(RequestStatus.rejected),
                  icon: const Icon(Icons.close_rounded, color: Colors.red),
                  label: const Text(
                    'Reject',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _confirmRespond(RequestStatus.accepted),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Accept'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return null;
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.rows,
  });

  final String title;
  final IconData icon;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...rows.map(
              (row) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 125,
                      child: Text(
                        row.$1,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        row.$2,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileFullViewPhotoPage extends StatefulWidget {
  const _ProfileFullViewPhotoPage({
    required this.profile,
    required this.initialIndex,
  });

  final ProfileModel profile;
  final int initialIndex;

  @override
  State<_ProfileFullViewPhotoPage> createState() =>
      _ProfileFullViewPhotoPageState();
}

class _ProfileFullViewPhotoPageState extends State<_ProfileFullViewPhotoPage> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.profile.photos;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${widget.profile.fullName} (${_currentIndex + 1}/${photos.length})',
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: photos.length,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        itemBuilder: (context, index) {
          return Center(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: photos[index].startsWith('assets/')
                  ? Image.asset(photos[index], fit: BoxFit.contain)
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: AspectRatio(
                        aspectRatio: 3 / 4,
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                widget.profile.avatarColor,
                                const Color(0xFF0C4A6E),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person,
                                size: 160,
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                '${widget.profile.initials} • ${photos[index]}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}
