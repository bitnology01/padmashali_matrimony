import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../services/backend_mapper.dart';
import '../theme/app_theme.dart';
import '../utils/image_cache_helper.dart';
import '../widgets/common_widgets.dart';
import '../widgets/image_crop_dialog.dart';
import 'shared_profiles_screen.dart';

class ProfileDetailScreen extends StatefulWidget {
  final String profileId;

  const ProfileDetailScreen({super.key, required this.profileId});

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen> {
  final List<({Uint8List bytes, String filename})> _pendingPhotos = [];
  bool _savingMedia = false;

  bool get _hasPendingChanges => _pendingPhotos.isNotEmpty;

  Future<void> _savePendingMedia(DemoStore store, Profile profile) async {
    if (!_hasPendingChanges || _savingMedia) return;
    setState(() => _savingMedia = true);
    try {
      for (final p in _pendingPhotos) {
        await store.uploadPhotoRemote(profile, p.bytes, p.filename);
      }
      if (!mounted) return;
      setState(() {
        _pendingPhotos.clear();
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
                                '${_pendingPhotos.length} ${tr('photo(s)')} ${tr('ready to save')}',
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
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F9FF),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF0284C7),
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  profile.uniqueId.trim().isNotEmpty
                                      ? profile.uniqueId
                                      : '—',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: Color(0xFF0369A1),
                                    letterSpacing: 0.3,
                                  ),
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
                              Expanded(
                                child: Text(
                                  profile.fullName,
                                  style: const TextStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Photos (personal photos only; Biodata is shown in its own section below)
                  Builder(
                    builder: (context) {
                      final biodataPhoto = profile.photos.isNotEmpty
                          ? profile.photos.first
                          : null;
                      final personalPhotos = profile.photos.length > 1
                          ? profile.photos.sublist(1)
                          : const <ProfilePhoto>[];
                      final personalUrls = personalPhotos
                          .map((e) => e.imageUrl)
                          .whereType<String>()
                          .where((u) => u.isNotEmpty)
                          .toList();

                      return Column(
                        children: [
                          SectionCard(
                            title:
                                'Photos (${personalPhotos.length + _pendingPhotos.length} / 3)',
                            trailing: TextButton.icon(
                              onPressed: (profile.photos.length +
                                          _pendingPhotos.length) >=
                                      4
                                  ? null
                                  : () => _pickAndUploadPhoto(
                                      context, store, profile),
                              icon: const Icon(Icons.add_a_photo_outlined,
                                  size: 18),
                              label: const Text('Add Photo'),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (personalPhotos.isEmpty &&
                                    _pendingPhotos.isEmpty)
                                  const Text(
                                    'No personal photos uploaded yet.',
                                    style: TextStyle(
                                        color: AppColors.textSecondary),
                                  )
                                else if (personalPhotos.isNotEmpty)
                                  Row(
                                    children: List.generate(3, (idx) {
                                      final slotLabel = idx == 0
                                          ? 'Profile Photo'
                                          : idx == 1
                                              ? 'Personal Photo 1'
                                              : 'Personal Photo 2';
                                      final hasPhoto =
                                          idx < personalPhotos.length;
                                      final ph = hasPhoto
                                          ? personalPhotos[idx]
                                          : null;

                                      return Expanded(
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                              right: idx < 2 ? 8 : 0),
                                          child: Column(
                                            children: [
                                              Container(
                                                width: double.infinity,
                                                margin: const EdgeInsets.only(
                                                    bottom: 4),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: AppColors
                                                      .primaryContainer
                                                      .withValues(alpha: 0.65),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  tr(slotLabel),
                                                  textAlign: TextAlign.center,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              ),
                                              if (!hasPhoto)
                                                InkWell(
                                                  onTap: (profile.photos
                                                                  .length +
                                                              _pendingPhotos
                                                                  .length) >=
                                                          4
                                                      ? null
                                                      : () =>
                                                          _pickAndUploadPhoto(
                                                              context,
                                                              store,
                                                              profile),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  child: Container(
                                                    height: 118,
                                                    width: double.infinity,
                                                    decoration: BoxDecoration(
                                                      color:
                                                          AppColors.background,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                      border: Border.all(
                                                          color:
                                                              AppColors.border),
                                                    ),
                                                    child: Column(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        const Icon(
                                                          Icons
                                                              .add_a_photo_outlined,
                                                          size: 22,
                                                          color:
                                                              AppColors.primary,
                                                        ),
                                                        const SizedBox(
                                                            height: 4),
                                                        Text(
                                                          tr('Add'),
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                            color: AppColors
                                                                .primary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                )
                                              else
                                                Container(
                                                  height: 118,
                                                  padding:
                                                      const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                    border: Border.all(
                                                      color: ph!.isPrimary
                                                          ? AppColors.primary
                                                          : AppColors.border,
                                                      width: ph.isPrimary
                                                          ? 1.5
                                                          : 1,
                                                    ),
                                                  ),
                                                  child: Column(
                                                    children: [
                                                      Expanded(
                                                        child: GestureDetector(
                                                          onTap: () {
                                                            if (personalUrls
                                                                .isNotEmpty) {
                                                              _openFullScreenGallery(
                                                                context,
                                                                imageUrls:
                                                                    personalUrls,
                                                                initialIndex: idx
                                                                    .clamp(
                                                                        0,
                                                                        personalUrls.length -
                                                                            1),
                                                                title: profile
                                                                    .fullName,
                                                              );
                                                            } else if (profile
                                                                    .avatarAsset !=
                                                                null) {
                                                              _openFullScreenGallery(
                                                                context,
                                                                assetPaths: [
                                                                  profile
                                                                      .avatarAsset!
                                                                ],
                                                                title: profile
                                                                    .fullName,
                                                              );
                                                            }
                                                          },
                                                          child: Container(
                                                            width:
                                                                double.infinity,
                                                            decoration:
                                                                BoxDecoration(
                                                              color: AppColors
                                                                  .primaryContainer,
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          8),
                                                            ),
                                                            child: ph.imageUrl !=
                                                                    null
                                                                ? ClipRRect(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                            8),
                                                                    child: Image
                                                                        .network(
                                                                      ph.imageUrl!,
                                                                      fit: BoxFit
                                                                          .cover,
                                                                      alignment:
                                                                          Alignment
                                                                              .topCenter,
                                                                    ),
                                                                  )
                                                                : profile.avatarAsset !=
                                                                        null
                                                                    ? ClipRRect(
                                                                        borderRadius:
                                                                            BorderRadius.circular(8),
                                                                        child: Image
                                                                            .asset(
                                                                          profile
                                                                              .avatarAsset!,
                                                                          fit: BoxFit
                                                                              .cover,
                                                                          alignment:
                                                                              Alignment.topCenter,
                                                                        ),
                                                                      )
                                                                    : const Icon(
                                                                        Icons
                                                                            .person_rounded,
                                                                        size:
                                                                            32,
                                                                        color: AppColors
                                                                            .primary,
                                                                      ),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child: InkWell(
                                                              onTap: ph
                                                                      .isPrimary
                                                                  ? null
                                                                  : () async {
                                                                      try {
                                                                        await store.setPrimaryPhotoRemote(
                                                                            profile,
                                                                            ph);
                                                                      } catch (e) {
                                                                        if (context
                                                                            .mounted) {
                                                                          ScaffoldMessenger.of(context)
                                                                              .showSnackBar(
                                                                            SnackBar(
                                                                                content: Text('Failed: $e')),
                                                                          );
                                                                        }
                                                                      }
                                                                    },
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  Icon(
                                                                    ph.isPrimary
                                                                        ? Icons
                                                                            .star_rounded
                                                                        : Icons
                                                                            .star_outline_rounded,
                                                                    size: 13,
                                                                    color: ph
                                                                            .isPrimary
                                                                        ? AppColors
                                                                            .primary
                                                                        : AppColors
                                                                            .textSecondary,
                                                                  ),
                                                                  const SizedBox(
                                                                      width: 2),
                                                                  Flexible(
                                                                    child: Text(
                                                                      ph.isPrimary
                                                                          ? tr(
                                                                              'Primary')
                                                                          : tr(
                                                                              'Set Primary'),
                                                                      maxLines:
                                                                          1,
                                                                      overflow:
                                                                          TextOverflow
                                                                              .ellipsis,
                                                                      style:
                                                                          TextStyle(
                                                                        fontSize:
                                                                            10,
                                                                        fontWeight:
                                                                            FontWeight.w600,
                                                                        color: ph.isPrimary
                                                                            ? AppColors.primary
                                                                            : AppColors.textSecondary,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ),
                                                          InkWell(
                                                            onTap: () =>
                                                                _pickAndReplacePersonalPhoto(
                                                              context,
                                                              store,
                                                              profile,
                                                              ph,
                                                            ),
                                                            child: const Icon(
                                                              Icons
                                                                  .edit_outlined,
                                                              size: 15,
                                                              color: AppColors
                                                                  .primary,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              width: 5),
                                                          InkWell(
                                                            onTap: () async {
                                                              if (profile.photos
                                                                      .length <=
                                                                  1) {
                                                                ScaffoldMessenger.of(
                                                                        context)
                                                                    .showSnackBar(
                                                                  SnackBar(
                                                                    content: Text(tr(
                                                                        'At least one primary photo is compulsory and cannot be deleted.')),
                                                                  ),
                                                                );
                                                                return;
                                                              }
                                                              final confirmed =
                                                                  await showDialog<
                                                                      bool>(
                                                                context:
                                                                    context,
                                                                builder:
                                                                    (ctx) =>
                                                                        AlertDialog(
                                                                  title: Text(tr(
                                                                      'Delete Photo?')),
                                                                  content: Text(tr(
                                                                      'Are you sure you want to delete this photo?')),
                                                                  actions: [
                                                                    TextButton(
                                                                      onPressed: () =>
                                                                          Navigator.pop(
                                                                              ctx,
                                                                              false),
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
                                                                              ctx,
                                                                              true),
                                                                      child: const Text(
                                                                          'Delete'),
                                                                    ),
                                                                  ],
                                                                ),
                                                              );
                                                              if (confirmed !=
                                                                  true) {
                                                                return;
                                                              }
                                                              try {
                                                                await store
                                                                    .deletePhotoRemote(
                                                                        profile,
                                                                        ph);
                                                              } catch (e) {
                                                                if (context
                                                                    .mounted) {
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
                                                              Icons
                                                                  .delete_outline_rounded,
                                                              size: 15,
                                                              color: profile
                                                                          .photos
                                                                          .length <=
                                                                      1
                                                                  ? AppColors
                                                                      .textSecondary
                                                                  : AppColors
                                                                      .danger,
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
                                      );
                                    }),
                                  ),
                                if (_pendingPhotos.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: List.generate(
                                        _pendingPhotos.length, (i) {
                                      final p = _pendingPhotos[i];
                                      return Stack(
                                        children: [
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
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
                                              onTap: () => setState(() =>
                                                  _pendingPhotos.removeAt(i)),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.all(2),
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
                            LayoutBuilder(
                              builder: (context, docConstraints) {
                                final biodataCard = _buildDocumentCard(
                                  context: context,
                                  store: store,
                                  profile: profile,
                                  docPhoto: biodataPhoto,
                                  isKundli: false,
                                );
                                final kundliCard = _buildDocumentCard(
                                  context: context,
                                  store: store,
                                  profile: profile,
                                  docPhoto: profile.kundliPhoto,
                                  isKundli: true,
                                );
                                if (docConstraints.maxWidth >= 640) {
                                  return Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: biodataCard),
                                      const SizedBox(width: 12),
                                      Expanded(child: kundliCard),
                                    ],
                                  );
                                }
                                return Column(
                                  children: [
                                    biodataCard,
                                    const SizedBox(height: 12),
                                    kundliCard,
                                  ],
                                );
                              },
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // 6 Profile Categories
                  _DetailCategoryCard(
                    title: '1. BASIC',
                    child: _buildKvRows([
                      ('Name', profile.fullName),
                      ('Unique ID', profile.uniqueId),
                      (
                        'Gender',
                        profile.gender == ProfileGender.bride
                            ? 'Female'
                            : 'Male',
                      ),
                      (
                        'Date of Birth',
                        '${formatDate(profile.dateOfBirth)} (${profile.age} yrs)',
                      ),
                      ('Height', profile.height),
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
                    child: _buildKvRows([
                      ('Time of Birth', profile.timeOfBirth),
                      ('Place of Birth', profile.placeOfBirth),
                      ('Rashi', profile.rashi),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _DetailCategoryCard(
                    title: '4. EDUCATION & CAREER',
                    child: _buildKvRows([
                      ('Qualification', profile.qualification),
                      ('Occupation', profile.occupation),
                      ('Company', profile.employerOrBusiness),
                      ('Income', profile.annualIncome),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _DetailCategoryCard(
                    title: '5. FAMILY',
                    child: _buildKvRows([
                      ('Father', profile.fatherNameAndOccupation),
                      ('Mother', profile.motherNameAndOccupation),
                      ('Brothers', profile.brothers),
                      ('Brother Details', profile.brotherDetails),
                      ('Sisters', profile.sisters),
                      ('Sister Details', profile.sisterDetails),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  _DetailCategoryCard(
                    title: '6. CONTACT & ADDRESS',
                    child: _buildKvRows([
                      ('Phone 1', profile.contactNumber),
                      ('Phone 2', profile.contactNumber2),
                      ('Phone 3', profile.contactNumber3),
                      ('Address', profile.addressLine),
                      ('City', profile.city),
                      ('State', profile.state),
                      ('Country', profile.country),
                      ('Private Admin Remarks', profile.adminRemarks),
                    ]),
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
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => SendProfileSelectScreen(
                                    sharedProfile: profile,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.send_rounded, size: 18),
                            label: Text(
                              tr('Send Profile'),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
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
                            icon: const Icon(Icons.edit_outlined, size: 17),
                            label: Text(
                              tr('Edit Account'),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () =>
                                _editSubscriptionDates(context, store, profile),
                            icon: const Icon(Icons.date_range_outlined, size: 17),
                            label: Text(
                              '${tr('Subscription')}: ${formatDate(profile.subscriptionStart)} → ${formatDate(profile.subscriptionExpiry)}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: profile.accountStatus == AccountStatus.active
                                  ? AppColors.success.withValues(alpha: 0.35)
                                  : AppColors.warning.withValues(alpha: 0.45),
                            ),
                          ),
                          child: SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 2),
                            title: Text(
                              profile.accountStatus == AccountStatus.active
                                  ? tr('Account Active')
                                  : tr('Account Deactivated'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              profile.accountStatus == AccountStatus.active
                                  ? tr('Profile is visible to everyone')
                                  : tr('Profile is hidden from other users'),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            value: profile.accountStatus == AccountStatus.active,
                            activeColor: AppColors.success,
                            onChanged: (value) => _toggleAccountActive(
                                context, store, profile, value),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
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

  Future<void> _editSubscriptionDates(
    BuildContext context,
    DemoStore store,
    Profile profile,
  ) async {
    DateTime startDate = profile.subscriptionStart;
    DateTime endDate = profile.subscriptionExpiry.isAfter(startDate)
        ? profile.subscriptionExpiry
        : startDate.add(const Duration(days: 90));

    final pickedDates = await showDialog<({DateTime start, DateTime end})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(tr('Edit Subscription Dates')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_available_outlined,
                    color: AppColors.primary),
                title: Text(tr('Start Date')),
                subtitle: Text(
                  formatDate(startDate),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: startDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        startDate = picked;
                        if (!endDate.isAfter(startDate)) {
                          endDate = startDate.add(const Duration(days: 90));
                        }
                      });
                    }
                  },
                  child: Text(tr('Change')),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_busy_outlined,
                    color: AppColors.primary),
                title: Text(tr('End Date')),
                subtitle: Text(
                  formatDate(endDate),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: endDate.isAfter(startDate)
                          ? endDate
                          : startDate.add(const Duration(days: 1)),
                      firstDate: startDate.add(const Duration(days: 1)),
                      lastDate: DateTime(2040),
                    );
                    if (picked != null) {
                      setDialogState(() => endDate = picked);
                    }
                  },
                  child: Text(tr('Change')),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('Cancel')),
            ),
            ElevatedButton(
              onPressed: () {
                if (!endDate.isAfter(startDate)) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(tr('End date must be after start date.')),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx, (start: startDate, end: endDate));
              },
              child: Text(tr('Save')),
            ),
          ],
        ),
      ),
    );
    if (pickedDates == null || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Confirm Subscription Dates?')),
        content: Text(
          '${tr('Update subscription for')} ${profile.fullName}?\n\n'
          '${tr('Start Date')}: ${formatDate(pickedDates.start)}\n'
          '${tr('End Date')}: ${formatDate(pickedDates.end)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Confirm')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await store.updateProfileSubscriptionDatesRemote(
        profile: profile,
        startDate: pickedDates.start,
        expiryDate: pickedDates.end,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Subscription dates updated successfully.')),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tr('Update failed')}: $e')),
        );
      }
    }
  }

  Future<void> _toggleAccountActive(
    BuildContext context,
    DemoStore store,
    Profile profile,
    bool activate,
  ) async {
    final nextStatus =
        activate ? AccountStatus.active : AccountStatus.deactivated;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(activate ? 'Activate Account?' : 'Deactivate Account?'),
        content: Text(
          activate
              ? 'Activate ${profile.fullName}\'s account? Their profile will be visible to everyone.'
              : 'Deactivate ${profile.fullName}\'s account? Their profile will be hidden from other users without deleting any details.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: activate ? AppColors.success : AppColors.warning,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(activate ? 'Yes, Activate' : 'Yes, Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await store.updateAccountStatusRemote(profile.id, nextStatus);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              activate
                  ? '${profile.fullName} activated.'
                  : '${profile.fullName} deactivated and hidden.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Status update failed: $e')),
        );
      }
    }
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
          'Permanently delete ${profile.fullName} (${profile.uniqueId.trim().isNotEmpty ? profile.uniqueId.trim() : '—'}) along with their account, photos, and shared records from the database? This cannot be undone.',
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
    newCtrl.dispose();
    confirmCtrl.dispose();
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

  Future<void> _pickAndReplacePersonalPhoto(
    BuildContext context,
    DemoStore store,
    Profile profile,
    ProfilePhoto ph,
  ) async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final rawBytes = await file.xFile.readAsBytes();
    if (!context.mounted) return;
    final cropped = await showImageCropDialog(
      context,
      bytes: rawBytes,
      filename: file.name,
      title: 'Crop Photo',
    );
    if (cropped == null || !context.mounted) return;

    try {
      await runWithSkyBlurLoader(
        context: context,
        message: 'Replacing photo...\nPlease wait',
        task: () => store.replacePhotoRemote(
          profile,
          ph,
          cropped.bytes,
          cropped.filename,
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo replaced successfully.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to replace photo: $e')),
        );
      }
    }
  }

  Widget _buildDocumentCard({
    required BuildContext context,
    required DemoStore store,
    required Profile profile,
    required ProfilePhoto? docPhoto,
    required bool isKundli,
  }) {
    final title = isKundli ? 'Kundli' : 'Biodata';
    final docTitle = isKundli ? 'Kundli Image' : 'Biodata Document';
    final emptyMsg =
        isKundli ? 'No kundli uploaded yet.' : 'No biodata uploaded yet.';
    final replaceLabel = isKundli ? 'Replace Kundli' : 'Replace Biodata';
    final uploadLabel = isKundli ? 'Upload Kundli' : 'Upload Biodata';
    final hasImage =
        docPhoto != null && docPhoto.imageUrl != null && docPhoto.imageUrl!.isNotEmpty;

    return SectionCard(
      title: title,
      trailing: TextButton.icon(
        onPressed: () => _pickAndReplaceDocument(
          context,
          store,
          profile,
          docPhoto,
          isKundli: isKundli,
        ),
        icon: Icon(
          docPhoto != null ? Icons.edit_outlined : Icons.upload_rounded,
          size: 18,
        ),
        label: Text(docPhoto != null ? tr(replaceLabel) : tr(uploadLabel)),
      ),
      child: !hasImage
          ? InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _pickAndReplaceDocument(
                context,
                store,
                profile,
                docPhoto,
                isKundli: isKundli,
              ),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 80,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: const Icon(
                        Icons.upload_file_rounded,
                        size: 26,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                tr(docTitle),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  tr('Not Uploaded'),
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr(emptyMsg),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          : InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _openFullScreenGallery(
                context,
                imageUrls: [docPhoto.imageUrl!],
                title: '${profile.fullName} • $title',
              ),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: const Icon(
                        Icons.task_alt_rounded,
                        size: 28,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                tr(docTitle),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  tr('Uploaded'),
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF15803D),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tr('Tap to view full screen'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.open_in_full_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _pickAndReplaceDocument(
    BuildContext context,
    DemoStore store,
    Profile profile,
    ProfilePhoto? docPhoto, {
    required bool isKundli,
  }) async {
    final docName = isKundli ? 'kundli' : 'biodata';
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
      title: isKundli ? 'Crop Kundli Image' : 'Crop Biodata Image',
    );
    if (cropped == null || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(isKundli ? 'Save Kundli Changes?' : 'Save Biodata Changes?')),
        content: Text(tr('Are you sure you want to save this $docName image?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Save')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await runWithSkyBlurLoader(
        context: context,
        message: 'Saving $docName...\nPlease wait',
        task: () async {
          if (docPhoto != null && docPhoto.backendId != null) {
            await store.replacePhotoRemote(
              profile,
              docPhoto,
              cropped.bytes,
              cropped.filename,
            );
          } else {
            await store.uploadPhotoRemote(
              profile,
              cropped.bytes,
              cropped.filename,
              photoType: isKundli ? 'kundli' : 'biodata',
            );
          }
        },
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(isKundli
                  ? 'Kundli updated successfully.'
                  : 'Biodata updated successfully.'),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update $docName: $e')),
        );
      }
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

  Widget _adminStatusCircle({
    required Color color,
    required IconData icon,
    required bool filled,
  }) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : Colors.white,
        border: Border.all(color: color, width: 2.5),
      ),
      child: Icon(
        icon,
        size: 18,
        color: filled ? Colors.white : color,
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
  final Widget child;

  const _DetailCategoryCard({
    required this.title,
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
  late final TextEditingController _uniqueId =
      TextEditingController(text: widget.profile.uniqueId);
  late DateTime _dob = widget.profile.dateOfBirth;
  late final TextEditingController _height =
      TextEditingController(text: widget.profile.height);
  late int _heightFeet = _parseFeet(widget.profile.height);
  late int _heightInches = _parseInches(widget.profile.height);

  static int _parseFeet(String raw) {
    final m = RegExp(r'(\d+)\s*(?:ft|feet|\x27)').firstMatch(raw.toLowerCase());
    if (m != null) {
      return (int.tryParse(m.group(1) ?? '') ?? 5).clamp(3, 8);
    }
    final cm = RegExp(r'(\d+)\s*cm').firstMatch(raw.toLowerCase());
    if (cm != null) {
      final v = int.tryParse(cm.group(1) ?? '');
      if (v != null && v > 0) return ((v / 2.54).round() ~/ 12).clamp(3, 8);
    }
    return 5;
  }

  static int _parseInches(String raw) {
    final m = RegExp(r'(\d+)\s*(?:ft|feet|\x27)\s*(\d+)').firstMatch(raw.toLowerCase());
    if (m != null) {
      return (int.tryParse(m.group(2) ?? '') ?? 5).clamp(0, 11);
    }
    final cm = RegExp(r'(\d+)\s*cm').firstMatch(raw.toLowerCase());
    if (cm != null) {
      final v = int.tryParse(cm.group(1) ?? '');
      if (v != null && v > 0) return ((v / 2.54).round() % 12).clamp(0, 11);
    }
    return 5;
  }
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

  // Education & Career
  late final TextEditingController _qualification =
      TextEditingController(text: widget.profile.qualification);
  late final TextEditingController _occupation =
      TextEditingController(text: widget.profile.occupation);
  late final TextEditingController _company =
      TextEditingController(text: widget.profile.employerOrBusiness);
  late final TextEditingController _income =
      TextEditingController(text: widget.profile.annualIncome);

  // Family
  late final TextEditingController _father =
      TextEditingController(text: widget.profile.fatherNameAndOccupation);
  late final TextEditingController _mother =
      TextEditingController(text: widget.profile.motherNameAndOccupation);
  late final TextEditingController _brothers =
      TextEditingController(text: widget.profile.brothers);
  late final TextEditingController _brotherDetails =
      TextEditingController(text: widget.profile.brotherDetails);
  late final TextEditingController _sisters =
      TextEditingController(text: widget.profile.sisters);
  late final TextEditingController _sisterDetails =
      TextEditingController(text: widget.profile.sisterDetails);

  // Contact & Address
  late final TextEditingController _city =
      TextEditingController(text: widget.profile.city);
  late final TextEditingController _state =
      TextEditingController(text: widget.profile.state);
  late final TextEditingController _country =
      TextEditingController(text: widget.profile.country);
  late final TextEditingController _contact =
      TextEditingController(text: widget.profile.contactNumber);
  late final TextEditingController _contact2 =
      TextEditingController(text: widget.profile.contactNumber2);
  late final TextEditingController _contact3 =
      TextEditingController(text: widget.profile.contactNumber3);
  late final TextEditingController _addressLine =
      TextEditingController(text: widget.profile.addressLine);
  late final TextEditingController _adminRemarks =
      TextEditingController(text: widget.profile.adminRemarks);
  final TextEditingController _otherLanguage = TextEditingController();

  @override
  void dispose() {
    for (final c in [
      _name,
      _uniqueId,
      _height,
      _maritalStatus,
      _motherTongue,
      _knownLanguages,
      _otherLanguage,
      _religion,
      _caste,
      _gotra,
      _timeOfBirth,
      _placeOfBirth,
      _rashi,
      _qualification,
      _occupation,
      _company,
      _income,
      _father,
      _mother,
      _brothers,
      _brotherDetails,
      _sisters,
      _sisterDetails,
      _city,
      _state,
      _country,
      _contact,
      _contact2,
      _contact3,
      _addressLine,
      _adminRemarks,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _saving = false;

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Full name is required.'))),
      );
      return;
    }
    if (_uniqueId.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Unique ID is required.'))),
      );
      return;
    }
    final digits = _contact.text.replaceAll(RegExp(r'\D'), '');
    if (_contact.text.trim().isNotEmpty && digits.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Enter a valid 10+ digit contact number.'))),
      );
      return;
    }
    if (!BackendMapper.hasValidHeightInches(_height.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Height inches must be between 0 and 11 (12 in = 1 ft).'),
        ),
      );
      return;
    }
    final uid = _uniqueId.text.trim();
    if (uid.isNotEmpty) {
      final dupUid = DemoStore.instance.profiles.any(
        (p) =>
            p.id != widget.profile.id &&
            p.uniqueId.trim().isNotEmpty &&
            p.uniqueId.trim().toLowerCase() == uid.toLowerCase(),
      );
      if (dupUid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.danger,
            content: Text(
                'This Unique ID is already in use. Please enter a new Unique ID.'),
          ),
        );
        return;
      }
    }
    setState(() => _saving = true);
    final updated = widget.profile.copyWith(
      fullName: _name.text.trim(),
      uniqueId: _uniqueId.text.trim(),
      dateOfBirth: _dob,
      height: _height.text.trim(),
      maritalStatus: _maritalStatus.text.trim(),
      motherTongue: _motherTongue.text.trim(),
      knownLanguages: _knownLanguages.text.trim(),
      religion: _religion.text.trim(),
      caste: _caste.text.trim(),
      gotra: _gotra.text.trim(),
      timeOfBirth: _timeOfBirth.text.trim(),
      placeOfBirth: _placeOfBirth.text.trim(),
      rashi: _rashi.text.trim(),
      qualification: _qualification.text.trim(),
      occupation: _occupation.text.trim(),
      employerOrBusiness: _company.text.trim(),
      annualIncome: _income.text.trim(),
      fatherNameAndOccupation: _father.text.trim(),
      motherNameAndOccupation: _mother.text.trim(),
      brothers: _brothers.text.trim(),
      brotherDetails: _brotherDetails.text.trim(),
      sisters: _sisters.text.trim(),
      sisterDetails: _sisterDetails.text.trim(),
      city: _city.text.trim(),
      state: _state.text.trim(),
      country: _country.text.trim(),
      contactNumber: _contact.text.trim(),
      contactNumber2: _contact2.text.trim(),
      contactNumber3: _contact3.text.trim(),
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

  List<String> _selectedLanguages() {
    return _knownLanguages.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  void _setSelectedLanguages(List<String> langs) {
    final seen = <String>{};
    final cleaned = <String>[];
    for (final l in langs) {
      final t = l.trim();
      if (t.isNotEmpty && seen.add(t.toLowerCase())) {
        cleaned.add(t);
      }
    }
    setState(() {
      _knownLanguages.text = cleaned.join(', ');
    });
  }

  Widget _buildMaritalStatusPills() {
    const options = ['Unmarried', 'Remarriage', 'Divorced', 'Widow'];
    final current = _maritalStatus.text.trim().toLowerCase();
    return LabeledField(
      label: 'Marital Status',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: options.map((opt) {
          final selected = current == opt.toLowerCase();
          return InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => setState(() => _maritalStatus.text = opt),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFF0F9FF) : Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF0284C7)
                      : const Color(0xFFD5E3EE),
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: Text(
                tr(opt),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? const Color(0xFF0369A1)
                      : const Color(0xFF334155),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildKnownLanguagesCheckboxes() {
    const defaults = ['Telugu', 'Marathi', 'Hindi', 'English'];
    final selected = _selectedLanguages();
    final selectedLower = selected.map((e) => e.toLowerCase()).toSet();
    final extras = selected
        .where((l) => !defaults.any((d) => d.toLowerCase() == l.toLowerCase()))
        .toList();
    final allOptions = [...defaults, ...extras];

    return LabeledField(
      label: 'Known Languages',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allOptions.map((lang) {
              final isChecked = selectedLower.contains(lang.toLowerCase());
              return InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  final next = [...selected];
                  if (isChecked) {
                    next.removeWhere(
                        (e) => e.toLowerCase() == lang.toLowerCase());
                  } else {
                    next.add(lang);
                  }
                  _setSelectedLanguages(next);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: isChecked ? const Color(0xFFF0F9FF) : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isChecked
                          ? const Color(0xFF0284C7)
                          : const Color(0xFFD5E3EE),
                      width: isChecked ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: Checkbox(
                          value: isChecked,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          activeColor: const Color(0xFF0284C7),
                          side: const BorderSide(
                              color: Color(0xFF94A3B8), width: 1.2),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                          onChanged: (_) {
                            final next = [...selected];
                            if (isChecked) {
                              next.removeWhere(
                                  (e) => e.toLowerCase() == lang.toLowerCase());
                            } else {
                              next.add(lang);
                            }
                            _setSelectedLanguages(next);
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tr(lang),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isChecked ? FontWeight.w700 : FontWeight.w500,
                          color: isChecked
                              ? const Color(0xFF0369A1)
                              : const Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _otherLanguage,
                  decoration: skyInputDecoration(tr('Add other language')),
                  onSubmitted: (_) {
                    final extra = _otherLanguage.text.trim();
                    if (extra.isNotEmpty) {
                      _setSelectedLanguages([...selected, extra]);
                      _otherLanguage.clear();
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () {
                  final extra = _otherLanguage.text.trim();
                  if (extra.isNotEmpty) {
                    _setSelectedLanguages([...selected, extra]);
                    _otherLanguage.clear();
                  }
                },
                icon: const Icon(Icons.add, size: 18),
                label: Text(tr('Add')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0284C7),
                  side: const BorderSide(color: Color(0xFFBAE6FD)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
                    _editField(_name, 'Name *'),
                    const SizedBox(height: 12),
                    _editField(_uniqueId, 'Unique ID *'),
                    const SizedBox(height: 12),
                    LabeledField(
                      label: 'Date of Birth *',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _dob,
                            firstDate: DateTime(1950),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setState(() => _dob = picked);
                          }
                        },
                        child: InputDecorator(
                          decoration: skyInputDecoration('DD-MM-YYYY').copyWith(
                            suffixIcon: const Icon(Icons.calendar_today_rounded,
                                size: 18, color: Color(0xFF0284C7)),
                          ),
                          child: Text(
                            '${_dob.day.toString().padLeft(2, '0')}-${_dob.month.toString().padLeft(2, '0')}-${_dob.year}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: LabeledField(
                            label: 'Height (Feet)',
                            child: DropdownButtonFormField<int>(
                              value: _heightFeet,
                              isExpanded: true,
                              decoration: skyInputDecoration('Feet'),
                              items: [3, 4, 5, 6, 7, 8]
                                  .map((f) => DropdownMenuItem<int>(
                                        value: f,
                                        child: Text('$f ft',
                                            overflow: TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() {
                                  _heightFeet = v;
                                  _height.text =
                                      '$_heightFeet ft $_heightInches in';
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: LabeledField(
                            label: 'Height (Inches)',
                            child: DropdownButtonFormField<int>(
                              value: _heightInches,
                              isExpanded: true,
                              decoration: skyInputDecoration('Inches (0-11)'),
                              items: List<int>.generate(12, (i) => i)
                                  .map((inch) => DropdownMenuItem<int>(
                                        value: inch,
                                        child: Text('$inch in',
                                            overflow: TextOverflow.ellipsis),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() {
                                  _heightInches = v;
                                  _height.text =
                                      '$_heightFeet ft $_heightInches in';
                                });
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildMaritalStatusPills(),
                    const SizedBox(height: 12),
                    _editField(_motherTongue, 'Mother Tongue'),
                    const SizedBox(height: 12),
                    _buildKnownLanguagesCheckboxes(),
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
                        Expanded(child: _editField(_income, 'Income')),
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
                    _editField(_father, 'Father'),
                    const SizedBox(height: 12),
                    _editField(_mother, 'Mother'),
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
                  ],
                ),
              ),
              const SizedBox(height: 14),
              NumberedFormCard(
                number: 6,
                title: 'Contact & address',
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _editField(_contact, 'Phone 1')),
                        const SizedBox(width: 10),
                        Expanded(child: _editField(_contact2, 'Phone 2')),
                        const SizedBox(width: 10),
                        Expanded(child: _editField(_contact3, 'Phone 3')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _editField(_addressLine, 'Full address', maxLines: 2),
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
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: _total,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemBuilder: (_, idx) {
              final child = widget.imageUrls.isNotEmpty
                  ? cachedNetworkImage(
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
          if (_total > 1) ...[
            Positioned(
              left: 12,
              top: 0,
              bottom: 0,
              child: Center(
                child: Material(
                  color: const Color(0xD90F172A),
                  shape: const CircleBorder(
                    side: BorderSide(color: Color(0x4DFFFFFF), width: 1),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      final prev = (_currentIndex - 1 + _total) % _total;
                      _pageController.animateToPage(
                        prev,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      );
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 12,
              top: 0,
              bottom: 0,
              child: Center(
                child: Material(
                  color: const Color(0xD90F172A),
                  shape: const CircleBorder(
                    side: BorderSide(color: Color(0x4DFFFFFF), width: 1),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      final next = (_currentIndex + 1) % _total;
                      _pageController.animateToPage(
                        next,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      );
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CredentialsCard extends StatelessWidget {
  final String username;

  const _CredentialsCard({
    required this.username,
  });

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Login Credentials',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  username,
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
                  Clipboard.setData(ClipboardData(text: username));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Username copied!')),
                  );
                },
              ),
            ],
          ),
          const Divider(height: 10, color: AppColors.border),
          const Text(
            'Password is hidden for security. Use Reset Password above if needed.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
