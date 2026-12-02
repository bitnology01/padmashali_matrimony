import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'payments_screen.dart';

class ProfileDetailScreen extends StatelessWidget {
  final String profileId;

  const ProfileDetailScreen({super.key, required this.profileId});

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final profile = store.getProfileById(profileId);
        if (profile == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile Not Found')),
            body: const Center(
                child: Text(
                    'We couldn\'t find this profile. It may have been removed.')),
          );
        }

        final payments = store.paymentsForProfile(profile.id);
        final requests = store.requestsForProfile(profile.id);

        return Scaffold(
          appBar: AppBar(
            title: Text(profile.fullName),
            actions: [
              IconButton(
                tooltip: 'Edit Profile',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(profile: profile),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
              ),
              IconButton(
                tooltip: 'Delete Profile',
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded,
                              color: AppColors.danger),
                          SizedBox(width: 8),
                          Text('Are you sure?'),
                        ],
                      ),
                      content: Text(
                        'Are you sure you want to delete ${profile.fullName}? This action cannot be undone.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                          ),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Yes, Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true && context.mounted) {
                    store.deleteProfile(profile.id);
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${profile.fullName} deleted.'),
                      ),
                    );
                  }
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header summary card (30% left image, 70% right details)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Container(
                              height: 112,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF9CD4F0),
                                    Color(0xFFE0F2FE),
                                  ],
                                ),
                              ),
                              child: profile.avatarAsset != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Image.asset(
                                        profile.avatarAsset!,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.topCenter,
                                      ),
                                    )
                                  : Center(
                                      child: Icon(
                                        profile.gender == ProfileGender.bride
                                            ? Icons.person_3_rounded
                                            : Icons.person_rounded,
                                        size: 64,
                                        color: AppColors.primary,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 7,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.fullName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${profile.gender == ProfileGender.bride ? "Bride" : "Groom"} • ${profile.age} yrs • ${profile.height} • ${profile.maritalStatus}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${profile.occupation} • ${profile.currentLocation}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Photos (max 3)
                  SectionCard(
                    title: 'Photos (${profile.photos.length} / 3)',
                    trailing: TextButton.icon(
                      onPressed: profile.photos.length >= 3
                          ? null
                          : () {
                              final next = List<ProfilePhoto>.from(
                                  profile.photos)
                                ..add(ProfilePhoto(
                                  id: 'PH-${DateTime.now().millisecondsSinceEpoch}',
                                  label:
                                      'Photo ${profile.photos.length + 1}',
                                  isPrimary: profile.photos.isEmpty,
                                ));
                              store.updateProfile(
                                  profile.copyWith(photos: next));
                            },
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: const Text('Add Photo'),
                    ),
                    child: profile.photos.isEmpty
                        ? const Text('No photos uploaded yet.',
                            style: TextStyle(color: AppColors.textSecondary))
                        : Row(
                            children: List.generate(3, (idx) {
                              if (idx >= profile.photos.length) {
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                        right: idx < 2 ? 8 : 0),
                                    child: Container(
                                      height: 118,
                                      decoration: BoxDecoration(
                                        color: AppColors.background,
                                        borderRadius: BorderRadius.circular(10),
                                        border:
                                            Border.all(color: AppColors.border),
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.photo_outlined,
                                          size: 24,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }
                              final ph = profile.photos[idx];
                              return Expanded(
                                child: Padding(
                                  padding:
                                      EdgeInsets.only(right: idx < 2 ? 8 : 0),
                                  child: Container(
                                    height: 118,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: ph.isPrimary
                                            ? AppColors.primary
                                            : AppColors.border,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            width: double.infinity,
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryContainer,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: profile.avatarAsset != null
                                                ? ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    child: Image.asset(
                                                      profile.avatarAsset!,
                                                      fit: BoxFit.cover,
                                                      alignment:
                                                          Alignment.topCenter,
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.person_rounded,
                                                    size: 32,
                                                    color: AppColors.primary,
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                ph.isPrimary
                                                    ? 'Primary'
                                                    : ph.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: ph.isPrimary
                                                      ? AppColors.primary
                                                      : AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () {
                                                final next =
                                                    List<ProfilePhoto>.from(
                                                        profile.photos)
                                                      ..removeAt(idx);
                                                if (next.isNotEmpty &&
                                                    !next.any(
                                                        (x) => x.isPrimary)) {
                                                  next[0] = next[0]
                                                      .copyWith(isPrimary: true);
                                                }
                                                store.updateProfile(profile
                                                    .copyWith(photos: next));
                                              },
                                              child: const Icon(
                                                Icons.delete_outline_rounded,
                                                size: 16,
                                                color: AppColors.danger,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                  ),
                  const SizedBox(height: 12),

                  // 5 Profile Sections
                  SectionCard(
                    title: '1. Personal & Contact Details',
                    child: Column(
                      children: [
                        _kv('Username', profile.username),
                        _kv('Date of Birth',
                            '${formatDate(profile.dateOfBirth)} (${profile.age} yrs)'),
                        _kv('Community / Gotra', profile.communityDetails),
                        _kv('Mother Tongue', profile.motherTongue),
                        _kv('Native Place', profile.nativePlace),
                        _kv('Current Location', profile.currentLocation),
                        _kv('Contact Number', profile.contactNumber),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '2. Education & Occupation',
                    child: Column(
                      children: [
                        _kv('Qualification', profile.qualification),
                        _kv('Institution', profile.institution),
                        _kv('Occupation', profile.occupation),
                        _kv('Employer / Business', profile.employerOrBusiness),
                        _kv('Work Location', profile.workLocation),
                        _kv('Annual Income', profile.annualIncome),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '3. Family Details',
                    child: Column(
                      children: [
                        _kv('Father', profile.fatherNameAndOccupation),
                        _kv('Mother', profile.motherNameAndOccupation),
                        _kv('Brothers', profile.brothers),
                        _kv('Sisters', profile.sisters),
                        _kv('Family Type & Location',
                            profile.familyTypeAndLocation),
                        _kv('Notes', profile.familyNotes),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '4. Partner Preferences',
                    child: Column(
                      children: [
                        _kv('Age Range', profile.preferredAgeRange),
                        _kv('Height Range', profile.preferredHeightRange),
                        _kv('Education', profile.preferredEducation),
                        _kv('Occupation', profile.preferredOccupation),
                        _kv('Location', profile.preferredLocation),
                        _kv('Other', profile.preferredOther),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '5. Additional Details',
                    child: Column(
                      children: [
                        _kv('About Me', profile.aboutMe),
                        _kv('Hobbies', profile.hobbies),
                        _kv('Other Details', profile.otherDetails),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Payment History
                  SectionCard(
                    title: 'Payment History (${payments.length})',
                    trailing: IconButton.filled(
                      tooltip: 'Add Payment',
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (_) => RecordPaymentDialog(
                            initialProfileId: profile.id,
                          ),
                        );
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 20),
                    ),
                    child: payments.isEmpty
                        ? const Text('No payments recorded.',
                            style: TextStyle(color: AppColors.textSecondary))
                        : Column(
                            children: payments
                                .map((pay) => ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                          '${pay.receiptNumber} • ₹${pay.amount.toStringAsFixed(0)}'),
                                      subtitle: Text(
                                          '${paymentModeLabel(pay.paymentMode)} • ${formatDate(pay.paymentDate)}'),
                                      trailing: StatusBadge.payment(pay.status),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => PaymentDetailScreen(
                                                paymentId: pay.id),
                                          ),
                                        );
                                      },
                                    ))
                                .toList(),
                          ),
                  ),
                  const SizedBox(height: 12),

                  // Request History
                  SectionCard(
                    title: 'Match Request History (${requests.length})',
                    child: requests.isEmpty
                        ? const Text('No match requests yet.',
                            style: TextStyle(color: AppColors.textSecondary))
                        : Column(
                            children: requests.map((r) {
                              final bride = store.getProfileById(r.brideId);
                              final groom = store.getProfileById(r.groomId);
                              final rightRingColor =
                                  r.status == MatchRequestStatus.accepted
                                      ? AppColors.success
                                      : r.status == MatchRequestStatus.rejected
                                          ? AppColors.danger
                                          : AppColors.primary;
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 24),
                                      child: Row(
                                        children: [
                                          _ringCircle(
                                            profile: bride,
                                            fallbackName: r.brideName,
                                            ringColor: AppColors.success,
                                          ),
                                          Expanded(
                                            child: Container(
                                              height: 2.5,
                                              color: rightRingColor,
                                            ),
                                          ),
                                          _ringCircle(
                                            profile: groom,
                                            fallbackName: r.groomName,
                                            ringColor: rightRingColor,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _nodeLabels(
                                            name: r.brideName,
                                            subtitle: formatDate(r.requestDate),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _nodeLabels(
                                            name: r.groomName,
                                            subtitle: r.responseDate != null
                                                ? formatDate(r.responseDate!)
                                                : 'Pending',
                                            subtitleColor: r.status ==
                                                    MatchRequestStatus.pending
                                                ? AppColors.primary
                                                : AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _ringCircle({
    required Profile? profile,
    required String fallbackName,
    required Color ringColor,
  }) {
    final initials = fallbackName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
        .join();
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ringColor, width: 3),
      ),
      child: profile != null
          ? ProfileAvatar(profile: profile, radius: 22)
          : CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.primaryContainer,
              child: Text(
                initials,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }

  Widget _nodeLabels({
    required String name,
    required String subtitle,
    Color subtitleColor = AppColors.textSecondary,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: subtitleColor,
          ),
        ),
      ],
    );
  }

  Widget _kv(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  final Profile profile;

  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name =
      TextEditingController(text: widget.profile.fullName);
  late final TextEditingController _height =
      TextEditingController(text: widget.profile.height);
  late final TextEditingController _location =
      TextEditingController(text: widget.profile.currentLocation);
  late final TextEditingController _contact =
      TextEditingController(text: widget.profile.contactNumber);
  late final TextEditingController _qualification =
      TextEditingController(text: widget.profile.qualification);
  late final TextEditingController _occupation =
      TextEditingController(text: widget.profile.occupation);
  late final TextEditingController _income =
      TextEditingController(text: widget.profile.annualIncome);
  late final TextEditingController _familyNotes =
      TextEditingController(text: widget.profile.familyNotes);
  late final TextEditingController _aboutMe =
      TextEditingController(text: widget.profile.aboutMe);
  late final TextEditingController _adminRemarks =
      TextEditingController(text: widget.profile.adminRemarks);

  @override
  void dispose() {
    for (final c in [
      _name,
      _height,
      _location,
      _contact,
      _qualification,
      _occupation,
      _income,
      _familyNotes,
      _aboutMe,
      _adminRemarks,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final updated = widget.profile.copyWith(
      fullName: _name.text.trim(),
      height: _height.text.trim(),
      currentLocation: _location.text.trim(),
      contactNumber: _contact.text.trim(),
      qualification: _qualification.text.trim(),
      occupation: _occupation.text.trim(),
      annualIncome: _income.text.trim(),
      familyNotes: _familyNotes.text.trim(),
      aboutMe: _aboutMe.text.trim(),
      adminRemarks: _adminRemarks.text.trim(),
    );
    DemoStore.instance.updateProfile(updated);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile details saved.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit ${widget.profile.fullName}'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Save')),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                title: 'Edit Profile Fields',
                child: Column(
                  children: [
                    TextField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Full Name'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _height,
                            decoration:
                                const InputDecoration(labelText: 'Height'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _contact,
                            decoration: const InputDecoration(
                                labelText: 'Contact Number'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _location,
                      decoration:
                          const InputDecoration(labelText: 'Current Location'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _qualification,
                            decoration: const InputDecoration(
                                labelText: 'Qualification'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _occupation,
                            decoration:
                                const InputDecoration(labelText: 'Occupation'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _income,
                      decoration:
                          const InputDecoration(labelText: 'Annual Income'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _familyNotes,
                      maxLines: 2,
                      decoration:
                          const InputDecoration(labelText: 'Family Notes'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _aboutMe,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'About Me'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _adminRemarks,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Private Admin Remarks',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
