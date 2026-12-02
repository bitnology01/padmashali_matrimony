import 'package:flutter/material.dart';

import '../models/user_role.dart';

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
  void _addDemoPhoto() {
    if (widget.profile.photos.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 3 photos allowed per profile.'),
        ),
      );
      return;
    }

    final nextPhotos = [
      ...widget.profile.photos,
      'Photo ${widget.profile.photos.length + 1}',
    ];
    widget.onUpdateProfile(widget.profile.copyWith(photos: nextPhotos));
  }

  void _deletePhoto(int index) {
    final nextPhotos = [...widget.profile.photos]..removeAt(index);
    var nextPrimary = widget.profile.primaryPhotoIndex;
    if (nextPrimary >= nextPhotos.length) {
      nextPrimary = nextPhotos.isEmpty ? 0 : nextPhotos.length - 1;
    }
    widget.onUpdateProfile(
      widget.profile.copyWith(
        photos: nextPhotos,
        primaryPhotoIndex: nextPrimary,
      ),
    );
  }

  void _setPrimaryPhoto(int index) {
    widget.onUpdateProfile(widget.profile.copyWith(primaryPhotoIndex: index));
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
                      backgroundImage: p.primaryPhoto != null &&
                              p.primaryPhoto!.startsWith('assets/')
                          ? AssetImage(p.primaryPhoto!)
                          : null,
                      child: p.primaryPhoto != null &&
                              p.primaryPhoto!.startsWith('assets/')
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
                            'Location',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p.currentLocation.split(',').first.trim(),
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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'My Photo Gallery (${p.photos.length}/3)',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            TextButton.icon(
              onPressed: p.photos.length < 3 ? _addDemoPhoto : null,
              icon: const Icon(Icons.add_a_photo_outlined, size: 18),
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
                                    child: const Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                              if (p.photos[index].startsWith('assets/'))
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
                        onTap: _addDemoPhoto,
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
          title: 'Personal & Family (Admin-managed)',
          items: [
            ('DOB', p.dob),
            ('Community', p.community),
            ('Mother Tongue', p.motherTongue),
            ('Native Place', p.nativePlace),
            ('Father', '${p.fatherName} (${p.fatherOccupation})'),
            ('Mother', '${p.motherName} (${p.motherOccupation})'),
            ('Family Type', p.familyType),
          ],
        ),
        _ProfileInfoBlock(
          title: 'Education, Career & About',
          items: [
            ('Qualification', p.education),
            ('Occupation', p.occupation),
            ('Employer', p.employer),
            ('Annual Income', p.annualIncome),
            ('Current Location', p.currentLocation),
            ('About Me', p.aboutMe),
            ('Hobbies', p.hobbies),
          ],
        ),
      ],
    );
  }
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
              title,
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
                        item.$1,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                    Expanded(child: Text(item.$2)),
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
          child: photo.startsWith('assets/')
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
