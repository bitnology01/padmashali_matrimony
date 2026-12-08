import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';
import '../utils/url_helper.dart';
import '../widgets/dashed_divider.dart';
import '../widgets/full_screen_photo_page.dart';
import '../widgets/image_crop_dialog.dart';

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({
    super.key,
    required this.profile,
  });

  final ProfileModel profile;

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  static const int _maxImageBytes = 5 * 1024 * 1024;
  bool _isPhotoBusy = false;

  Future<void> _uploadPhoto() async {
    if (_isPhotoBusy) return;
    if (widget.profile.photos.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 4 photos allowed per profile.'),
        ),
      );
      return;
    }

    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final rawBytes = await file.xFile.readAsBytes();
    if (rawBytes.length > _maxImageBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image exceeds 5 MB limit. Please choose a smaller file.'),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    final cropped = await showImageCropDialog(
      context,
      bytes: rawBytes,
      filename: file.name,
      title: 'Crop ${_slotLabel(widget.profile.photos.length)}',
    );
    if (cropped == null || !mounted) return;

    setState(() => _isPhotoBusy = true);
    try {
      await ClientStore.instance.uploadPhoto(cropped.bytes, cropped.filename);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo uploaded successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload photo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPhotoBusy = false);
    }
  }

  Future<void> _replacePhoto(int index) async {
    if (_isPhotoBusy || index >= widget.profile.photoIds.length) return;
    final photoId = widget.profile.photoIds[index];
    if (photoId == null) return;

    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final rawBytes = await file.xFile.readAsBytes();
    if (rawBytes.length > _maxImageBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image exceeds 5 MB limit. Please choose a smaller file.'),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    final cropped = await showImageCropDialog(
      context,
      bytes: rawBytes,
      filename: file.name,
      title: 'Crop ${_slotLabel(index)}',
    );
    if (cropped == null || !mounted) return;

    if (index == 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(tr('Save Biodata Changes?')),
          content: Text(
            tr('Are you sure you want to save this biodata image?'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Save Changes')),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _isPhotoBusy = true);
    try {
      await ClientStore.instance
          .replacePhoto(index, cropped.bytes, cropped.filename);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_slotLabel(index)} updated successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update photo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPhotoBusy = false);
    }
  }

  Future<void> _deletePhoto(int index) async {
    if (_isPhotoBusy || index >= widget.profile.photoIds.length) return;
    if (index < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Biodata and Profile Image are compulsory and cannot be deleted.',
          ),
        ),
      );
      return;
    }
    final photoId = widget.profile.photoIds[index];
    if (photoId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Photo?'),
        content: const Text('Are you sure you want to delete this photo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isPhotoBusy = true);
    try {
      await ClientStore.instance.deletePhoto(index);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo deleted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete photo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPhotoBusy = false);
    }
  }

  Future<void> _setPrimaryPhoto(int index) async {
    if (_isPhotoBusy || index >= widget.profile.photoIds.length) return;
    final photoId = widget.profile.photoIds[index];
    if (photoId == null) return;
    setState(() => _isPhotoBusy = true);
    try {
      await ClientStore.instance.setPrimaryPhoto(index);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to set primary photo: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPhotoBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Profile Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF4FAFF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE0F2FE)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0284C7).withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFBAE6FD),
                        width: 2,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: p.avatarColor,
                      backgroundImage: _myAvatarImage(p.primaryPhoto),
                      child: _myAvatarImage(p.primaryPhoto) != null
                          ? null
                          : Text(
                              p.initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.fullName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${p.role.label} profile',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      await Navigator.of(context).push<ProfileModel>(
                        MaterialPageRoute<ProfileModel>(
                          builder: (_) => _EditMyProfilePage(profile: p),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text(tr('Edit')),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: Color(0xFFE0F2FE)),
              ),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE0F2FE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Age',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${p.age} yrs',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE0F2FE)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'City',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _val(() {
                              if (p.city.isNotEmpty &&
                                  p.city.toLowerCase() !=
                                      p.country.toLowerCase()) {
                                return p.city;
                              }
                              final firstPart =
                                  p.currentLocation.split(',').first.trim();
                              if (firstPart.isNotEmpty &&
                                  firstPart.toLowerCase() !=
                                      p.country.toLowerCase() &&
                                  firstPart.toLowerCase() != 'india') {
                                return firstPart;
                              }
                              return '';
                            }()),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Separate Biodata Card Section (Slot 0)
        Text(
          tr('Biodata'),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        Builder(
          builder: (context) {
            final hasBiodata = p.photos.isNotEmpty;
            final biodataUrl = hasBiodata ? p.photos[0] : '';
            final isNet = biodataUrl.startsWith('http://') ||
                biodataUrl.startsWith('https://');
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: hasBiodata
                        ? () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => FullScreenPhotoPage(
                                  photo: biodataUrl,
                                  title: tr('Biodata'),
                                  initials: p.initials,
                                  color: p.avatarColor,
                                  photoIndex: 1,
                                  totalPhotos: p.photos.length,
                                ),
                              ),
                            );
                          }
                        : null,
                    child: Container(
                      width: 68,
                      height: 84,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: hasBiodata && isNet
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                biodataUrl,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return const Center(
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.description_outlined,
                                  color: colorScheme.primary,
                                ),
                              ),
                            )
                          : Icon(
                              Icons.description_outlined,
                              size: 30,
                              color: colorScheme.primary,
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
                          hasBiodata
                              ? tr('Tap preview to view full screen')
                              : tr('Upload your biodata card image'),
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _isPhotoBusy
                        ? null
                        : () => hasBiodata ? _replacePhoto(0) : _uploadPhoto(),
                    icon: Icon(
                      hasBiodata ? Icons.edit_outlined : Icons.upload_rounded,
                      size: 16,
                    ),
                    label: Text(hasBiodata ? tr('Replace') : tr('Upload')),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),

        // My Photo Gallery (3 photo slots: Profile Image + 2 Personal Images)
        Row(
          children: [
            Expanded(
              child: Text(
                '${tr('My Photo Gallery')} (${(p.photos.length - 1).clamp(0, 3)}/3)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            TextButton.icon(
              onPressed: p.photos.length < 4 && !_isPhotoBusy
                  ? _uploadPhoto
                  : null,
              icon: _isPhotoBusy
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_a_photo_outlined, size: 18),
              label: Text(tr('Add Photo')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(3, (slotOffset) {
            final index = slotOffset + 1;
            final hasPhoto = index < p.photos.length;
            final isPrimary = hasPhoto && index == p.primaryPhotoIndex;
            final slotName = _slotLabel(index);
            final canDelete = index >= 2;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: slotOffset < 2 ? 8 : 0),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tr(slotName),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    hasPhoto
                        ? Container(
                            height: 118,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isPrimary
                                    ? colorScheme.primary
                                    : colorScheme.outlineVariant,
                                width: isPrimary ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => FullScreenPhotoPage(
                                            photo: p.photos[index],
                                            title: slotName,
                                            initials: p.initials,
                                            color: p.avatarColor,
                                            photoIndex: index + 1,
                                            totalPhotos: p.photos.length,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: colorScheme.primaryContainer
                                            .withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: p.photos[index]
                                                  .startsWith('http://') ||
                                              p.photos[index]
                                                  .startsWith('https://')
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.network(
                                                p.photos[index],
                                                width: double.infinity,
                                                fit: BoxFit.cover,
                                                alignment: Alignment.topCenter,
                                                loadingBuilder: (context, child,
                                                    progress) {
                                                  if (progress == null) {
                                                    return child;
                                                  }
                                                  return const Center(
                                                    child: SizedBox(
                                                      width: 18,
                                                      height: 18,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                    ),
                                                  );
                                                },
                                                errorBuilder: (_, _, _) => Icon(
                                                  Icons.broken_image_outlined,
                                                  size: 28,
                                                  color: colorScheme.primary,
                                                ),
                                              ),
                                            )
                                          : p.photos[index]
                                                  .startsWith('assets/')
                                              ? ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  child: Image.asset(
                                                    p.photos[index],
                                                    width: double.infinity,
                                                    fit: BoxFit.cover,
                                                    alignment:
                                                        Alignment.topCenter,
                                                  ),
                                                )
                                              : Icon(
                                                  Icons.person_rounded,
                                                  size: 32,
                                                  color: colorScheme.primary,
                                                ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: isPrimary
                                          ? Text(
                                              tr('Primary'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: colorScheme.primary,
                                              ),
                                            )
                                          : InkWell(
                                              onTap: () =>
                                                  _setPrimaryPhoto(index),
                                              child: Text(
                                                tr('Set Primary'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                    ),
                                    InkWell(
                                      onTap: () => _replacePhoto(index),
                                      child: Icon(
                                        Icons.edit_outlined,
                                        size: 15,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                    if (canDelete) ...[
                                      const SizedBox(width: 4),
                                      InkWell(
                                        onTap: () => _deletePhoto(index),
                                        child: const Icon(
                                          Icons.delete_outline,
                                          size: 15,
                                          color: Colors.red,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          )
                        : InkWell(
                            onTap: _isPhotoBusy ? null : _uploadPhoto,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              height: 118,
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    color: colorScheme.primary,
                                    size: 22,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    tr('Add Photo'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: colorScheme.primary,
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
          }),
        ),
        const SizedBox(height: 16),

        _ProfileInfoBlock(
          title: '1. Basic Details',
          items: [
            ('Name', _val(p.fullName)),
            ('Gender', p.role == UserRole.bride ? 'Bride' : 'Groom'),
            ('Date of Birth', p.dob.isNotEmpty ? '${p.dob} (${p.age} yrs)' : '${p.age} yrs'),
            ('Height', _val(p.height)),
            ('Weight', _val(p.weight)),
            ('Marital Status', _val(p.maritalStatus)),
            ('Mother Tongue', _val(p.motherTongue)),
            ('Known Languages', _val(p.knownLanguages)),
          ],
        ),
        _ProfileInfoBlock(
          title: '2. Community',
          items: [
            ('Religion', _val(p.religion)),
            ('Caste', _val(p.caste)),
            ('Gotra', _val(p.gotra)),
          ],
        ),
        _ProfileInfoBlock(
          title: '3. Horoscope',
          items: [
            ('Time of Birth', _val(p.timeOfBirth)),
            ('Place of Birth', _val(p.placeOfBirth)),
            ('Rashi', _val(p.rashi)),
            ('Manglik', _val(p.manglik)),
            ('Graha Details', _val(p.grahaDetails)),
          ],
        ),
        _ProfileInfoBlock(
          title: '4. Education & Career',
          items: [
            ('Qualification', _val(p.education)),
            ('Occupation', _val(p.occupation)),
            ('Company', _val(p.employer)),
            ('Annual Income', _val(p.annualIncome)),
          ],
        ),
        _ProfileInfoBlock(
          title: '5. Family',
          items: [
            ('Father', _val(p.fatherName)),
            ("Father's Age", _val(p.fatherAge)),
            ('Mother', _val(p.motherName)),
            ("Mother's Age", _val(p.motherAge)),
            ('Brothers', _val(p.brothers)),
            ('Brother Details', _val(p.brotherDetails)),
            ('Sisters', _val(p.sisters)),
            ('Sister Details', _val(p.sisterDetails)),
          ],
        ),
        _ProfileInfoBlock(
          title: '6. Lifestyle & Location',
          items: [
            ('Diet', _val(p.diet)),
            ('Smoking', _val(p.smoking)),
            ('Drinking', _val(p.drinking)),
            ('City', _val(p.city.isNotEmpty ? p.city : p.currentLocation)),
            ('State', _val(p.state)),
            ('Country', _val(p.country)),
          ],
        ),
        _ProfileInfoBlock(
          title: '7. Contact & Address',
          items: [
            ('Mobile Number', _val(p.phone)),
            ('WhatsApp Number', _val(p.whatsappNumber)),
            ('Email', _val(p.email)),
            ('Address', _val(p.addressLine)),
          ],
        ),
        _SocialLinksCard(
          instagramUrl: p.instagramUrl,
          facebookUrl: p.facebookUrl,
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

String _val(String value) {
  final t = value.trim();
  return t.isEmpty ? '—' : t;
}

class _ProfileInfoBlock extends StatelessWidget {
  const _ProfileInfoBlock({
    required this.title,
    required this.items,
  });

  final String title;
  final List<(String, String)> items;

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
            child: Text(
              tr(title).toUpperCase(),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: colorScheme.onSurface,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) const DashedDivider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            tr(items[i].$1),
                            style:
                                Theme.of(context).textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 13.5,
                                    ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: Text(
                            tr(items[i].$2),
                            style:
                                Theme.of(context).textTheme.bodyMedium?.copyWith(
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

ImageProvider<Object>? _myAvatarImage(String? photo) {
  if (photo == null || photo.isEmpty) return null;
  if (photo.startsWith('http://') || photo.startsWith('https://')) {
    return NetworkImage(photo);
  }
  if (photo.startsWith('assets/')) {
    return AssetImage(photo);
  }
  return null;
}

String _slotLabel(int index) {
  switch (index) {
    case 0:
      return 'Biodata';
    case 1:
      return 'Profile Image';
    default:
      return 'Personal Image';
  }
}

class _EditMyProfilePage extends StatefulWidget {
  const _EditMyProfilePage({required this.profile});

  final ProfileModel profile;

  @override
  State<_EditMyProfilePage> createState() => _EditMyProfilePageState();
}

class _EditMyProfilePageState extends State<_EditMyProfilePage> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  int _heightFeet = 5;
  int _heightInches = 5;
  late final TextEditingController _weightKgCtrl;
  late final TextEditingController _maritalStatusCtrl;
  late final TextEditingController _motherTongueCtrl;
  late final TextEditingController _customMotherTongueCtrl;
  late final TextEditingController _knownLanguagesCtrl;
  late final TextEditingController _religionCtrl;
  late final TextEditingController _casteCtrl;
  late final TextEditingController _gotraCtrl;
  late final TextEditingController _timeOfBirthCtrl;
  late final TextEditingController _placeOfBirthCtrl;
  late final TextEditingController _rashiCtrl;
  late final TextEditingController _manglikCtrl;
  late final TextEditingController _grahaDetailsCtrl;
  late final TextEditingController _educationCtrl;
  late final TextEditingController _institutionCtrl;
  late final TextEditingController _occupationCtrl;
  late final TextEditingController _employerCtrl;
  late final TextEditingController _workLocationCtrl;
  late final TextEditingController _incomeCtrl;
  late final TextEditingController _fatherCtrl;
  late final TextEditingController _fatherAgeCtrl;
  late final TextEditingController _motherCtrl;
  late final TextEditingController _motherAgeCtrl;
  late final TextEditingController _brothersCtrl;
  late final TextEditingController _brotherDetailsCtrl;
  late final TextEditingController _sistersCtrl;
  late final TextEditingController _sisterDetailsCtrl;
  late final TextEditingController _dietCtrl;
  late final TextEditingController _smokingCtrl;
  late final TextEditingController _drinkingCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _instagramCtrl;
  late final TextEditingController _facebookCtrl;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _initHeightFromText(p.height);
    _weightKgCtrl = TextEditingController(
      text: p.weight.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    _maritalStatusCtrl = TextEditingController(text: p.maritalStatus);
    final rawMt = p.motherTongue.trim();
    final isKnownMt =
        rawMt.isEmpty || (_motherTongueOptions.contains(rawMt) && rawMt != 'Other');
    _motherTongueCtrl =
        TextEditingController(text: isKnownMt ? (rawMt.isEmpty ? 'Telugu' : rawMt) : 'Other');
    _customMotherTongueCtrl =
        TextEditingController(text: isKnownMt ? '' : rawMt);
    _knownLanguagesCtrl = TextEditingController(text: p.knownLanguages);
    _religionCtrl = TextEditingController(text: p.religion);
    _casteCtrl = TextEditingController(text: p.caste);
    _gotraCtrl = TextEditingController(text: p.gotra);
    _timeOfBirthCtrl = TextEditingController(text: p.timeOfBirth);
    _placeOfBirthCtrl = TextEditingController(text: p.placeOfBirth);
    _rashiCtrl = TextEditingController(text: p.rashi);
    _manglikCtrl = TextEditingController(text: p.manglik);
    _grahaDetailsCtrl = TextEditingController(text: p.grahaDetails);
    _educationCtrl = TextEditingController(text: p.education);
    _institutionCtrl = TextEditingController(text: p.institution);
    _occupationCtrl = TextEditingController(text: p.occupation);
    _employerCtrl = TextEditingController(text: p.employer);
    _workLocationCtrl = TextEditingController(text: p.workLocation);
    _incomeCtrl = TextEditingController(text: _incomeToNumericText(p.annualIncome));
    _fatherCtrl = TextEditingController(text: p.fatherName);
    _fatherAgeCtrl = TextEditingController(text: p.fatherAge);
    _motherCtrl = TextEditingController(text: p.motherName);
    _motherAgeCtrl = TextEditingController(text: p.motherAge);
    _brothersCtrl = TextEditingController(text: p.brothers);
    _brotherDetailsCtrl = TextEditingController(text: p.brotherDetails);
    _sistersCtrl = TextEditingController(text: p.sisters);
    _sisterDetailsCtrl = TextEditingController(text: p.sisterDetails);
    _dietCtrl = TextEditingController(text: p.diet);
    _smokingCtrl = TextEditingController(text: p.smoking);
    _drinkingCtrl = TextEditingController(text: p.drinking);
    _cityCtrl = TextEditingController(
      text: p.city.isNotEmpty ? p.city : p.currentLocation,
    );
    _stateCtrl = TextEditingController(text: p.state);
    _countryCtrl = TextEditingController(text: p.country);
    _emailCtrl = TextEditingController(text: p.email);
    _addressCtrl = TextEditingController(text: p.addressLine);
    _instagramCtrl = TextEditingController(text: p.instagramUrl);
    _facebookCtrl = TextEditingController(text: p.facebookUrl);
  }

  @override
  void dispose() {
    for (final c in [
      _weightKgCtrl,
      _maritalStatusCtrl,
      _motherTongueCtrl,
      _customMotherTongueCtrl,
      _knownLanguagesCtrl,
      _religionCtrl,
      _casteCtrl,
      _gotraCtrl,
      _timeOfBirthCtrl,
      _placeOfBirthCtrl,
      _rashiCtrl,
      _manglikCtrl,
      _grahaDetailsCtrl,
      _educationCtrl,
      _institutionCtrl,
      _occupationCtrl,
      _employerCtrl,
      _workLocationCtrl,
      _incomeCtrl,
      _fatherCtrl,
      _fatherAgeCtrl,
      _motherCtrl,
      _motherAgeCtrl,
      _brothersCtrl,
      _brotherDetailsCtrl,
      _sistersCtrl,
      _sisterDetailsCtrl,
      _dietCtrl,
      _smokingCtrl,
      _drinkingCtrl,
      _cityCtrl,
      _stateCtrl,
      _countryCtrl,
      _emailCtrl,
      _addressCtrl,
      _instagramCtrl,
      _facebookCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _initHeightFromText(String raw) {
    final lower = raw.trim().toLowerCase();
    final ftIn = RegExp(r'(\d+)\s*(?:ft|feet|\x27)\s*(\d+)?').firstMatch(lower);
    if (ftIn != null) {
      _heightFeet = (int.tryParse(ftIn.group(1) ?? '') ?? 5).clamp(3, 8);
      _heightInches = (int.tryParse(ftIn.group(2) ?? '') ?? 5).clamp(0, 11);
      return;
    }
    final cmStr = _heightToCmText(raw);
    final cm = int.tryParse(cmStr);
    if (cm != null && cm > 0) {
      final totalIn = (cm / 2.54).round();
      _heightFeet = (totalIn ~/ 12).clamp(3, 8);
      _heightInches = (totalIn % 12).clamp(0, 11);
    }
  }

  String _heightToCmText(String heightStr) {
    final m = RegExp(r"(\d+)'(\d+)").firstMatch(heightStr);
    if (m != null) {
      final feet = int.tryParse(m.group(1) ?? '') ?? 0;
      final inches = int.tryParse(m.group(2) ?? '') ?? 0;
      return ((feet * 12 + inches) * 2.54).round().toString();
    }
    return heightStr.replaceAll(RegExp(r'[^0-9]'), '');
  }

  String _incomeToNumericText(String incomeStr) {
    final cleaned = incomeStr.replaceAll(',', '').trim();
    final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(cleaned);
    if (match == null) return '';
    final val = double.tryParse(match.group(1) ?? '');
    if (val == null) return '';
    if (cleaned.toLowerCase().contains('lpa') ||
        cleaned.toLowerCase().contains('lakh')) {
      return (val * 100000).round().toString();
    }
    return val.round().toString();
  }

  String? _nonEmpty(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    try {
      final heightCm = ((_heightFeet * 12 + _heightInches) * 2.54).round();
      final weightKg = int.tryParse(_weightKgCtrl.text.trim());
      final income = double.tryParse(_incomeCtrl.text.trim());

      final payload = <String, dynamic>{
        'height_cm': heightCm,
        if (weightKg != null) 'weight_kg': weightKg,
        'marital_status': _nonEmpty(_maritalStatusCtrl),
        'mother_tongue': _motherTongueCtrl.text.trim() == 'Other'
            ? _nonEmpty(_customMotherTongueCtrl)
            : _nonEmpty(_motherTongueCtrl),
        'known_languages': _nonEmpty(_knownLanguagesCtrl),
        'religion': _nonEmpty(_religionCtrl),
        'caste': _nonEmpty(_casteCtrl),
        'gotra': _nonEmpty(_gotraCtrl),
        'current_location': _nonEmpty(_cityCtrl),
        'email': _nonEmpty(_emailCtrl),
        'education': _nonEmpty(_educationCtrl),
        'institution': _nonEmpty(_institutionCtrl),
        'occupation': _nonEmpty(_occupationCtrl),
        'employer_or_business': _nonEmpty(_employerCtrl),
        'work_location': _nonEmpty(_workLocationCtrl),
        if (income != null) 'income': income,
        'horoscope_details': {
          'time_of_birth': _timeOfBirthCtrl.text.trim(),
          'place_of_birth': _placeOfBirthCtrl.text.trim(),
          'rashi': _rashiCtrl.text.trim(),
          'manglik': _manglikCtrl.text.trim(),
          'graha_details': _grahaDetailsCtrl.text.trim(),
        },
        'family_details': {
          'father': _fatherCtrl.text.trim(),
          'father_age': _fatherAgeCtrl.text.trim(),
          'mother': _motherCtrl.text.trim(),
          'mother_age': _motherAgeCtrl.text.trim(),
          'brothers': _brothersCtrl.text.trim(),
          'brother_details': _brotherDetailsCtrl.text.trim(),
          'sisters': _sistersCtrl.text.trim(),
          'sister_details': _sisterDetailsCtrl.text.trim(),
          if (widget.profile.familyType.isNotEmpty)
            'family_type_and_location': widget.profile.familyType,
          if (widget.profile.familyLocation.isNotEmpty)
            'family_notes': widget.profile.familyLocation,
        },
        'lifestyle_details': {
          'diet': _dietCtrl.text.trim(),
          'smoking': _smokingCtrl.text.trim(),
          'drinking': _drinkingCtrl.text.trim(),
          'instagram_url': _instagramCtrl.text.trim(),
          'facebook_url': _facebookCtrl.text.trim(),
        },
        'address': {
          'full_address': _addressCtrl.text.trim(),
          'city': _cityCtrl.text.trim(),
          'state': _stateCtrl.text.trim(),
          'country': _countryCtrl.text.trim(),
        },
      };

      final updated = await ClientStore.instance.patchMyProfile(payload);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully.')),
      );
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update profile: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const List<String> _motherTongueOptions = [
    'Telugu',
    'Marathi',
    'Hindi',
    'English',
    'Kannada',
    'Tamil',
    'Other',
  ];

  static const List<String> _rashiOptions = [
    'Mesha (Aries)',
    'Vrishabha (Taurus)',
    'Mithuna (Gemini)',
    'Karka (Cancer)',
    'Simha (Leo)',
    'Kanya (Virgo)',
    'Tula (Libra)',
    'Vrishchika (Scorpio)',
    'Dhanu (Sagittarius)',
    'Makara (Capricorn)',
    'Kumbha (Aquarius)',
    'Meena (Pisces)',
  ];

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        decoration: InputDecoration(
          labelText: tr(label),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          isDense: true,
        ),
      ),
    );
  }

  Widget _timePickerField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final picked = await showTimePicker(
            context: context,
            initialTime: TimeOfDay.now(),
          );
          if (picked != null) {
            final h12 = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
            final mm = picked.minute.toString().padLeft(2, '0');
            final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
            setState(() {
              controller.text = '${h12.toString().padLeft(2, '0')}:$mm $period';
            });
          }
        },
        child: IgnorePointer(
          child: TextFormField(
            controller: controller,
            readOnly: true,
            decoration: InputDecoration(
              labelText: tr(label),
              hintText: 'Tap to pick time',
              suffixIcon: const Icon(Icons.access_time_rounded),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              isDense: true,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dropdownField(
    String label,
    TextEditingController controller,
    List<String> options,
  ) {
    final current = controller.text.trim();
    final items = options.contains(current) || current.isEmpty
        ? options
        : [current, ...options];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: current.isEmpty ? null : current,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: tr(label),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          isDense: true,
        ),
        items: items
            .map((opt) => DropdownMenuItem(
                  value: opt,
                  child: Text(tr(opt), overflow: TextOverflow.ellipsis),
                ))
            .toList(),
        onChanged: (v) {
          if (v != null) setState(() => controller.text = v);
        },
      ),
    );
  }

  Widget _choiceChipsField(
    String label,
    TextEditingController controller,
    List<String> options,
  ) {
    final current = controller.text.trim();
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(label),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: options.map((opt) {
              final selected = current == opt;
              return ChoiceChip(
                label: Text(tr(opt)),
                selected: selected,
                onSelected: (_) => setState(() => controller.text = opt),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _segmentedField(
    String label,
    TextEditingController controller,
    List<String> options,
  ) {
    final current = controller.text.trim();
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(label),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Row(
              children: options.map((opt) {
                final selected = current == opt;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => controller.text = opt),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color:
                            selected ? colorScheme.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Text(
                        tr(opt),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lockedField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: value,
        enabled: false,
        decoration: InputDecoration(
          labelText: tr(label),
          helperText: 'Cannot be changed',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          isDense: true,
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(title),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Edit Profile')),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(tr('Save')),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section('Locked Details', [
              _lockedField('Name', p.fullName),
              _lockedField('Date of Birth',
                  p.dob.isNotEmpty ? '${p.dob} (${p.age} yrs)' : '${p.age} yrs'),
              _lockedField('Mobile Number', p.phone),
              _lockedField('WhatsApp Number', p.whatsappNumber),
            ]),
            _section('1. Basic Details', [
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<int>(
                        value: _heightFeet,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: tr('Height (Feet)'),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          isDense: true,
                        ),
                        items: [3, 4, 5, 6, 7, 8]
                            .map((f) => DropdownMenuItem<int>(
                                  value: f,
                                  child: Text('$f ft'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _heightFeet = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownButtonFormField<int>(
                        value: _heightInches,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: tr('Height (Inches)'),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          isDense: true,
                        ),
                        items: List<int>.generate(12, (i) => i)
                            .map((inch) => DropdownMenuItem<int>(
                                  value: inch,
                                  child: Text('$inch in'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _heightInches = v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              _field(
                'Weight (kg)',
                _weightKgCtrl,
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = int.tryParse(v.trim());
                  if (n == null || n < 25 || n > 250) {
                    return 'Enter weight between 25 and 250 kg';
                  }
                  return null;
                },
              ),
              _choiceChipsField('Marital Status', _maritalStatusCtrl, const [
                'Never Married',
                'Divorced',
                'Widowed',
                'Awaiting divorce',
              ]),
              _dropdownField(
                  'Mother Tongue', _motherTongueCtrl, _motherTongueOptions),
              if (_motherTongueCtrl.text.trim() == 'Other')
                _field(
                  'Enter Mother Tongue',
                  _customMotherTongueCtrl,
                  validator: (v) {
                    if (_motherTongueCtrl.text.trim() == 'Other' &&
                        (v == null || v.trim().isEmpty)) {
                      return 'Please enter your mother tongue';
                    }
                    return null;
                  },
                ),
              _field('Known Languages', _knownLanguagesCtrl),
            ]),
            _section('2. Community', [
              _field('Religion', _religionCtrl),
              _field('Caste', _casteCtrl),
              _field('Gotra', _gotraCtrl),
            ]),
            _section('3. Horoscope', [
              _timePickerField('Time of Birth', _timeOfBirthCtrl),
              _field('Place of Birth', _placeOfBirthCtrl),
              _dropdownField('Rashi', _rashiCtrl, _rashiOptions),
              _segmentedField(
                  'Manglik', _manglikCtrl, const ['Yes', 'No', 'Not sure']),
              _field('Graha Details', _grahaDetailsCtrl, maxLines: 2),
            ]),
            _section('4. Education & Career', [
              _field('Qualification', _educationCtrl),
              _field('Institution', _institutionCtrl),
              _field('Occupation', _occupationCtrl),
              _field('Company', _employerCtrl),
              _field('Work Location', _workLocationCtrl),
              _field(
                'Annual Income (INR)',
                _incomeCtrl,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final n = int.tryParse(t);
                  if (n == null || n < 0) {
                    return 'Enter a valid non-negative income';
                  }
                  return null;
                },
              ),
            ]),
            _section('5. Family', [
              _field('Father', _fatherCtrl),
              _field(
                "Father's Age",
                _fatherAgeCtrl,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final n = int.tryParse(t);
                  if (n == null || n < 18 || n > 120) {
                    return 'Enter a valid age (18-120)';
                  }
                  return null;
                },
              ),
              _field('Mother', _motherCtrl),
              _field(
                "Mother's Age",
                _motherAgeCtrl,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final n = int.tryParse(t);
                  if (n == null || n < 18 || n > 120) {
                    return 'Enter a valid age (18-120)';
                  }
                  return null;
                },
              ),
              _field(
                'Brothers',
                _brothersCtrl,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final n = int.tryParse(t);
                  if (n == null || n < 0 || n > 20) {
                    return 'Enter a valid count (0-20)';
                  }
                  return null;
                },
              ),
              _field('Brother Details', _brotherDetailsCtrl, maxLines: 2),
              _field(
                'Sisters',
                _sistersCtrl,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final n = int.tryParse(t);
                  if (n == null || n < 0 || n > 20) {
                    return 'Enter a valid count (0-20)';
                  }
                  return null;
                },
              ),
              _field('Sister Details', _sisterDetailsCtrl, maxLines: 2),
            ]),
            _section('6. Lifestyle & Location', [
              _segmentedField('Diet', _dietCtrl,
                  const ['Vegetarian', 'Eggetarian', 'Non-veg']),
              _segmentedField(
                  'Smoking', _smokingCtrl, const ['No', 'Sometimes', 'Yes']),
              _segmentedField(
                  'Drinking', _drinkingCtrl, const ['No', 'Sometimes', 'Yes']),
              _field('City', _cityCtrl),
              _field('State', _stateCtrl),
              _field('Country', _countryCtrl),
            ]),
            _section('7. Contact & Address', [
              _field(
                'Email',
                _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              _field('Address', _addressCtrl, maxLines: 2),
            ]),
            _section('8. Social Profiles', [
              _field(
                'Instagram Profile Link',
                _instagramCtrl,
                keyboardType: TextInputType.url,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final uri = Uri.tryParse(
                    t.startsWith('http://') || t.startsWith('https://')
                        ? t
                        : 'https://$t',
                  );
                  if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
                    return 'Enter a valid URL';
                  }
                  return null;
                },
              ),
              _field(
                'Facebook Profile Link',
                _facebookCtrl,
                keyboardType: TextInputType.url,
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  final uri = Uri.tryParse(
                    t.startsWith('http://') || t.startsWith('https://')
                        ? t
                        : 'https://$t',
                  );
                  if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
                    return 'Enter a valid URL';
                  }
                  return null;
                },
              ),
            ]),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? tr('Saving...') : tr('Save Changes')),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SocialLinksCard extends StatelessWidget {
  const _SocialLinksCard({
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
            child: Text(
              tr('8. Social Profiles').toUpperCase(),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: colorScheme.onSurface,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: _SocialLinkRow(label: 'Instagram', url: instagramUrl),
                ),
                const DashedDivider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: _SocialLinkRow(label: 'Facebook', url: facebookUrl),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialLinkRow extends StatelessWidget {
  const _SocialLinkRow({required this.label, required this.url});

  final String label;
  final String url;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasUrl = url.trim().isNotEmpty;
    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Text(
            tr(label),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
        ),
        Expanded(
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
                            color: colorScheme.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.open_in_new, size: 16, color: colorScheme.primary),
                    ],
                  ),
                )
              : const Text('—'),
        ),
      ],
    );
  }
}
