import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../services/backend_mapper.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/image_crop_dialog.dart';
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
        SnackBar(content: Text(tr('Changes saved successfully.'))),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Failed to save changes')}: $e')),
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
            appBar: AppBar(title: Text(tr('Profile Not Found'))),
            body: Center(
                child: Text(tr(
                    'We couldn\'t find this profile. It may have been removed.'))),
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
                                '${_pendingPhotos.length} ${tr('photo(s)')}${_pendingKundli != null ? ' + 1 ${tr('kundli')}' : ''} ${tr('ready to save')}',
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
                              child: Text(tr('Discard')),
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
                              label: Text(_savingMedia
                                  ? tr('Saving...')
                                  : tr('Save Changes')),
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
                  // Hero Profile Header Card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.05),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.vertical(
                                top: Radius.circular(17)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                profile.id,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                  color: AppColors.primary,
                                ),
                              ),
                              Wrap(
                                spacing: 6,
                                children: [
                                  StatusBadge.account(profile.accountStatus),
                                  StatusBadge.subscription(
                                      profile.subscriptionStatus),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              GestureDetector(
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
                                  width: 96,
                                  height: 112,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    color: AppColors.background,
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: profile.primaryImageUrl != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(13),
                                          child: Image.network(
                                            profile.primaryImageUrl!,
                                            fit: BoxFit.contain,
                                          ),
                                        )
                                      : profile.avatarAsset != null
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(13),
                                              child: Image.asset(
                                                profile.avatarAsset!,
                                                fit: BoxFit.contain,
                                              ),
                                            )
                                          : Center(
                                              child: Icon(
                                                profile.gender ==
                                                        ProfileGender.bride
                                                    ? Icons.person_3_rounded
                                                    : Icons.person_rounded,
                                                size: 48,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      profile.fullName,
                                      style: const TextStyle(
                                        fontSize: 17.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: AppColors.background,
                                        borderRadius: BorderRadius.circular(10),
                                        border:
                                            Border.all(color: AppColors.border),
                                      ),
                                      child: Column(
                                        children: [
                                          _heroTableRow(
                                            'Role',
                                            profile.gender == ProfileGender.bride
                                                ? 'Bride'
                                                : 'Groom',
                                          ),
                                          _heroTableRow(
                                              'Age', '${profile.age} yrs'),
                                          if (profile.height.isNotEmpty)
                                            _heroTableRow(
                                                'Height', profile.height),
                                          if (profile.maritalStatus.isNotEmpty)
                                            _heroTableRow(
                                                'Status', profile.maritalStatus),
                                          if (profile.occupation.isNotEmpty)
                                            _heroTableRow(
                                                'Work', profile.occupation),
                                          if (profile.currentLocation.isNotEmpty)
                                            _heroTableRow('Location',
                                                profile.currentLocation),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _CredentialsCard(
                    username: profile.contactNumber.isNotEmpty
                        ? profile.contactNumber
                        : profile.username,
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
                                                      ? tr('Primary')
                                                      : tr('Set Primary'),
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
                                                    SnackBar(
                                                      content: Text(tr(
                                                          'At least one primary photo is compulsory and cannot be deleted.')),
                                                    ),
                                                  );
                                                  return;
                                                }
                                                final confirmed =
                                                    await showDialog<bool>(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    title: Text(
                                                        tr('Delete Photo?')),
                                                    content: Text(tr(
                                                        'Are you sure you want to delete this photo?')),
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
                  _DetailCategoryCard(
                    title: '1. BASIC',
                    child: _buildKvRows([
                      ('Name', profile.fullName),
                      (
                        'Gender',
                        profile.gender == ProfileGender.bride
                            ? 'Bride'
                            : 'Groom',
                      ),
                      (
                        'Date of Birth',
                        '${formatDate(profile.dateOfBirth)} (${profile.age} yrs)',
                      ),
                      ('Height', profile.height),
                      ('Weight', profile.weight),
                      ('Marital Status', profile.maritalStatus),
                      ('Mother Tongue', profile.motherTongue),
                      ('Known Languages', profile.knownLanguages),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _DetailCategoryCard(
                    title: '2. COMMUNITY',
                    child: _buildKvRows([
                      ('Religion', profile.religion),
                      ('Caste', profile.caste),
                      ('Gotra', profile.gotra),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _DetailCategoryCard(
                    title: '3. HOROSCOPE',
                    trailing: TextButton.icon(
                      onPressed: () async {
                        final file = await FilePicker.pickFile(
                          type: FileType.image,
                        );
                        if (file == null) return;
                        final rawBytes = await file.xFile.readAsBytes();
                        if (!mounted) return;
                        final cropped = await showImageCropDialog(
                          context,
                          bytes: rawBytes,
                          filename: file.name,
                          title: 'Crop Kundli Image',
                        );
                        if (cropped == null || !mounted) return;
                        setState(() {
                          _pendingKundli = (
                            bytes: cropped.bytes,
                            filename: cropped.filename,
                          );
                        });
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.upload_file_outlined, size: 17),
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
                        _buildKvRows([
                          ('Time of Birth', profile.timeOfBirth),
                          ('Place of Birth', profile.placeOfBirth),
                          ('Rashi', profile.rashi),
                          ('Nakshatra', profile.nakshatra),
                          ('Pada', profile.pada),
                          ('Manglik', profile.manglik),
                          ('Graha Details', profile.grahaDetails),
                        ]),
                        if (profile.kundliImageUrl.isNotEmpty) ...[
                          const SizedBox(height: 10),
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
                  _DetailCategoryCard(
                    title: '4. EDUCATION & CAREER',
                    child: _buildKvRows([
                      ('Qualification', profile.qualification),
                      ('Occupation', profile.occupation),
                      ('Company', profile.employerOrBusiness),
                      ('Annual Income', profile.annualIncome),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _DetailCategoryCard(
                    title: '5. FAMILY',
                    child: _buildKvRows([
                      ('Father', profile.fatherNameAndOccupation),
                      ("Father's Age", profile.fatherAge),
                      ('Mother', profile.motherNameAndOccupation),
                      ("Mother's Age", profile.motherAge),
                      ('Brothers', profile.brothers),
                      ('Brother Details', profile.brotherDetails),
                      ('Sisters', profile.sisters),
                      ('Sister Details', profile.sisterDetails),
                      ('Native Place', profile.nativePlace),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _DetailCategoryCard(
                    title: '6. LIFESTYLE & LOCATION',
                    child: _buildKvRows([
                      ('Diet', profile.diet),
                      ('Smoking', profile.smoking),
                      ('Drinking', profile.drinking),
                      ('Hobbies', profile.hobbies),
                      ('City', profile.city),
                      ('State', profile.state),
                      ('Country', profile.country),
                      ('Willing to Relocate', profile.willingToRelocate),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _DetailCategoryCard(
                    title: '7. CONTACT & ADDRESS',
                    child: _buildKvRows([
                      ('Mobile Number', profile.contactNumber),
                      ('WhatsApp Number', profile.whatsappNumber),
                      ('Email', profile.email),
                      ('Address', profile.addressLine),
                      ('Private Admin Remarks', profile.adminRemarks),
                    ]),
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
                                .map(
                                  (pay) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => PaymentDetailScreen(
                                                paymentId: pay.id),
                                          ),
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                              color: AppColors.border),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    pay.receiptNumber,
                                                    style: const TextStyle(
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          AppColors.textPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '${paymentModeLabel(pay.paymentMode)} • ${formatDate(pay.paymentDate)}',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppColors
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  '₹${pay.amount.toStringAsFixed(0)}',
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                StatusBadge.payment(pay.status),
                                              ],
                                            ),
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              size: 20,
                                              color: AppColors.textSecondary,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                )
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
                        profile.isLoggedIn ? tr('Logged In') : tr('Logged Out'),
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
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 12),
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
                                icon: const Icon(Icons.edit_outlined, size: 17),
                                label: Text(
                                  tr('Edit Account'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: profile.userId != null
                                    ? () => _resetPassword(
                                        context, store, profile.userId!)
                                    : null,
                                icon: const Icon(Icons.lock_reset_rounded,
                                    size: 17),
                                label: Text(
                                  tr('Reset Password'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: (profile.userId != null &&
                                        profile.isLoggedIn)
                                    ? () async {
                                        final confirmed =
                                            await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: Text(
                                                tr('Force Logout Account?')),
                                            content: Text(
                                              trArgs(
                                                  'Are you sure you want to log out {name} from their active session?',
                                                  {'name': profile.fullName}),
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, false),
                                                child: Text(tr('Cancel')),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.primary,
                                                  foregroundColor: Colors.white,
                                                ),
                                                onPressed: () =>
                                                    Navigator.pop(ctx, true),
                                                child: Text(tr('Logout')),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirmed != true ||
                                            !context.mounted) {
                                          return;
                                        }
                                        try {
                                          await store.forceLogoutUserRemote(
                                              profile.userId!);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(trArgs(
                                                    '{name} logged out.',
                                                    {'name': profile.fullName})),
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    '${tr('Logout failed')}: $e'),
                                              ),
                                            );
                                          }
                                        }
                                      }
                                    : null,
                                icon:
                                    const Icon(Icons.logout_rounded, size: 17),
                                label: Text(
                                  tr('Logout Account'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 48),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 12),
                                  backgroundColor: AppColors.danger,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () =>
                                    _deleteAccount(context, store, profile),
                                icon: const Icon(Icons.delete_outline_rounded,
                                    size: 17),
                                label: Text(
                                  tr('Delete Account'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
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
    final rawBytes = await file.xFile.readAsBytes();
    if (!context.mounted) return;
    final cropped = await showImageCropDialog(
      context,
      bytes: rawBytes,
      filename: file.name,
      title: 'Crop Photo',
    );
    if (cropped == null || !mounted) return;
    setState(() {
      _pendingPhotos.add((bytes: cropped.bytes, filename: cropped.filename));
    });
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

  Widget _heroTableRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(
              tr(label),
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              tr(value),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKvRows(List<(String, String)> rows) {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          _kv(rows[i].$1, rows[i].$2),
          if (i < rows.length - 1) const _DashedLine(),
        ],
      ],
    );
  }

  Widget _kv(String label, String value) {
    final isEmpty = value.trim().isEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              tr(label),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Expanded(
            child: Text(
              isEmpty ? '—' : tr(value),
              style: TextStyle(
                fontWeight: isEmpty ? FontWeight.w400 : FontWeight.w600,
                fontSize: 13.5,
                color: isEmpty ? AppColors.textSecondary : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailCategoryCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const _DetailCategoryCard({
    required this.title,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer.withValues(alpha: 0.75),
              border: Border(
                bottom: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr(title),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _DashedLine extends StatelessWidget {
  const _DashedLine();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashedLinePainter(
          color: AppColors.primary.withValues(alpha: 0.16),
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;

  _DashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dashWidth = 4.0;
    const dashSpace = 3.0;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(
        Offset(startX, 0),
        Offset((startX + dashWidth).clamp(0, size.width), 0),
        paint,
      );
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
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
        decoration: skyInputDecoration(
            hint != null ? tr(hint) : '${tr('Enter')} ${tr(label)}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${tr('Edit')} ${widget.profile.fullName}'),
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
