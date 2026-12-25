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

class BrideBiodataExportScreen extends StatefulWidget {
  final ProfileGender gender;

  const BrideBiodataExportScreen({
    super.key,
    this.gender = ProfileGender.bride,
  });

  @override
  State<BrideBiodataExportScreen> createState() =>
      _BrideBiodataExportScreenState();
}

class _BrideBiodataExportScreenState extends State<BrideBiodataExportScreen> {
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

  Future<Uint8List?> _renderBiodataPng(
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
            child: _FormattedBiodataSheet(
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
      // Wait for layout & MemoryImage decoding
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
    final fallback = widget.gender == ProfileGender.bride ? 'bride' : 'groom';
    final namePart = base.isEmpty ? fallback : base;
    return uidClean.isNotEmpty
        ? '${namePart}_${uidClean}_biodata.png'
        : '${namePart}_biodata.png';
  }

  Future<void> _downloadSelected(List<Profile> selectedBrides) async {
    if (_generating || selectedBrides.isEmpty) return;
    setState(() => _generating = true);

    String? targetDir;
    if (!kIsWeb && selectedBrides.length > 1) {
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
        dialogTitle: tr('Select folder to save formatted biodata images'),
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
            'Generating formatted biodata (${selectedBrides.length})...\nPlease wait',
        task: () async {
          for (final p in selectedBrides) {
            final bytes = await _renderBiodataPng(context, p);
            if (bytes == null) continue;
            final fileName = _safeFileName(p);

            if (targetDir != null && !kIsWeb) {
              final sep = Platform.pathSeparator;
              final file = File('$targetDir$sep$fileName');
              await file.writeAsBytes(bytes);
              savedCount++;
            } else {
              final savedPath = await FilePicker.saveFile(
                dialogTitle: tr('Save Formatted Biodata'),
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
                  ? 'Saved $savedCount formatted biodata image(s) to $targetDir'
                  : 'Downloaded $savedCount formatted biodata image(s).',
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
    final isBride = widget.gender == ProfileGender.bride;
    final genderLabel = isBride ? 'Bride' : 'Groom';
    final genderLower = isBride ? 'bride' : 'groom';

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Formatted Biodata ($genderLabel)')),
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final allBrides = isBride ? store.brides : store.grooms;
          final q = _search.trim().toLowerCase();
          final filtered = allBrides.where((p) {
            if (q.isEmpty) return true;
            return p.fullName.toLowerCase().contains(q) ||
                p.id.toLowerCase().contains(q) ||
                p.uniqueId.toLowerCase().contains(q) ||
                p.city.toLowerCase().contains(q) ||
                p.occupation.toLowerCase().contains(q);
          }).toList();

          final allFilteredSelected = filtered.isNotEmpty &&
              filtered.every((p) => _selectedIds.contains(p.id));
          final selectedBrides =
              allBrides.where((p) => _selectedIds.contains(p.id)).toList();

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
                            hintText:
                                tr('Search $genderLower by name, unique ID, city...'),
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
                              '${selectedBrides.length} ${tr('selected')}',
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
                          tr('No matching $genderLower profiles found.'),
                          style: const TextStyle(color: AppColors.textSecondary),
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
                                    '$idLabel • ${p.age} yrs${p.height.isNotEmpty ? ' • ${p.height}' : ''}',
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
          final isBride = widget.gender == ProfileGender.bride;
          final genderLabel = isBride ? 'Bride' : 'Groom';
          final pool = isBride ? store.brides : store.grooms;
          final selectedBrides =
              pool.where((p) => _selectedIds.contains(p.id)).toList();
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
                      onPressed: (_generating || selectedBrides.isEmpty)
                          ? null
                          : () => _downloadSelected(selectedBrides),
                      icon: const Icon(Icons.download_rounded),
                      label: Text(
                        selectedBrides.isEmpty
                            ? tr('Select ${genderLabel}s to Download')
                            : '${tr('Download Formatted Biodata')} (${selectedBrides.length})',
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

class _FormattedBiodataSheet extends StatelessWidget {
  final Profile profile;
  final Uint8List? photoBytes;
  final Uint8List? kundliBytes;

  const _FormattedBiodataSheet({
    required this.profile,
    required this.photoBytes,
    required this.kundliBytes,
  });

  Widget _pill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0284C7),
        ),
      ),
    );
  }

  Widget _section(String title, List<(String, String)> rows) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFFE0F2FE),
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: Color(0xFF0C4A6E),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: rows.map((r) {
                final val = r.$2.trim().isEmpty ? '—' : r.$2.trim();
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 220,
                        child: Text(
                          r.$1,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          val,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final idDisplay = profile.uniqueId.trim().isNotEmpty
        ? profile.uniqueId.trim()
        : '—';

    return Container(
      width: 794,
      color: const Color(0xFFF4FAFF),
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF0284C7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'NAMO MATRIMONY • BIODATA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                Text(
                  idDisplay,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Profile Header Card (Single Photo, Full Name, Age, Height, Marital Status)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFBAE6FD)),
            ),
            child: Row(
              children: [
                Container(
                  width: 115,
                  height: 145,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFBAE6FD)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: photoBytes != null
                      ? Image.memory(photoBytes!, fit: BoxFit.cover)
                      : const Icon(
                          Icons.person_outline,
                          size: 56,
                          color: Color(0xFF0284C7),
                        ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.fullName,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _pill('${profile.age} yrs'),
                          if (profile.height.trim().isNotEmpty)
                            _pill(profile.height.trim()),
                          if (profile.maritalStatus.trim().isNotEmpty)
                            _pill(profile.maritalStatus.trim()),
                        ],
                      ),
                    ],
                  ),
                ),
                if (kundliBytes != null) ...[
                  const SizedBox(width: 16),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 130,
                        height: 145,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4FAFF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFBAE6FD)),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.memory(
                          kundliBytes!,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'KUNDLI',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          _section('1. Basic Details / मूलभूत माहिती', [
            ('Name / नाव', profile.fullName),
            ('Gender / लिंग', profile.gender == ProfileGender.bride ? 'Female' : 'Male'),
            (
              'Date of Birth / जन्मतारीख',
              '${formatDate(profile.dateOfBirth)} (${profile.age} yrs)',
            ),
            ('Height / उंची', profile.height),
            ('Marital Status / वैवाहिक स्थिती', profile.maritalStatus),
            ('Mother Tongue / मातृभाषा', profile.motherTongue),
            ('Known Languages / अवगत भाषा', profile.knownLanguages),
          ]),
          const SizedBox(height: 12),

          _section('2. Community / समाज माहिती', [
            ('Religion / धर्म', profile.religion),
            ('Caste / जात', profile.caste),
            ('Gotra / गोत्र', profile.gotra),
          ]),
          const SizedBox(height: 12),

          _section('3. Horoscope / पत्रिका माहिती', [
            ('Time of Birth / जन्म वेळ', profile.timeOfBirth),
            ('Place of Birth / जन्म ठिकाण', profile.placeOfBirth),
            ('Rashi / राशी', profile.rashi),
          ]),
          const SizedBox(height: 12),

          _section('4. Education & Career / शिक्षण व व्यवसाय', [
            ('Qualification / शिक्षण', profile.qualification),
            ('Occupation / व्यवसाय', profile.occupation),
            ('Income / उत्पन्न', profile.annualIncome),
          ]),
          const SizedBox(height: 12),

          _section('5. Family / कौटुंबिक माहिती', [
            ('Father / वडील', profile.fatherNameAndOccupation),
            ('Mother / आई', profile.motherNameAndOccupation),
          ]),
        ],
      ),
    );
  }
}
