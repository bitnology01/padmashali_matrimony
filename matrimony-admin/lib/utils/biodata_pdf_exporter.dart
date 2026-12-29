import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Maximum number of profiles/pages allowed in a single biodata PDF export.
const int maxBiodataPdfPages = 50;

/// Rendered raster page ready to be embedded onto an A4 PDF page.
class BiodataPdfPageImage {
  final int width;
  final int height;
  final Uint8List rgbBytes;

  const BiodataPdfPageImage({
    required this.width,
    required this.height,
    required this.rgbBytes,
  });
}

/// Renders an offscreen biodata [sheet] widget into an RGB [BiodataPdfPageImage].
Future<BiodataPdfPageImage?> renderSheetToPdfPageImage(
  BuildContext context,
  Widget sheet, {
  double pixelRatio = 1.75,
}) async {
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
          child: sheet,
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

    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final width = image.width;
      final height = image.height;
      final rgbaData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (rgbaData == null) return null;

      final rgba = rgbaData.buffer.asUint8List();
      final pixelCount = width * height;
      final rgb = Uint8List(pixelCount * 3);

      for (var i = 0, s = 0, d = 0; i < pixelCount; i++, s += 4, d += 3) {
        final a = rgba[s + 3];
        if (a == 255) {
          rgb[d] = rgba[s];
          rgb[d + 1] = rgba[s + 1];
          rgb[d + 2] = rgba[s + 2];
        } else if (a == 0) {
          rgb[d] = 255;
          rgb[d + 1] = 255;
          rgb[d + 2] = 255;
        } else {
          final inv = 255 - a;
          rgb[d] = (rgba[s] * a + 255 * inv) ~/ 255;
          rgb[d + 1] = (rgba[s + 1] * a + 255 * inv) ~/ 255;
          rgb[d + 2] = (rgba[s + 2] * a + 255 * inv) ~/ 255;
        }
      }

      return BiodataPdfPageImage(
        width: width,
        height: height,
        rgbBytes: rgb,
      );
    } finally {
      image.dispose();
    }
  } finally {
    entry.remove();
  }
}

/// Builds a single A4 PDF document with exactly one profile image per A4 page.
/// Each image is scaled proportionally to fit inside the A4 page with no overflow.
Uint8List buildA4BiodataPdf(List<BiodataPdfPageImage> pages) {
  const double pageW = 595.0; // A4 width in pt
  const double pageH = 842.0; // A4 height in pt
  const double margin = 12.0;
  const double availW = pageW - (margin * 2);
  const double availH = pageH - (margin * 2);

  final totalPages = pages.length;
  final out = BytesBuilder();
  void writeAscii(String s) => out.add(latin1.encode(s));

  final offsets = <int>[0]; // 1-based object offsets
  writeAscii('%PDF-1.4\n');

  // Object layout:
  // 1: Catalog
  // 2: Pages
  // For page i (0..totalPages-1):
  //   pageId    = 3 + i * 3
  //   contentId = 4 + i * 3
  //   imageId   = 5 + i * 3
  final pageObjIds = <int>[
    for (var i = 0; i < totalPages; i++) 3 + (i * 3),
  ];

  void startObj(int id, String body) {
    offsets.add(out.length);
    writeAscii('$id 0 obj\n$body\nendobj\n');
  }

  startObj(1, '<< /Type /Catalog /Pages 2 0 R >>');
  startObj(
    2,
    '<< /Type /Pages /Kids [${pageObjIds.map((id) => '$id 0 R').join(' ')}] /Count $totalPages >>',
  );

  for (var i = 0; i < totalPages; i++) {
    final page = pages[i];
    final pageId = 3 + (i * 3);
    final contentId = pageId + 1;
    final imageId = pageId + 2;

    final scale = math.min(availW / page.width, availH / page.height);
    final drawW = (page.width * scale).toStringAsFixed(2);
    final drawH = (page.height * scale).toStringAsFixed(2);
    final drawX = ((pageW - (page.width * scale)) / 2).toStringAsFixed(2);
    final drawY = ((pageH - (page.height * scale)) / 2).toStringAsFixed(2);

    final contentStream = 'q\n$drawW 0 0 $drawH $drawX $drawY cm\n/Im$i Do\nQ\n';
    final contentBytes = latin1.encode(contentStream);
    final compressedRgb = zlib.encode(page.rgbBytes);

    startObj(
      pageId,
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
      '/Resources << /XObject << /Im$i $imageId 0 R >> >> '
      '/Contents $contentId 0 R >>',
    );

    offsets.add(out.length);
    writeAscii(
      '$contentId 0 obj\n<< /Length ${contentBytes.length} >>\nstream\n',
    );
    out.add(contentBytes);
    writeAscii('\nendstream\nendobj\n');

    offsets.add(out.length);
    writeAscii(
      '$imageId 0 obj\n'
      '<< /Type /XObject /Subtype /Image '
      '/Width ${page.width} /Height ${page.height} '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 '
      '/Filter /FlateDecode /Length ${compressedRgb.length} >>\n'
      'stream\n',
    );
    out.add(compressedRgb);
    writeAscii('\nendstream\nendobj\n');
  }

  final xrefOffset = out.length;
  final objCount = offsets.length;
  writeAscii('xref\n0 $objCount\n0000000000 65535 f \n');
  for (var i = 1; i < objCount; i++) {
    writeAscii('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
  }
  writeAscii(
    'trailer\n<< /Size $objCount /Root 1 0 R >>\nstartxref\n$xrefOffset\n%%EOF\n',
  );

  return out.toBytes();
}
