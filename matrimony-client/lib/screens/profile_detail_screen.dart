import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/client_store.dart';

class ProfileDetailScreen extends StatefulWidget {
  const ProfileDetailScreen({
    super.key,
    required this.profile,
    required this.viewerRole,
    this.requestStatus,
    this.requestDate,
    this.responseDate,
    this.onSendRequest,
    this.onRespond,
  });

  final ProfileModel profile;
  final UserRole viewerRole;
  final RequestStatus? requestStatus;
  final String? requestDate;
  final String? responseDate;
  final VoidCallback? onSendRequest;
  final void Function(RequestStatus status)? onRespond;

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  late int _currentPhotoIndex;
  late RequestStatus? _status;
  String? _requestDate;
  String? _responseDate;

  @override
  void initState() {
    super.initState();
    _currentPhotoIndex = widget.profile.primaryPhotoIndex;
    _status = widget.requestStatus;
    _requestDate = widget.requestDate;
    _responseDate = widget.responseDate;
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
                _requestDate = 'Just now';
                _responseDate = null;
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
                _responseDate = 'Just now';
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
                        (p.photos[_currentPhotoIndex % p.photos.length]
                                .startsWith('http://') ||
                            p.photos[_currentPhotoIndex % p.photos.length]
                                .startsWith('https://')))
                      Image.network(
                        p.photos[_currentPhotoIndex % p.photos.length],
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      )
                    else if (p.photos.isNotEmpty &&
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
          const SizedBox(height: 16),

          if (_status != null) ...[
            _ConnectionStatusCard(
              status: _status!,
              requestDate: _requestDate,
              responseDate: _responseDate,
            ),
            const SizedBox(height: 12),
          ],

          _SectionCard(
            title: '1. Basic Details',
            icon: Icons.person_outline,
            rows: [
              ('Name', _displayVal(p.fullName)),
              ('Gender', p.role == UserRole.bride ? 'Bride' : 'Groom'),
              ('Date of Birth', p.dob.isNotEmpty ? '${p.dob} (${p.age} yrs)' : '${p.age} yrs'),
              ('Height', _displayVal(p.height)),
              ('Weight', _displayVal(p.weight)),
              ('Marital Status', _displayVal(p.maritalStatus)),
              ('Mother Tongue', _displayVal(p.motherTongue)),
              ('Known Languages', _displayVal(p.knownLanguages)),
            ],
          ),
          _SectionCard(
            title: '2. Community',
            icon: Icons.groups_outlined,
            rows: [
              ('Religion', _displayVal(p.religion)),
              ('Caste', _displayVal(p.caste)),
              ('Gotra', _displayVal(p.gotra)),
            ],
          ),
          _SectionCard(
            title: '3. Horoscope',
            icon: Icons.auto_awesome_outlined,
            rows: [
              ('Time of Birth', _displayVal(p.timeOfBirth)),
              ('Place of Birth', _displayVal(p.placeOfBirth)),
              ('Rashi', _displayVal(p.rashi)),
              ('Nakshatra', _displayVal(p.nakshatra)),
              ('Pada', _displayVal(p.pada)),
              ('Manglik', _displayVal(p.manglik)),
              ('Graha Details', _displayVal(p.grahaDetails)),
            ],
          ),
          _SectionCard(
            title: '4. Education & Career',
            icon: Icons.work_outline,
            rows: [
              ('Qualification', _displayVal(p.education)),
              ('Occupation', _displayVal(p.occupation)),
              ('Company', _displayVal(p.employer)),
              ('Annual Income', _displayVal(p.annualIncome)),
            ],
          ),
          _SectionCard(
            title: '5. Family',
            icon: Icons.family_restroom_outlined,
            rows: [
              ('Father', _displayVal(p.fatherName)),
              ("Father's Age", _displayVal(p.fatherOccupation)),
              ('Mother', _displayVal(p.motherName)),
              ("Mother's Age", _displayVal(p.motherOccupation)),
              ('Brothers', _displayVal(p.brothers)),
              ('Brother Details', _displayVal(p.brotherDetails)),
              ('Sisters', _displayVal(p.sisters)),
              ('Sister Details', _displayVal(p.sisterDetails)),
              ('Native Place', _displayVal(p.nativePlace)),
            ],
          ),
          _SectionCard(
            title: '6. Lifestyle & Location',
            icon: Icons.location_on_outlined,
            rows: [
              ('Diet', _displayVal(p.diet)),
              ('Smoking', _displayVal(p.smoking)),
              ('Drinking', _displayVal(p.drinking)),
              ('Hobbies', _displayVal(p.hobbies)),
              ('City', _displayVal(p.city.isNotEmpty ? p.city : p.currentLocation)),
              ('State', _displayVal(p.state)),
              ('Country', _displayVal(p.country)),
              ('Willing to Relocate', _displayVal(p.willingToRelocate)),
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
      final hasAcceptedRequest = ClientStore.instance.requests
          .any((r) => r.status == RequestStatus.accepted);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasAcceptedRequest) ...[
                Text(
                  'You have already accepted a request. Actions are disabled for other pending requests.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: hasAcceptedRequest
                          ? null
                          : () => _confirmRespond(RequestStatus.rejected),
                      icon: Icon(
                        Icons.close_rounded,
                        color: hasAcceptedRequest ? Colors.grey : Colors.red,
                      ),
                      label: Text(
                        'Reject',
                        style: TextStyle(
                          color: hasAcceptedRequest ? Colors.grey : Colors.red,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: hasAcceptedRequest ? Colors.grey : Colors.red,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: hasAcceptedRequest
                          ? null
                          : () => _confirmRespond(RequestStatus.accepted),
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
            ],
          ),
        ),
      );
    }

    return null;
  }
}

String _displayVal(String value) {
  final t = value.trim();
  return t.isEmpty ? '—' : t;
}

class _ConnectionStatusCard extends StatelessWidget {
  const _ConnectionStatusCard({
    required this.status,
    this.requestDate,
    this.responseDate,
  });

  final RequestStatus status;
  final String? requestDate;
  final String? responseDate;

  @override
  Widget build(BuildContext context) {
    final isAccepted = status == RequestStatus.accepted;
    final isRejected = status == RequestStatus.rejected;

    const successColor = Color(0xFF16A34A);
    const dangerColor = Color(0xFFDC2626);
    const mutedColor = Color(0xFF64748B);
    const borderColor = Color(0xFFCBD5E1);

    final Color lineColor = isAccepted
        ? successColor
        : isRejected
            ? dangerColor
            : borderColor;

    final Color stage2Color = isAccepted
        ? successColor
        : isRejected
            ? dangerColor
            : mutedColor;

    final String stage2Label = isAccepted
        ? 'Groom Accepted'
        : isRejected
            ? 'Groom Rejected'
            : 'Pending';

    final String stage2Sub =
        responseDate != null && responseDate!.trim().isNotEmpty
            ? responseDate!
            : (isAccepted || isRejected ? 'Responded' : 'Awaiting response');

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.timeline_rounded, size: 18, color: Color(0xFF0284C7)),
                SizedBox(width: 8),
                Text(
                  'Connection Status',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      color: successColor,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 3,
                      color: lineColor,
                    ),
                  ),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isAccepted
                          ? successColor
                          : isRejected
                              ? dangerColor
                              : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isAccepted
                            ? successColor
                            : isRejected
                                ? dangerColor
                                : mutedColor.withValues(alpha: 0.45),
                        width: 2,
                      ),
                    ),
                    child: isAccepted
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 15,
                          )
                        : isRejected
                            ? const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 15,
                              )
                            : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Request Sent (Bride)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: successColor,
                        ),
                      ),
                      Text(
                        requestDate != null && requestDate!.trim().isNotEmpty
                            ? requestDate!
                            : 'Sent',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        stage2Label,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: stage2Color,
                        ),
                      ),
                      Text(
                        stage2Sub,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
              child: (photos[index].startsWith('http://') ||
                      photos[index].startsWith('https://'))
                  ? Image.network(photos[index], fit: BoxFit.contain)
                  : photos[index].startsWith('assets/')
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
