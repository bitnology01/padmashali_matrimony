import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/backend_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'payments_screen.dart';

class ProfileDetailScreen extends StatefulWidget {
  final String profileId;

  const ProfileDetailScreen({super.key, required this.profileId});

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  final List<({Uint8List bytes, String filename})> _pendingPhotos = [];
  ({Uint8List bytes, String filename})? _pendingKundli;
  bool _savingMedia = false;

  bool get _hasPendingChanges =>
      _pendingPhotos.isNotEmpty || _pendingKundli != null;

  Future<void> _savePendingMedia(DemoStore store, Profile profile) async {
    if (!_hasPendingChanges || _savingMedia) return;
    setState(() => _savingMedia = true);
    try {
      for (final p in _pendingPhotos) {
        await store.uploadPhotoRemote(profile, p.bytes, p.filename);
      }
      if (_pendingKundli != null) {
        await store.uploadKundliRemote(
          profile,
          _pendingKundli!.bytes,
          _pendingKundli!.filename,
        );
      }
      if (!mounted) return;
      setState(() {
        _pendingPhotos.clear();
        _pendingKundli = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Changes saved successfully.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save changes: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingMedia = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final profile = store.getProfileById(widget.profileId);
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
          ),
          bottomNavigationBar: _hasPendingChanges
              ? SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 920),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${_pendingPhotos.length} photo(s)${_pendingKundli != null ? ' + 1 kundli' : ''} ready to save',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _savingMedia
                                  ? null
                                  : () => setState(() {
                                        _pendingPhotos.clear();
                                        _pendingKundli = null;
                                      }),
                              child: const Text('Discard'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: _savingMedia
                                  ? null
                                  : () => _savePendingMedia(store, profile),
                              icon: _savingMedia
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_rounded, size: 18),
                              label: Text(
                                  _savingMedia ? 'Saving...' : 'Save Changes'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : null,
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
                            child: GestureDetector(
                              onTap: () {
                                final urls = profile.photos
                                    .map((e) => e.imageUrl)
                                    .whereType<String>()
                                    .where((u) => u.isNotEmpty)
                                    .toList();
                                if (urls.isNotEmpty) {
                                  _openFullScreenGallery(
                                    context,
                                    imageUrls: urls,
                                    title: profile.fullName,
                                  );
                                } else if (profile.avatarAsset != null) {
                                  _openFullScreenGallery(
                                    context,
                                    assetPaths: [profile.avatarAsset!],
                                    title: profile.fullName,
                                  );
                                }
                              },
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
                              child: profile.primaryImageUrl != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Image.network(
                                        profile.primaryImageUrl!,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.topCenter,
                                      ),
                                    )
                                  : profile.avatarAsset != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(14),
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
                  _CredentialsCard(
                    username: profile.username,
                    password: profile.currentPassword,
                  ),
                  const SizedBox(height: 12),

                  // Photos
                  SectionCard(
                    title:
                        'Photos (${profile.photos.length + _pendingPhotos.length} / ${store.settings.maxPhotosPerProfile})',
                    trailing: TextButton.icon(
                      onPressed: (profile.photos.length + _pendingPhotos.length) >=
                              store.settings.maxPhotosPerProfile
                          ? null
                          : () => _pickAndUploadPhoto(context, store, profile),
                      icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                      label: const Text('Add Photo'),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (profile.photos.isEmpty && _pendingPhotos.isEmpty)
                          const Text('No photos uploaded yet.',
                              style: TextStyle(color: AppColors.textSecondary))
                        else if (profile.photos.isNotEmpty)
                          Row(
                            children: List.generate(
                                store.settings.maxPhotosPerProfile.clamp(1, 3),
                                (idx) {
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
                                          child: GestureDetector(
                                            onTap: () {
                                              final urls = profile.photos
                                                  .map((e) => e.imageUrl)
                                                  .whereType<String>()
                                                  .where((u) => u.isNotEmpty)
                                                  .toList();
                                              if (urls.isNotEmpty) {
                                                _openFullScreenGallery(
                                                  context,
                                                  imageUrls: urls,
                                                  initialIndex: idx.clamp(
                                                      0, urls.length - 1),
                                                  title: profile.fullName,
                                                );
                                              } else if (profile.avatarAsset !=
                                                  null) {
                                                _openFullScreenGallery(
                                                  context,
                                                  assetPaths: [
                                                    profile.avatarAsset!
                                                  ],
                                                  title: profile.fullName,
                                                );
                                              }
                                            },
                                            child: Container(
                                              width: double.infinity,
                                              decoration: BoxDecoration(
                                                color:
                                                    AppColors.primaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: ph.imageUrl != null
                                                  ? ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                      child: Image.network(
                                                        ph.imageUrl!,
                                                        fit: BoxFit.cover,
                                                        alignment:
                                                            Alignment.topCenter,
                                                      ),
                                                    )
                                                  : profile.avatarAsset != null
                                                      ? ClipRRect(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                          child: Image.asset(
                                                            profile
                                                                .avatarAsset!,
                                                            fit: BoxFit.cover,
                                                            alignment: Alignment
                                                                .topCenter,
                                                          ),
                                                        )
                                                      : const Icon(
                                                          Icons.person_rounded,
                                                          size: 32,
                                                          color:
                                                              AppColors.primary,
                                                        ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: InkWell(
                                                onTap: ph.isPrimary
                                                    ? null
                                                    : () async {
                                                        try {
                                                          await store
                                                              .setPrimaryPhotoRemote(
                                                                  profile, ph);
                                                        } catch (e) {
                                                          if (context.mounted) {
                                                            ScaffoldMessenger
                                                                    .of(context)
                                                                .showSnackBar(
                                                              SnackBar(
                                                                  content: Text(
                                                                      'Failed: $e')),
                                                            );
                                                          }
                                                        }
                                                      },
                                                child: Text(
                                                  ph.isPrimary
                                                      ? 'Primary'
                                                      : 'Set Primary',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: ph.isPrimary
                                                        ? AppColors.primary
                                                        : AppColors
                                                            .textSecondary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () async {
                                                if (profile.photos.length <= 1) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                          'At least one primary photo is compulsory and cannot be deleted.'),
                                                    ),
                                                  );
                                                  return;
                                                }
                                                final confirmed =
                                                    await showDialog<bool>(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    title: const Text(
                                                        'Delete Photo?'),
                                                    content: const Text(
                                                        'Are you sure you want to delete this photo?'),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                                ctx, false),
                                                        child: const Text(
                                                            'Cancel'),
                                                      ),
                                                      ElevatedButton(
                                                        style: ElevatedButton
                                                            .styleFrom(
                                                          backgroundColor:
                                                              AppColors.danger,
                                                          foregroundColor:
                                                              Colors.white,
                                                        ),
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                                ctx, true),
                                                        child: const Text(
                                                            'Delete'),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (confirmed != true) return;
                                                try {
                                                  await store.deletePhotoRemote(
                                                      profile, ph);
                                                } catch (e) {
                                                  if (context.mounted) {
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      SnackBar(
                                                          content:
                                                              Text('Failed: $e')),
                                                    );
                                                  }
                                                }
                                              },
                                              child: Icon(
                                                Icons.delete_outline_rounded,
                                                size: 16,
                                                color:
                                                    profile.photos.length <= 1
                                                        ? AppColors.textSecondary
                                                        : AppColors.danger,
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
                        if (_pendingPhotos.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(_pendingPhotos.length, (i) {
                              final p = _pendingPhotos[i];
                              return Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.memory(
                                      p.bytes,
                                      width: 84,
                                      height: 84,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: InkWell(
                                      onTap: () => setState(
                                          () => _pendingPhotos.removeAt(i)),
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 7 Profile Categories
                  SectionCard(
                    title: '1. BASIC',
                    child: Column(
                      children: [
                        _kv('Username', profile.username),
                        _kv('Name', profile.fullName),
                        _kv(
                            'Gender',
                            profile.gender == ProfileGender.bride
                                ? 'Bride'
                                : 'Groom'),
                        _kv('Date of Birth',
                            '${formatDate(profile.dateOfBirth)} (${profile.age} yrs)'),
                        _kv('Height', profile.height),
                        _kv('Weight', profile.weight),
                        _kv('Marital Status', profile.maritalStatus),
                        _kv('Mother Tongue', profile.motherTongue),
                        _kv('Known Languages', profile.knownLanguages),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '2. COMMUNITY',
                    child: Column(
                      children: [
                        _kv('Religion', profile.religion),
                        _kv('Caste', profile.caste),
                        _kv('Gotra', profile.gotra),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '3. HOROSCOPE',
                    trailing: TextButton.icon(
                      onPressed: () async {
                        final file = await FilePicker.pickFile(
                          type: FileType.image,
                        );
                        if (file == null) return;
                        final bytes = await file.xFile.readAsBytes();
                        if (mounted) {
                          setState(() {
                            _pendingKundli = (bytes: bytes, filename: file.name);
                          });
                        }
                      },
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: Text(_pendingKundli != null
                          ? 'Change Pending Kundli'
                          : (profile.kundliImageUrl.isNotEmpty
                              ? 'Replace Kundli'
                              : 'Upload Kundli')),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_pendingKundli != null) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.4)),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.memory(
                                    _pendingKundli!.bytes,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Pending Kundli: ${_pendingKundli!.filename}\nClick Save Changes below to upload.',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Remove pending Kundli',
                                  onPressed: () =>
                                      setState(() => _pendingKundli = null),
                                  icon: const Icon(Icons.close_rounded,
                                      size: 18),
                                ),
                              ],
                            ),
                          ),
                        ],
                        _kv('Time of Birth', profile.timeOfBirth),
                        _kv('Place of Birth', profile.placeOfBirth),
                        _kv('Rashi', profile.rashi),
                        _kv('Nakshatra', profile.nakshatra),
                        _kv('Pada', profile.pada),
                        _kv('Manglik', profile.manglik),
                        _kv('Graha Details', profile.grahaDetails),
                        if (profile.kundliImageUrl.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => _openFullScreenGallery(
                              context,
                              imageUrls: [profile.kundliImageUrl],
                              title: '${profile.fullName} • Kundli',
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                profile.kundliImageUrl,
                                height: 180,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '4. EDUCATION & CAREER',
                    child: Column(
                      children: [
                        _kv('Qualification', profile.qualification),
                        _kv('Occupation', profile.occupation),
                        _kv('Company', profile.employerOrBusiness),
                        _kv('Annual Income', profile.annualIncome),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '5. FAMILY',
                    child: Column(
                      children: [
                        _kv('Father', profile.fatherNameAndOccupation),
                        _kv("Father's Age", profile.fatherAge),
                        _kv('Mother', profile.motherNameAndOccupation),
                        _kv("Mother's Age", profile.motherAge),
                        _kv('Brothers', profile.brothers),
                        _kv('Brother Details', profile.brotherDetails),
                        _kv('Sisters', profile.sisters),
                        _kv('Sister Details', profile.sisterDetails),
                        _kv('Native Place', profile.nativePlace),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '6. LIFESTYLE & LOCATION',
                    child: Column(
                      children: [
                        _kv('Diet', profile.diet),
                        _kv('Smoking', profile.smoking),
                        _kv('Drinking', profile.drinking),
                        _kv('Hobbies', profile.hobbies),
                        _kv('City', profile.city),
                        _kv('State', profile.state),
                        _kv('Country', profile.country),
                        _kv('Willing to Relocate', profile.willingToRelocate),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: '7. CONTACT & ADDRESS',
                    child: Column(
                      children: [
                        _kv('Mobile Number', profile.contactNumber),
                        _kv('WhatsApp Number', profile.whatsappNumber),
                        _kv('Email', profile.email),
                        _kv('Address', profile.addressLine),
                        _kv('Private Admin Remarks', profile.adminRemarks),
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
                        minimumSize: const Size(30, 30),
                        fixedSize: const Size(30, 30),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 16),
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
                  const SizedBox(height: 12),

                  // Account Actions
                  SectionCard(
                    title: 'Account Actions',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: profile.isLoggedIn
                            ? AppColors.success.withValues(alpha: 0.12)
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: profile.isLoggedIn
                              ? AppColors.success
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        profile.isLoggedIn ? 'Logged In' : 'Logged Out',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: profile.isLoggedIn
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            EditProfileScreen(profile: profile),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  label: const Text('Edit Account'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: profile.userId != null
                                      ? () => _resetPassword(
                                          context, store, profile.userId!)
                                      : null,
                                  icon: const Icon(Icons.lock_reset_rounded,
                                      size: 18),
                                  label: const Text('Reset Password'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: (profile.userId != null &&
                                          profile.isLoggedIn)
                                      ? () async {
                                          try {
                                            await store.forceLogoutUserRemote(
                                                profile.userId!);
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      '${profile.fullName} logged out.'),
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content:
                                                      Text('Logout failed: $e'),
                                                ),
                                              );
                                            }
                                          }
                                        }
                                      : null,
                                  icon:
                                      const Icon(Icons.logout_rounded, size: 18),
                                  label: const Text('Logout Account'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.danger,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _deleteAccount(context, store, profile),
                                  icon: const Icon(Icons.delete_outline_rounded,
                                      size: 18),
                                  label: const Text('Delete Account'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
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

  Future<void> _deleteAccount(
      BuildContext context, DemoStore store, Profile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.danger),
            SizedBox(width: 8),
            Text('Delete Account?'),
          ],
        ),
        content: Text(
          'Permanently delete ${profile.fullName} (${profile.id}) along with their account, photos, payments, and match requests from the database? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      try {
        await runWithSkyBlurLoader(
          context: context,
          message: 'Deleting ${profile.fullName}...\nPlease wait',
          task: () => store.deleteProfileRemote(profile.id),
        );
        if (context.mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${profile.fullName} deleted.'),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Delete failed: $e')),
          );
        }
      }
    }
  }

  Future<void> _resetPassword(
      BuildContext context, DemoStore store, int userId) async {
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;
    bool saving = false;

    final updatedUsername = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Reset User Password'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: skyInputDecoration('Enter new password (min 8 chars)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: skyInputDecoration('Confirm new password'),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final np = newCtrl.text;
                      if (np.length < 8) {
                        setDialogState(() =>
                            error = 'Password must be at least 8 characters.');
                        return;
                      }
                      if (np != confirmCtrl.text) {
                        setDialogState(
                            () => error = 'Passwords do not match.');
                        return;
                      }
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        final res = await store.resetUserPasswordRemote(
                          userId,
                          newPassword: np,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, res.username);
                      } catch (e) {
                        setDialogState(() {
                          saving = false;
                          error = e.toString();
                        });
                      }
                    },
              child: Text(saving ? 'Updating...' : 'Update Password'),
            ),
          ],
        ),
      ),
    );
    if (updatedUsername != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password updated for $updatedUsername.'),
        ),
      );
    }
  }

  Future<void> _pickAndUploadPhoto(
      BuildContext context, DemoStore store, Profile profile) async {
    final file = await FilePicker.pickFile(
      type: FileType.image,
    );
    if (file == null) return;
    final bytes = await file.xFile.readAsBytes();
    if (mounted) {
      setState(() {
        _pendingPhotos.add((bytes: bytes, filename: file.name));
      });
    }
  }

  void _openFullScreenGallery(
    BuildContext context, {
    List<String> imageUrls = const [],
    List<String> assetPaths = const [],
    int initialIndex = 0,
    required String title,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _FullScreenImageViewer(
          imageUrls: imageUrls,
          assetPaths: assetPaths,
          initialIndex: initialIndex,
          title: title,
        ),
      ),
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
  // Basic
  late final TextEditingController _name =
      TextEditingController(text: widget.profile.fullName);
  late final TextEditingController _height =
      TextEditingController(text: widget.profile.height);
  late final TextEditingController _weight =
      TextEditingController(text: widget.profile.weight);
  late final TextEditingController _maritalStatus =
      TextEditingController(text: widget.profile.maritalStatus);
  late final TextEditingController _motherTongue =
      TextEditingController(text: widget.profile.motherTongue);
  late final TextEditingController _knownLanguages =
      TextEditingController(text: widget.profile.knownLanguages);

  // Community
  late final TextEditingController _religion =
      TextEditingController(text: widget.profile.religion);
  late final TextEditingController _caste =
      TextEditingController(text: widget.profile.caste);
  late final TextEditingController _gotra =
      TextEditingController(text: widget.profile.gotra);

  // Horoscope
  late final TextEditingController _timeOfBirth =
      TextEditingController(text: widget.profile.timeOfBirth);
  late final TextEditingController _placeOfBirth =
      TextEditingController(text: widget.profile.placeOfBirth);
  late final TextEditingController _rashi =
      TextEditingController(text: widget.profile.rashi);
  late final TextEditingController _nakshatra =
      TextEditingController(text: widget.profile.nakshatra);
  late final TextEditingController _pada =
      TextEditingController(text: widget.profile.pada);
  late final TextEditingController _manglik =
      TextEditingController(text: widget.profile.manglik);
  late final TextEditingController _grahaDetails =
      TextEditingController(text: widget.profile.grahaDetails);

  // Education & Career
  late final TextEditingController _qualification =
      TextEditingController(text: widget.profile.qualification);
  late final TextEditingController _college =
      TextEditingController(text: widget.profile.institution);
  late final TextEditingController _field =
      TextEditingController(text: widget.profile.educationField);
  late final TextEditingController _occupation =
      TextEditingController(text: widget.profile.occupation);
  late final TextEditingController _company =
      TextEditingController(text: widget.profile.employerOrBusiness);
  late final TextEditingController _income =
      TextEditingController(text: widget.profile.annualIncome);

  // Family
  late final TextEditingController _father =
      TextEditingController(text: widget.profile.fatherNameAndOccupation);
  late final TextEditingController _fatherAge =
      TextEditingController(text: widget.profile.fatherAge);
  late final TextEditingController _mother =
      TextEditingController(text: widget.profile.motherNameAndOccupation);
  late final TextEditingController _motherAge =
      TextEditingController(text: widget.profile.motherAge);
  late final TextEditingController _brothers =
      TextEditingController(text: widget.profile.brothers);
  late final TextEditingController _brotherDetails =
      TextEditingController(text: widget.profile.brotherDetails);
  late final TextEditingController _sisters =
      TextEditingController(text: widget.profile.sisters);
  late final TextEditingController _sisterDetails =
      TextEditingController(text: widget.profile.sisterDetails);
  late final TextEditingController _nativePlace =
      TextEditingController(text: widget.profile.nativePlace);

  // Lifestyle & Location
  late final TextEditingController _diet =
      TextEditingController(text: widget.profile.diet);
  late final TextEditingController _smoking =
      TextEditingController(text: widget.profile.smoking);
  late final TextEditingController _drinking =
      TextEditingController(text: widget.profile.drinking);
  late final TextEditingController _hobbies =
      TextEditingController(text: widget.profile.hobbies);
  late final TextEditingController _city =
      TextEditingController(text: widget.profile.city);
  late final TextEditingController _state =
      TextEditingController(text: widget.profile.state);
  late final TextEditingController _country =
      TextEditingController(text: widget.profile.country);
  late final TextEditingController _willingToRelocate =
      TextEditingController(text: widget.profile.willingToRelocate);

  // Contact & Address
  late final TextEditingController _contact =
      TextEditingController(text: widget.profile.contactNumber);
  late final TextEditingController _whatsapp =
      TextEditingController(text: widget.profile.whatsappNumber);
  late final TextEditingController _email =
      TextEditingController(text: widget.profile.email);
  late final TextEditingController _addressLine =
      TextEditingController(text: widget.profile.addressLine);
  late final TextEditingController _adminRemarks =
      TextEditingController(text: widget.profile.adminRemarks);

  @override
  void dispose() {
    for (final c in [
      _name,
      _height,
      _weight,
      _maritalStatus,
      _motherTongue,
      _knownLanguages,
      _religion,
      _caste,
      _gotra,
      _timeOfBirth,
      _placeOfBirth,
      _rashi,
      _nakshatra,
      _pada,
      _manglik,
      _grahaDetails,
      _qualification,
      _college,
      _field,
      _occupation,
      _company,
      _income,
      _father,
      _fatherAge,
      _mother,
      _motherAge,
      _brothers,
      _brotherDetails,
      _sisters,
      _sisterDetails,
      _nativePlace,
      _diet,
      _smoking,
      _drinking,
      _hobbies,
      _city,
      _state,
      _country,
      _willingToRelocate,
      _contact,
      _whatsapp,
      _email,
      _addressLine,
      _adminRemarks,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _saving = false;

  Future<void> _save() async {
    if (!BackendMapper.hasValidHeightInches(_height.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Height inches must be between 0 and 11 (12 in = 1 ft).'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final updated = widget.profile.copyWith(
      fullName: _name.text.trim(),
      height: _height.text.trim(),
      weight: _weight.text.trim(),
      maritalStatus: _maritalStatus.text.trim(),
      motherTongue: _motherTongue.text.trim(),
      knownLanguages: _knownLanguages.text.trim(),
      religion: _religion.text.trim(),
      caste: _caste.text.trim(),
      gotra: _gotra.text.trim(),
      timeOfBirth: _timeOfBirth.text.trim(),
      placeOfBirth: _placeOfBirth.text.trim(),
      rashi: _rashi.text.trim(),
      nakshatra: _nakshatra.text.trim(),
      pada: _pada.text.trim(),
      manglik: _manglik.text.trim(),
      grahaDetails: _grahaDetails.text.trim(),
      qualification: _qualification.text.trim(),
      institution: _college.text.trim(),
      educationField: _field.text.trim(),
      occupation: _occupation.text.trim(),
      employerOrBusiness: _company.text.trim(),
      annualIncome: _income.text.trim(),
      fatherNameAndOccupation: _father.text.trim(),
      fatherAge: _fatherAge.text.trim(),
      motherNameAndOccupation: _mother.text.trim(),
      motherAge: _motherAge.text.trim(),
      brothers: _brothers.text.trim(),
      brotherDetails: _brotherDetails.text.trim(),
      sisters: _sisters.text.trim(),
      sisterDetails: _sisterDetails.text.trim(),
      nativePlace: _nativePlace.text.trim(),
      diet: _diet.text.trim(),
      smoking: _smoking.text.trim(),
      drinking: _drinking.text.trim(),
      hobbies: _hobbies.text.trim(),
      city: _city.text.trim(),
      state: _state.text.trim(),
      country: _country.text.trim(),
      willingToRelocate: _willingToRelocate.text.trim(),
      contactNumber: _contact.text.trim(),
      whatsappNumber: _whatsapp.text.trim(),
      email: _email.text.trim(),
      addressLine: _addressLine.text.trim(),
      adminRemarks: _adminRemarks.text.trim(),
    );
    try {
      await DemoStore.instance.updateProfileRemote(updated);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile details saved.')),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save profile: $e')),
        );
      }
    }
  }

  Widget _editField(
    TextEditingController ctrl,
    String label, {
    int maxLines = 1,
    String? hint,
  }) {
    return LabeledField(
      label: label,
      child: TextField(
        controller: ctrl,
        maxLines: maxLines,
        decoration: skyInputDecoration(hint ?? 'Enter $label'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Edit ${widget.profile.fullName}'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              NumberedFormCard(
                number: 1,
                title: 'Basic details',
                child: Column(
                  children: [
                    _editField(_name, 'Name'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _editField(_height, 'Height')),
                        const SizedBox(width: 12),
                        Expanded(child: _editField(_weight, 'Weight')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                            child: _editField(_maritalStatus, 'Marital status')),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _editField(_motherTongue, 'Mother tongue')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _editField(_knownLanguages, 'Known languages (optional)'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NumberedFormCard(
                number: 2,
                title: 'Community',
                child: Row(
                  children: [
                    Expanded(child: _editField(_religion, 'Religion')),
                    const SizedBox(width: 12),
                    Expanded(child: _editField(_caste, 'Caste')),
                    const SizedBox(width: 12),
                    Expanded(child: _editField(_gotra, 'Gotra')),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NumberedFormCard(
                number: 3,
                title: 'Horoscope',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: _editField(_timeOfBirth, 'Time of birth')),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _editField(_placeOfBirth, 'Place of birth')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: LabeledField(
                            label: 'Rashi',
                            child: DropdownButtonFormField<String>(
                              initialValue: kRashiOptions.contains(_rashi.text)
                                  ? _rashi.text
                                  : null,
                              isExpanded: true,
                              decoration: skyInputDecoration('Select Rashi'),
                              items: kRashiOptions
                                  .map((r) => DropdownMenuItem(
                                      value: r,
                                      child: Text(r,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => _rashi.text = v);
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: LabeledField(
                            label: 'Nakshatra',
                            child: DropdownButtonFormField<String>(
                              initialValue:
                                  kNakshatraOptions.contains(_nakshatra.text)
                                      ? _nakshatra.text
                                      : null,
                              isExpanded: true,
                              decoration:
                                  skyInputDecoration('Select Nakshatra'),
                              items: kNakshatraOptions
                                  .map((n) => DropdownMenuItem(
                                      value: n,
                                      child: Text(n,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _nakshatra.text = v);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: _editField(_pada, 'Pada')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _editField(_manglik, 'Manglik')),
                        const SizedBox(width: 12),
                        Expanded(
                            flex: 2,
                            child: _editField(_grahaDetails, 'Graha details')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NumberedFormCard(
                number: 4,
                title: 'Education & career',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: _editField(_qualification, 'Qualification')),
                        const SizedBox(width: 12),
                        Expanded(child: _editField(_occupation, 'Occupation')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _editField(_company, 'Company')),
                        const SizedBox(width: 12),
                        Expanded(child: _editField(_income, 'Annual income')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NumberedFormCard(
                number: 5,
                title: 'Family',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(flex: 2, child: _editField(_father, 'Father')),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _editField(_fatherAge, "Father's age")),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(flex: 2, child: _editField(_mother, 'Mother')),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _editField(_motherAge, "Mother's age")),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _editField(_brothers, 'Brothers')),
                        const SizedBox(width: 12),
                        Expanded(
                            flex: 2,
                            child:
                                _editField(_brotherDetails, 'Brother details')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _editField(_sisters, 'Sisters')),
                        const SizedBox(width: 12),
                        Expanded(
                            flex: 2,
                            child:
                                _editField(_sisterDetails, 'Sister details')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _editField(_nativePlace, 'Native place'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NumberedFormCard(
                number: 6,
                title: 'Lifestyle & location',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _editField(_diet, 'Diet')),
                        const SizedBox(width: 10),
                        Expanded(child: _editField(_smoking, 'Smoking')),
                        const SizedBox(width: 10),
                        Expanded(child: _editField(_drinking, 'Drinking')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _editField(_hobbies, 'Hobbies'),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _editField(_city, 'City')),
                        const SizedBox(width: 10),
                        Expanded(child: _editField(_state, 'State')),
                        const SizedBox(width: 10),
                        Expanded(child: _editField(_country, 'Country')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _editField(_willingToRelocate, 'Willing to relocate'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NumberedFormCard(
                number: 7,
                title: 'Contact & address',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _editField(_contact, 'Mobile number')),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _editField(_whatsapp, 'WhatsApp number')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _editField(_email, 'Email'),
                    const SizedBox(height: 12),
                    _editField(_addressLine, 'Full address', maxLines: 2),
                    const SizedBox(height: 12),
                    _editField(_adminRemarks, 'Private admin remarks',
                        maxLines: 2),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    _saving ? 'Saving...' : 'Save changes',
                    style: const TextStyle(
                        fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FullScreenImageViewer extends StatefulWidget {
  final List<String> imageUrls;
  final List<String> assetPaths;
  final int initialIndex;
  final String title;

  const _FullScreenImageViewer({
    required this.imageUrls,
    required this.assetPaths,
    required this.initialIndex,
    required this.title,
  });

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  late final PageController _pageController =
      PageController(initialPage: widget.initialIndex);
  late int _currentIndex = widget.initialIndex;

  int get _total => widget.imageUrls.isNotEmpty
      ? widget.imageUrls.length
      : widget.assetPaths.length;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          _total > 1
              ? '${widget.title} (${_currentIndex + 1}/$_total)'
              : widget.title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: _total,
        onPageChanged: (i) => setState(() => _currentIndex = i),
        itemBuilder: (_, idx) {
          final child = widget.imageUrls.isNotEmpty
              ? Image.network(
                  widget.imageUrls[idx],
                  fit: BoxFit.contain,
                )
              : Image.asset(
                  widget.assetPaths[idx],
                  fit: BoxFit.contain,
                );
          return InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.0,
            child: Center(child: child),
          );
        },
      ),
    );
  }
}

class _CredentialsCard extends StatefulWidget {
  final String username;
  final String password;

  const _CredentialsCard({
    required this.username,
    required this.password,
  });

  @override
  State<_CredentialsCard> createState() => _CredentialsCardState();
}

class _CredentialsCardState extends State<_CredentialsCard> {
  bool _obscurePassword = true;

  @override
  Widget build(BuildContext context) {
    final hasPassword = widget.password.isNotEmpty;
    final displayPassword = !hasPassword
        ? 'Not recorded (use Reset Password)'
        : (_obscurePassword ? '••••••••••' : widget.password);

    return SectionCard(
      title: 'Login Credentials',
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(
                width: 110,
                child: Text(
                  'Username',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: SelectableText(
                  widget.username,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'monospace',
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy Username',
                icon: const Icon(Icons.copy_rounded,
                    size: 18, color: AppColors.primary),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: widget.username));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Username copied!')),
                  );
                },
              ),
            ],
          ),
          const Divider(height: 10, color: AppColors.border),
          Row(
            children: [
              const SizedBox(
                width: 110,
                child: Text(
                  'Password',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: SelectableText(
                  displayPassword,
                  style: TextStyle(
                    fontSize: hasPassword ? 14 : 12.5,
                    fontWeight: hasPassword ? FontWeight.w700 : FontWeight.w500,
                    fontFamily: hasPassword ? 'monospace' : null,
                    color: hasPassword
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              if (hasPassword) ...[
                IconButton(
                  tooltip: _obscurePassword ? 'Show Password' : 'Hide Password',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
                IconButton(
                  tooltip: 'Copy Password',
                  icon: const Icon(Icons.copy_rounded,
                      size: 18, color: AppColors.primary),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: widget.password));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Password copied!')),
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
