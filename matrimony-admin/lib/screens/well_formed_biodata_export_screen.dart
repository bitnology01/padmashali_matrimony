import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;

import '../data/demo_data.dart';
import '../models/admin_models.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import '../utils/image_cache_helper.dart';
import '../widgets/common_widgets.dart';

class WellFormedBiodataExportScreen extends StatefulWidget {
  const WellFormedBiodataExportScreen({super.key});

  @override
  State<WellFormedBiodataExportScreen> createState() =>
      _WellFormedBiodataExportScreenState();
}

class _WellFormedBiodataExportScreenState
    extends State<WellFormedBiodataExportScreen> {
  String _search = '';
  final Set<String> _selectedIds = {};
  bool _generating = false;

  Future<Uint8List?> _fetchImageBytes(String? url) async {
    if (url == null || url.trim().isEmpty) return null;
    final trimmed = url.trim();
    try {
      final file = await DefaultCacheManager()
          .getSingleFile(trimmed, key: stableImageCacheKey(trimmed))
          .timeout(const Duration(seconds: 15));
      final cachedBytes = await file.readAsBytes();
      if (cachedBytes.isNotEmpty) {
        return cachedBytes;
      }
    } catch (_) {
      // Fall back to direct HTTP fetch if cache read fails
    }
    try {
      final resp = await http
          .get(Uri.parse(trimmed))
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        return resp.bodyBytes;
      }
    } catch (_) {
      // Ignore network failure for individual image
    }
    return null;
  }

  Future<Uint8List?> _renderWellFormedPng(
    BuildContext context,
    Profile profile,
  ) async {
    final results = await Future.wait([
      _fetchImageBytes(profile.primaryImageUrl),
      _fetchImageBytes(profile.kundliPhoto?.imageUrl),
    ]);
    final photoBytes = results[0];
    final kundliBytes = results[1];
    if (!context.mounted) return null;

    final boundaryKey = GlobalKey();
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -4000,
        top: 0,
        child: Material(
          color: Colors.white,
          child: RepaintBoundary(
            key: boundaryKey,
            child: _WellFormedBiodataSheet(
              profile: profile,
              photoBytes: photoBytes,
              kundliBytes: kundliBytes,
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await WidgetsBinding.instance.endOfFrame;

      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }

  String _safeFileName(Profile p) {
    final base = p.fullName
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final uidClean = p.uniqueId
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fallback = p.gender == ProfileGender.bride ? 'bride' : 'groom';
    final namePart = base.isEmpty ? fallback : base;
    return uidClean.isNotEmpty
        ? '${uidClean}_${namePart}_well_formed_biodata.png'
        : '${namePart}_well_formed_biodata.png';
  }

  int _compareUniqueId(Profile a, Profile b) {
    final ua = a.uniqueId.trim();
    final ub = b.uniqueId.trim();
    if (ua.isEmpty && ub.isEmpty) {
      return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
    }
    if (ua.isEmpty) return 1;
    if (ub.isEmpty) return -1;
    final na = int.tryParse(ua.replaceAll(RegExp(r'[^0-9]'), ''));
    final nb = int.tryParse(ub.replaceAll(RegExp(r'[^0-9]'), ''));
    if (na != null && nb != null && na != nb) {
      return na.compareTo(nb);
    }
    return ua.toLowerCase().compareTo(ub.toLowerCase());
  }

  Future<void> _downloadSelected(List<Profile> selected) async {
    if (_generating || selected.isEmpty) return;
    setState(() => _generating = true);

    String? targetDir;
    if (!kIsWeb && selected.length > 1) {
      if (Platform.isAndroid) {
        const storageChannel =
            MethodChannel('com.example.matrimony_admin/storage');
        final granted = await storageChannel
                .invokeMethod<bool>('requestStoragePermission') ??
            false;
        if (!granted) {
          if (mounted) {
            setState(() => _generating = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  tr('Storage permission is required to save multiple biodata images.'),
                ),
              ),
            );
          }
          return;
        }
      }
      targetDir = await FilePicker.getDirectoryPath(
        dialogTitle: tr('Select folder to save well-formed biodata images'),
      );
      if (targetDir == null) {
        if (mounted) setState(() => _generating = false);
        return;
      }
    }

    int savedCount = 0;
    try {
      await runWithSkyBlurLoader(
        context: context,
        message:
            'Generating well-formed biodata (${selected.length})...\nPlease wait',
        task: () async {
          for (final p in selected) {
            final bytes = await _renderWellFormedPng(context, p);
            if (bytes == null) continue;
            final fileName = _safeFileName(p);

            if (targetDir != null && !kIsWeb) {
              final sep = Platform.pathSeparator;
              final file = File('$targetDir$sep$fileName');
              await file.writeAsBytes(bytes);
              savedCount++;
            } else {
              final savedPath = await FilePicker.saveFile(
                dialogTitle: tr('Save Well-Formed Biodata'),
                fileName: fileName,
                bytes: bytes,
              );
              if (savedPath != null || kIsWeb) {
                savedCount++;
              }
            }
          }
        },
      );

      if (!mounted) return;
      if (savedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              targetDir != null
                  ? 'Saved $savedCount well-formed biodata image(s) to $targetDir'
                  : 'Downloaded $savedCount well-formed biodata image(s).',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to generate biodata: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = DemoStore.instance;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Well-Formed Biodata')),
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final allProfiles = [...store.brides, ...store.grooms]
            ..sort(_compareUniqueId);
          final q = _search.trim().toLowerCase();
          final filtered = allProfiles.where((p) {
            if (q.isEmpty) return true;
            final genderWord =
                p.gender == ProfileGender.bride ? 'bride' : 'groom';
            return p.uniqueId.toLowerCase().contains(q) ||
                p.fullName.toLowerCase().contains(q) ||
                p.id.toLowerCase().contains(q) ||
                p.city.toLowerCase().contains(q) ||
                p.occupation.toLowerCase().contains(q) ||
                genderWord.contains(q);
          }).toList();

          final allFilteredSelected = filtered.isNotEmpty &&
              filtered.every((p) => _selectedIds.contains(p.id));
          final selected =
              allProfiles.where((p) => _selectedIds.contains(p.id)).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      children: [
                        TextField(
                          onChanged: (v) => setState(() => _search = v),
                          decoration: InputDecoration(
                            hintText: tr(
                                'Search bride or groom by unique ID, name, city...'),
                            prefixIcon: const Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: filtered.isEmpty
                                  ? null
                                  : () {
                                      setState(() {
                                        if (allFilteredSelected) {
                                          for (final p in filtered) {
                                            _selectedIds.remove(p.id);
                                          }
                                        } else {
                                          for (final p in filtered) {
                                            _selectedIds.add(p.id);
                                          }
                                        }
                                      });
                                    },
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: allFilteredSelected,
                                    onChanged: filtered.isEmpty
                                        ? null
                                        : (_) {
                                            setState(() {
                                              if (allFilteredSelected) {
                                                for (final p in filtered) {
                                                  _selectedIds.remove(p.id);
                                                }
                                              } else {
                                                for (final p in filtered) {
                                                  _selectedIds.add(p.id);
                                                }
                                              }
                                            });
                                          },
                                  ),
                                  Text(
                                    allFilteredSelected
                                        ? tr('Deselect All')
                                        : tr('Select All'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${selected.length} ${tr('selected')}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          tr('No matching bride or groom profiles found.'),
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                        itemCount: filtered.length,
                        itemBuilder: (context, idx) {
                          final p = filtered[idx];
                          final checked = _selectedIds.contains(p.id);
                          final imgUrl = p.primaryThumbnailUrl;
                          final idLabel = p.uniqueId.trim().isNotEmpty
                              ? p.uniqueId.trim()
                              : '—';
                          final roleLabel =
                              p.gender == ProfileGender.bride ? 'Bride' : 'Groom';
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 760),
                              child: Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: checked
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                                child: CheckboxListTile(
                                  value: checked,
                                  onChanged: (v) {
                                    setState(() {
                                      if (v == true) {
                                        _selectedIds.add(p.id);
                                      } else {
                                        _selectedIds.remove(p.id);
                                      }
                                    });
                                  },
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                  secondary: Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      color: AppColors.primaryContainer,
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: imgUrl != null && imgUrl.isNotEmpty
                                        ? cachedNetworkImage(
                                            imgUrl,
                                            fit: BoxFit.cover,
                                            errorWidget: (_, _, _) =>
                                                const Icon(
                                              Icons.person_outline,
                                              color: AppColors.primary,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.person_outline,
                                            color: AppColors.primary,
                                          ),
                                  ),
                                  title: Text(
                                    p.fullName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '#$idLabel • $roleLabel • ${p.age} yrs${p.height.isNotEmpty ? ' • ${p.height}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final allProfiles = [...store.brides, ...store.grooms];
          final selected =
              allProfiles.where((p) => _selectedIds.contains(p.id)).toList();
          return SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: (_generating || selected.isEmpty)
                          ? null
                          : () => _downloadSelected(selected),
                      icon: const Icon(Icons.download_rounded),
                      label: Text(
                        selected.isEmpty
                            ? tr('Select Profiles to Download')
                            : '${tr('Download Well-Formed Biodata')} (${selected.length})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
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

class _WellFormedBiodataSheet extends StatelessWidget {
  final Profile profile;
  final Uint8List? photoBytes;
  final Uint8List? kundliBytes;

  const _WellFormedBiodataSheet({
    required this.profile,
    required this.photoBytes,
    required this.kundliBytes,
  });

  Widget _sectionHeading(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
            color: Color(0xFF7C2D12),
          ),
        ),
        const SizedBox(height: 4),
        Container(height: 1.5, color: const Color(0xFFD97706)),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _styledRow(String label, String value, {bool shaded = false}) {
    final clean = value.trim().isEmpty ? '—' : value.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: shaded ? const Color(0xFFFFF6EC) : Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: shaded ? const Color(0xFFFED7AA) : const Color(0xFFF5EFE6),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 175,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF78350F),
              ),
            ),
          ),
          const Text(
            ':  ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF7C2D12),
            ),
          ),
          Expanded(
            child: Text(
              clean,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uniqueNumber = profile.uniqueId.trim().isNotEmpty
        ? profile.uniqueId.trim()
        : '—';
    final fullAddressParts = [
      profile.addressLine.trim(),
      profile.city.trim(),
      profile.state.trim(),
      profile.country.trim(),
    ].where((e) => e.isNotEmpty).toList();
    final fullAddress =
        fullAddressParts.isEmpty ? '—' : fullAddressParts.join(', ');

    final brothersText = [
      profile.brothers.trim(),
      profile.brotherDetails.trim(),
    ].where((e) => e.isNotEmpty).join(' • ');
    final sistersText = [
      profile.sisters.trim(),
      profile.sisterDetails.trim(),
    ].where((e) => e.isNotEmpty).join(' • ');

    final personalRows = <(String, String)>[
      ('Name', profile.fullName),
      ('Gender', profile.gender == ProfileGender.bride ? 'Bride' : 'Groom'),
      (
        'Date of Birth',
        '${formatDate(profile.dateOfBirth)} (${profile.age} yrs)',
      ),
      ('Time of Birth', profile.timeOfBirth),
      ('Place of Birth', profile.placeOfBirth),
      ('Rashi', profile.rashi),
      ('Height', profile.height),
      ('Marital Status', profile.maritalStatus),
      ('Religion / Caste', '${profile.religion} • ${profile.caste}'),
      ('Gotra', profile.gotra),
      ('Mother Tongue', profile.motherTongue),
      ('Known Languages', profile.knownLanguages),
      ('Qualification', profile.qualification),
      ('Occupation', profile.occupation),
      ('Company / Business', profile.employerOrBusiness),
      ('Annual Income', profile.annualIncome),
    ];

    final familyRows = <(String, String)>[
      ('Father', profile.fatherNameAndOccupation),
      ('Mother', profile.motherNameAndOccupation),
      ('Brothers', brothersText),
      ('Sisters', sistersText),
    ];

    final contactRows = <(String, String)>[
      ('Contact Number 1', profile.contactNumber),
      if (profile.contactNumber2.trim().isNotEmpty)
        ('Contact Number 2', profile.contactNumber2),
      if (profile.contactNumber3.trim().isNotEmpty)
        ('Contact Number 3', profile.contactNumber3),
      ('Residential Address', fullAddress),
      if (profile.otherDetails.trim().isNotEmpty)
        ('Other Details', profile.otherDetails),
    ];

    return Container(
      width: 794,
      color: const Color(0xFFFFFDF9),
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF9),
          border: Border.all(color: const Color(0xFF9A3412), width: 1.6),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Header: Ganesha at Top-Left, Centered Title, Unique ID Circle at Top-Right
            SizedBox(
              height: 68,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Image.asset(
                      'assets/images/ganesha_emblem.png',
                      width: 56,
                      height: 66,
                      fit: BoxFit.contain,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text(
                        'NAMO MATRIMONY',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                          color: Color(0xFF7C2D12),
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'BIODATA • ADMIN RECORD',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    right: 0,
                    top: 6,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 46,
                        minHeight: 46,
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: uniqueNumber.length <= 4
                            ? BoxShape.circle
                            : BoxShape.rectangle,
                        borderRadius: uniqueNumber.length <= 4
                            ? null
                            : BorderRadius.circular(999),
                        color: const Color(0xFFFFF7ED),
                        border: Border.all(
                            color: const Color(0xFF9A3412), width: 1.8),
                      ),
                      child: Text(
                        uniqueNumber,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF7C2D12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Personal Details + Portrait Photo on Right
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _sectionHeading('Personal Details'),
                      ...personalRows.asMap().entries.map(
                            (e) => _styledRow(
                              e.value.$1,
                              e.value.$2,
                              shaded: e.key.isEven,
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Container(
                  width: 145,
                  height: 185,
                  margin: const EdgeInsets.only(top: 28),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: const Color(0xFFD97706), width: 1.4),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: photoBytes != null
                      ? Image.memory(photoBytes!, fit: BoxFit.cover)
                      : const Icon(
                          Icons.person_outline,
                          size: 64,
                          color: Color(0xFF9A3412),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Family Details
            _sectionHeading('Family Details'),
            ...familyRows.asMap().entries.map(
                  (e) => _styledRow(
                    e.value.$1,
                    e.value.$2,
                    shaded: e.key.isEven,
                  ),
                ),
            const SizedBox(height: 14),

            // Contact & Address Details
            _sectionHeading('Contact Details'),
            ...contactRows.asMap().entries.map(
                  (e) => _styledRow(
                    e.value.$1,
                    e.value.$2,
                    shaded: e.key.isEven,
                  ),
                ),

            // Kundli Image at Bottom (when present)
            if (kundliBytes != null) ...[
              const SizedBox(height: 14),
              _sectionHeading('Kundli'),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(
                        color: const Color(0xFFD97706), width: 1.3),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight: 260,
                      maxWidth: 420,
                    ),
                    child: Image.memory(
                      kundliBytes!,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
