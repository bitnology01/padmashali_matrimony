import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/app_language.dart';
import '../services/client_store.dart';
import 'change_password_screen.dart';

class MyProfileScreen extends StatefulWidget {
  const MyProfileScreen({
    super.key,
    required this.profile,
    required this.onUpdateProfile,
  });

  final ProfileModel profile;
  final void Function(ProfileModel updated) onUpdateProfile;

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  bool _isPhotoBusy = false;

  Future<void> _uploadPhoto() async {
    if (_isPhotoBusy) return;
    if (widget.profile.photos.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 3 photos allowed per profile.'),
        ),
      );
      return;
    }

    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;

    setState(() => _isPhotoBusy = true);
    try {
      final bytes = await file.xFile.readAsBytes();
      await ClientStore.instance.uploadPhoto(bytes, file.name);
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

  Future<void> _deletePhoto(int index) async {
    if (_isPhotoBusy || index >= widget.profile.photoIds.length) return;
    if (widget.profile.photos.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'At least one primary photo is compulsory and cannot be deleted.',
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
                              return p.nativePlace;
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

        // My Photo Gallery (Max 3 photos per PRD 9)
        Row(
          children: [
            Expanded(
              child: Text(
                'My Photo Gallery (${p.photos.length}/3)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            TextButton.icon(
              onPressed: p.photos.length < 3 && !_isPhotoBusy
                  ? _uploadPhoto
                  : null,
              icon: _isPhotoBusy
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_a_photo_outlined, size: 18),
              label: const Text('Add Photo'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(3, (index) {
            final hasPhoto = index < p.photos.length;
            final isPrimary = hasPhoto && index == p.primaryPhotoIndex;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index < 2 ? 10 : 0),
                child: hasPhoto
                    ? InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => _FullScreenPhotoPage(
                                photo: p.photos[index],
                                title: 'Photo ${index + 1}',
                                initials: p.initials,
                                color: p.avatarColor,
                                photoIndex: index + 1,
                                totalPhotos: p.photos.length,
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 112,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: p.avatarColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isPrimary
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                              width: isPrimary ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  if (isPrimary)
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colorScheme.primary,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'Primary',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    Flexible(
                                      child: InkWell(
                                        onTap: () => _setPrimaryPhoto(index),
                                        child: const Text(
                                          'Primary',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                    ),
                                  InkWell(
                                    onTap: () => _deletePhoto(index),
                                    child: Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                      color: p.photos.length <= 1
                                          ? Colors.grey
                                          : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                              if (p.photos[index].startsWith('http://') ||
                                  p.photos[index].startsWith('https://'))
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        p.photos[index],
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.topCenter,
                                      ),
                                    ),
                                  ),
                                )
                              else if (p.photos[index].startsWith('assets/'))
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.asset(
                                        p.photos[index],
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        alignment: Alignment.topCenter,
                                      ),
                                    ),
                                  ),
                                )
                              else ...[
                                Icon(Icons.image_outlined, color: p.avatarColor),
                                Text(
                                  p.photos[index],
                                  style: const TextStyle(fontSize: 11),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    : InkWell(
                        onTap: _isPhotoBusy ? null : _uploadPhoto,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 112,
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
                                'Add Photo',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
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
            ('Nakshatra', _val(p.nakshatra)),
            ('Pada', _val(p.pada)),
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
            ("Father's Age", _val(p.fatherOccupation)),
            ('Mother', _val(p.motherName)),
            ("Mother's Age", _val(p.motherOccupation)),
            ('Brothers', _val(p.brothers)),
            ('Brother Details', _val(p.brotherDetails)),
            ('Sisters', _val(p.sisters)),
            ('Sister Details', _val(p.sisterDetails)),
            ('Native Place', _val(p.nativePlace)),
          ],
        ),
        _ProfileInfoBlock(
          title: '6. Lifestyle & Location',
          items: [
            ('Diet', _val(p.diet)),
            ('Smoking', _val(p.smoking)),
            ('Drinking', _val(p.drinking)),
            ('Hobbies', _val(p.hobbies)),
            ('City', _val(p.city.isNotEmpty ? p.city : p.currentLocation)),
            ('State', _val(p.state)),
            ('Country', _val(p.country)),
            ('Willing to Relocate', _val(p.willingToRelocate)),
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
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ChangePasswordScreen(
                  isFirstLogin: false,
                ),
              ),
            );
          },
          icon: const Icon(Icons.lock_reset_rounded),
          label: Text(tr('Change Password')),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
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
            Text(
              tr(title),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const Divider(height: 18),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 120,
                      child: Text(
                        tr(item.$1),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                    Expanded(child: Text(tr(item.$2))),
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

class _FullScreenPhotoPage extends StatelessWidget {
  const _FullScreenPhotoPage({
    required this.photo,
    required this.title,
    required this.initials,
    required this.color,
    required this.photoIndex,
    required this.totalPhotos,
  });

  final String photo;
  final String title;
  final String initials;
  final Color color;
  final int photoIndex;
  final int totalPhotos;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('$title ($photoIndex/$totalPhotos)'),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: (photo.startsWith('http://') || photo.startsWith('https://'))
              ? Image.network(photo, fit: BoxFit.contain)
              : photo.startsWith('assets/')
                  ? Image.asset(photo, fit: BoxFit.contain)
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
                            color,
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
                            '$initials • $title',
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
