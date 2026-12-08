import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';
import '../utils/url_helper.dart';
import '../widgets/dashed_divider.dart';
import '../widgets/full_screen_photo_page.dart';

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
  final Future<void> Function()? onSendRequest;
  final Future<void> Function(RequestStatus status)? onRespond;

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  late int _currentPhotoIndex;
  late RequestStatus? _status;
  String? _requestDate;
  String? _responseDate;
  bool _isActionBusy = false;

  @override
  void initState() {
    super.initState();
    _currentPhotoIndex = widget.profile.primaryPhotoIndex > 0
        ? widget.profile.primaryPhotoIndex - 1
        : 0;
    _status = widget.requestStatus;
    _requestDate = widget.requestDate;
    _responseDate = widget.responseDate;
  }

  Future<void> _confirmSendRequest() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Send Match Request')),
        content: Text(
          'Send a match request to ${widget.profile.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Send Request')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isActionBusy = true);
    try {
      await widget.onSendRequest?.call();
      if (!mounted) return;
      setState(() {
        _status = RequestStatus.adminPending;
        _requestDate = 'Just now';
        _responseDate = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Request for ${widget.profile.fullName} sent to Admin for review',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send request: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  Future<void> _confirmRespond(RequestStatus decision) async {
    final actionLabel = decision == RequestStatus.accepted ? 'Accept' : 'Reject';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$actionLabel Request'),
        content: Text(
          'Are you sure you want to $actionLabel the request from ${widget.profile.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: decision == RequestStatus.accepted
                  ? Colors.green
                  : Colors.red,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(actionLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isActionBusy = true);
    try {
      await widget.onRespond?.call(decision);
      if (!mounted) return;
      setState(() {
        _status = decision;
        _responseDate = 'Just now';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Request ${decision.label.toLowerCase()} for ${widget.profile.fullName}',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update request: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final biodataPhoto = p.photos.isNotEmpty ? p.photos[0] : null;
    final galleryPhotos =
        p.photos.length > 1 ? p.photos.sublist(1) : const <String>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(p.fullName),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Photo Gallery Card (Profile & Personal photos only; Biodata is separate below)
          InkWell(
            onTap: galleryPhotos.isEmpty
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _ProfileFullViewPhotoPage(
                          profile: p,
                          initialIndex:
                              _currentPhotoIndex % galleryPhotos.length,
                        ),
                      ),
                    );
                  },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 270,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (galleryPhotos.isNotEmpty &&
                        (galleryPhotos[_currentPhotoIndex % galleryPhotos.length]
                                .startsWith('http://') ||
                            galleryPhotos[_currentPhotoIndex % galleryPhotos.length]
                                .startsWith('https://')))
                      Image.network(
                        galleryPhotos[_currentPhotoIndex % galleryPhotos.length],
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const Center(child: CircularProgressIndicator());
                        },
                        errorBuilder: (_, _, _) => Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircleAvatar(
                                radius: 40,
                                backgroundColor: p.avatarColor,
                                child: Text(
                                  p.initials,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Image unavailable',
                                style: TextStyle(color: Color(0xFF475569)),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (galleryPhotos.isNotEmpty &&
                        galleryPhotos[_currentPhotoIndex % galleryPhotos.length]
                            .startsWith('assets/'))
                      Image.asset(
                        galleryPhotos[_currentPhotoIndex % galleryPhotos.length],
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                      )
                    else
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 44,
                              backgroundColor: p.avatarColor,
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
                              galleryPhotos.isNotEmpty
                                  ? galleryPhotos[
                                      _currentPhotoIndex % galleryPhotos.length]
                                  : 'No Photo',
                              style: const TextStyle(
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (galleryPhotos.isNotEmpty)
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
                    if (galleryPhotos.length > 1)
                      Positioned(
                        bottom: 12,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(galleryPhotos.length, (i) {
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
          const SizedBox(height: 14),

          // Quick Profile Summary Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        p.fullName,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _QuickPill(tr(p.role == UserRole.bride ? 'Bride' : 'Groom')),
                    _QuickPill('${p.age} yrs'),
                    if (p.height.isNotEmpty) _QuickPill(p.height),
                    if (p.maritalStatus.isNotEmpty)
                      _QuickPill(p.maritalStatus),
                  ],
                ),
                if (p.occupation.isNotEmpty ||
                    p.city.isNotEmpty ||
                    p.currentLocation.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    [
                      p.occupation,
                      p.city.isNotEmpty ? p.city : p.currentLocation,
                    ].where((e) => e.trim().isNotEmpty).join(' • '),
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (_status != null) ...[
            _ConnectionStatusCard(
              status: _status!,
              requestDate: _requestDate,
              responseDate: _responseDate,
            ),
            const SizedBox(height: 12),
          ],

          if (biodataPhoto != null && biodataPhoto.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.22),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withValues(alpha: 0.45),
                      border: Border(
                        bottom: BorderSide(
                          color: Theme.of(context)
                              .colorScheme
                              .primary
                              .withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          tr('Biodata').toUpperCase(),
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => FullScreenPhotoPage(
                            photo: biodataPhoto,
                            title: tr('Biodata'),
                            initials: p.initials,
                            color: p.avatarColor,
                            photoIndex: 1,
                            totalPhotos: 1,
                          ),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 68,
                            height: 84,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: (biodataPhoto.startsWith('http://') ||
                                      biodataPhoto.startsWith('https://'))
                                  ? Image.network(
                                      biodataPhoto,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.description_outlined,
                                        color: Color(0xFF64748B),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.description_outlined,
                                      color: Color(0xFF64748B),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tr('Biodata Document'),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  tr('Tap preview to view full screen'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.fullscreen_rounded,
                            color: Color(0xFF0284C7),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
              ("Father's Age", _displayVal(p.fatherAge)),
              ('Mother', _displayVal(p.motherName)),
              ("Mother's Age", _displayVal(p.motherAge)),
              ('Brothers', _displayVal(p.brothers)),
              ('Brother Details', _displayVal(p.brotherDetails)),
              ('Sisters', _displayVal(p.sisters)),
              ('Sister Details', _displayVal(p.sisterDetails)),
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
            ],
          ),
          _SectionCard(
            title: '7. Contact & Address',
            icon: Icons.contact_phone_outlined,
            rows: [
              ('Mobile Number', _displayVal(p.phone)),
              ('WhatsApp Number', _displayVal(p.whatsappNumber)),
              ('Email', _displayVal(p.email)),
              ('Address', _displayVal(p.addressLine)),
            ],
          ),
          _SocialLinksDetailCard(
            instagramUrl: p.instagramUrl,
            facebookUrl: p.facebookUrl,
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
            onPressed: _isActionBusy ? null : _confirmSendRequest,
            icon: _isActionBusy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.send_rounded),
            label: Text(
              _isActionBusy ? tr('Sending...') : tr('Send Match Request'),
            ),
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
                      onPressed: (hasAcceptedRequest || _isActionBusy)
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
                      onPressed: (hasAcceptedRequest || _isActionBusy)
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
    final isAdminPending = status == RequestStatus.adminPending;
    final isPending = status == RequestStatus.pending;
    final isAccepted = status == RequestStatus.accepted;
    final isRejected = status == RequestStatus.rejected;

    const successColor = Color(0xFF16A34A);
    const warningColor = Color(0xFFD97706);
    const dangerColor = Color(0xFFDC2626);
    const mutedColor = Color(0xFF64748B);
    const borderColor = Color(0xFFCBD5E1);

    final adminDone = !isAdminPending;
    final Color line1Color = isAdminPending ? warningColor : successColor;
    final Color line2Color = isAccepted
        ? successColor
        : isRejected
            ? dangerColor
            : isPending
                ? warningColor
                : borderColor;

    final Color adminColor = isAdminPending
        ? warningColor
        : (isRejected && responseDate != null && responseDate!.trim().isNotEmpty
            ? dangerColor
            : successColor);
    final String adminLabel = isAdminPending
        ? 'Admin Review'
        : (isPending || isAccepted)
            ? 'Admin Accepted'
            : 'Admin Processed';
    final String adminSub = isAdminPending
        ? 'Waiting for approval'
        : (responseDate != null && responseDate!.trim().isNotEmpty
            ? responseDate!
            : (isPending || isAccepted ? 'Approved' : 'Processed'));

    final Color stage3Color = isAccepted
        ? successColor
        : isRejected
            ? dangerColor
            : isPending
                ? warningColor
                : mutedColor;

    final String stage3Label = isAccepted
        ? 'Groom Accepted'
        : isRejected
            ? 'Rejected'
            : isPending
                ? 'With Groom'
                : 'Groom';

    final String stage3Sub =
        responseDate != null && responseDate!.trim().isNotEmpty
            ? responseDate!
            : isAdminPending
                ? 'Waiting for admin approval'
                : (isAccepted || isRejected ? 'Responded' : 'Awaiting Groom');

    Widget dot({
      required Color bg,
      required Color border,
      IconData? icon,
    }) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          border: Border.all(color: border, width: 2),
        ),
        child: icon != null ? Icon(icon, color: Colors.white, size: 14) : null,
      );
    }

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
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  dot(
                    bg: successColor,
                    border: successColor,
                    icon: Icons.check_rounded,
                  ),
                  Expanded(child: Container(height: 3, color: line1Color)),
                  dot(
                    bg: adminDone ? successColor : Colors.white,
                    border: adminColor,
                    icon: adminDone ? Icons.check_rounded : null,
                  ),
                  Expanded(child: Container(height: 3, color: line2Color)),
                  dot(
                    bg: isAccepted
                        ? successColor
                        : isRejected
                            ? dangerColor
                            : Colors.white,
                    border: stage3Color,
                    icon: isAccepted
                        ? Icons.check_rounded
                        : isRejected
                            ? Icons.close_rounded
                            : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bride Sent',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: successColor,
                        ),
                      ),
                      Text(
                        requestDate != null && requestDate!.trim().isNotEmpty
                            ? requestDate!
                            : 'Sent',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: mutedColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        adminLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: adminColor,
                        ),
                      ),
                      Text(
                        adminSub,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 10.5,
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
                        stage3Label,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: stage3Color,
                        ),
                      ),
                      Text(
                        stage3Sub,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 10.5,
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
    final borderColor = colorScheme.primary.withValues(alpha: 0.22);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  tr(title).toUpperCase(),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: colorScheme.onSurface,
                      ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                for (int i = 0; i < rows.length; i++) ...[
                  if (i > 0) const DashedDivider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            tr(rows[i].$1),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontSize: 13.5,
                                ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: Text(
                            tr(rows[i].$2),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: colorScheme.onSurface,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF334155),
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
    final photos = widget.profile.photos.length > 1
        ? widget.profile.photos.sublist(1)
        : const <String>[];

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
                  ? Image.network(
                      photos[index],
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 48,
                        ),
                      ),
                    )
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

class _SocialLinksDetailCard extends StatelessWidget {
  const _SocialLinksDetailCard({
    required this.instagramUrl,
    required this.facebookUrl,
  });

  final String instagramUrl;
  final String facebookUrl;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final borderColor = colorScheme.primary.withValues(alpha: 0.22);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              children: [
                Icon(Icons.public_rounded, size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  tr('8. Social Profiles').toUpperCase(),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: colorScheme.onSurface,
                      ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                _buildRow(context, 'Instagram', instagramUrl),
                const DashedDivider(),
                _buildRow(context, 'Facebook', facebookUrl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, String label, String url) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasUrl = url.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              tr(label),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 13.5,
                  ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: hasUrl
                ? InkWell(
                    onTap: () => openExternalProfileUrl(context, url),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            url.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: colorScheme.primary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.open_in_new,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                      ],
                    ),
                  )
                : Text(
                    '—',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: colorScheme.onSurface,
                        ),
                  ),
          ),
        ],
      ),
    );
  }
}
