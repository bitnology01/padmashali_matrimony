import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Shows an interactive image cropper dialog/page and returns the cropped
/// image bytes and updated filename, or `null` if cancelled.
Future<({Uint8List bytes, String filename})?> showImageCropDialog(
  BuildContext context, {
  required Uint8List bytes,
  required String filename,
  String title = 'Crop Image',
}) {
  return Navigator.of(context).push<({Uint8List bytes, String filename})>(
    MaterialPageRoute<({Uint8List bytes, String filename})>(
      fullscreenDialog: true,
      builder: (_) => _ImageCropScreen(
        bytes: bytes,
        filename: filename,
        title: title,
      ),
    ),
  );
}

class _ImageCropScreen extends StatefulWidget {
  const _ImageCropScreen({
    required this.bytes,
    required this.filename,
    required this.title,
  });

  final Uint8List bytes;
  final String filename;
  final String title;

  @override
  State<_ImageCropScreen> createState() => _ImageCropScreenState();
}

enum _DragMode { none, move, topLeft, topRight, bottomLeft, bottomRight }

class _ImageCropScreenState extends State<_ImageCropScreen> {
  ui.Image? _image;
  bool _cropping = false;
  bool _editMode = true;
  Rect _crop = const Rect.fromLTRB(0.0, 0.0, 1.0, 1.0);
  _DragMode _dragMode = _DragMode.none;

  @override
  void initState() {
    super.initState();
    _decodeOriginalImage();
  }

  void _decodeOriginalImage() {
    ui.decodeImageFromList(widget.bytes, (img) {
      if (mounted) {
        final prev = _image;
        setState(() {
          _image = img;
          _crop = const Rect.fromLTRB(0.0, 0.0, 1.0, 1.0);
          _editMode = true;
        });
        prev?.dispose();
      } else {
        img.dispose();
      }
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Rect _fittedImageRect(Size boxSize, ui.Image img) {
    final imgAspect = img.width / img.height;
    final boxAspect = boxSize.width / boxSize.height;
    double w, h;
    if (imgAspect > boxAspect) {
      w = boxSize.width;
      h = w / imgAspect;
    } else {
      h = boxSize.height;
      w = h * imgAspect;
    }
    final left = (boxSize.width - w) / 2;
    final top = (boxSize.height - h) / 2;
    return Rect.fromLTWH(left, top, w, h);
  }

  void _onPanStart(DragStartDetails details, Rect imgRect) {
    final pos = details.localPosition;
    final cropPx = Rect.fromLTRB(
      imgRect.left + _crop.left * imgRect.width,
      imgRect.top + _crop.top * imgRect.height,
      imgRect.left + _crop.right * imgRect.width,
      imgRect.top + _crop.bottom * imgRect.height,
    );

    const hitRadius = 26.0;
    if ((pos - cropPx.topLeft).distance <= hitRadius) {
      _dragMode = _DragMode.topLeft;
    } else if ((pos - cropPx.topRight).distance <= hitRadius) {
      _dragMode = _DragMode.topRight;
    } else if ((pos - cropPx.bottomLeft).distance <= hitRadius) {
      _dragMode = _DragMode.bottomLeft;
    } else if ((pos - cropPx.bottomRight).distance <= hitRadius) {
      _dragMode = _DragMode.bottomRight;
    } else if (cropPx.contains(pos)) {
      _dragMode = _DragMode.move;
    } else {
      _dragMode = _DragMode.none;
    }
  }

  void _onPanUpdate(DragUpdateDetails details, Rect imgRect) {
    if (_dragMode == _DragMode.none || imgRect.width <= 0 || imgRect.height <= 0) {
      return;
    }
    final dx = details.delta.dx / imgRect.width;
    final dy = details.delta.dy / imgRect.height;
    const minSize = 0.1;

    setState(() {
      switch (_dragMode) {
        case _DragMode.move:
          final w = _crop.width;
          final h = _crop.height;
          final newLeft = (_crop.left + dx).clamp(0.0, 1.0 - w);
          final newTop = (_crop.top + dy).clamp(0.0, 1.0 - h);
          _crop = Rect.fromLTWH(newLeft, newTop, w, h);
          break;
        case _DragMode.topLeft:
          final newLeft = (_crop.left + dx).clamp(0.0, _crop.right - minSize);
          final newTop = (_crop.top + dy).clamp(0.0, _crop.bottom - minSize);
          _crop = Rect.fromLTRB(newLeft, newTop, _crop.right, _crop.bottom);
          break;
        case _DragMode.topRight:
          final newRight = (_crop.right + dx).clamp(_crop.left + minSize, 1.0);
          final newTop = (_crop.top + dy).clamp(0.0, _crop.bottom - minSize);
          _crop = Rect.fromLTRB(_crop.left, newTop, newRight, _crop.bottom);
          break;
        case _DragMode.bottomLeft:
          final newLeft = (_crop.left + dx).clamp(0.0, _crop.right - minSize);
          final newBottom = (_crop.bottom + dy).clamp(_crop.top + minSize, 1.0);
          _crop = Rect.fromLTRB(newLeft, _crop.top, _crop.right, newBottom);
          break;
        case _DragMode.bottomRight:
          final newRight = (_crop.right + dx).clamp(_crop.left + minSize, 1.0);
          final newBottom = (_crop.bottom + dy).clamp(_crop.top + minSize, 1.0);
          _crop = Rect.fromLTRB(_crop.left, _crop.top, newRight, newBottom);
          break;
        case _DragMode.none:
          break;
      }
    });
  }

  String _croppedFilename(String original) {
    final dot = original.lastIndexOf('.');
    final base = dot > 0 ? original.substring(0, dot) : original;
    return '$base.png';
  }

  Future<ui.Image> _rotateUiImage90(ui.Image src) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final newW = src.height.toDouble();
    final newH = src.width.toDouble();
    canvas.translate(newW / 2, newH / 2);
    canvas.rotate(math.pi / 2);
    canvas.drawImage(
      src,
      Offset(-src.width / 2, -src.height / 2),
      Paint()..filterQuality = FilterQuality.high,
    );
    final picture = recorder.endRecording();
    final rotated = await picture.toImage(src.height, src.width);
    picture.dispose();
    return rotated;
  }

  Future<void> _rotateCurrentImage() async {
    if (_cropping || _image == null) return;
    final old = _image!;
    final rotated = await _rotateUiImage90(old);
    if (mounted) {
      setState(() {
        _image = rotated;
        _crop = const Rect.fromLTRB(0.0, 0.0, 1.0, 1.0);
      });
      old.dispose();
    } else {
      rotated.dispose();
    }
  }

  void _resetImage() {
    if (_cropping) return;
    _decodeOriginalImage();
  }

  Future<void> _confirmAndSave() async {
    final img = _image;
    if (img == null || _cropping) return;
    setState(() => _cropping = true);

    try {
      final srcRect = Rect.fromLTRB(
        (_crop.left * img.width).floorToDouble(),
        (_crop.top * img.height).floorToDouble(),
        (_crop.right * img.width).ceilToDouble().clamp(1, img.width.toDouble()),
        (_crop.bottom * img.height).ceilToDouble().clamp(1, img.height.toDouble()),
      );
      final rawW = math.max(1.0, srcRect.width);
      final rawH = math.max(1.0, srcRect.height);
      const maxDim = 1600.0;
      final scale = math.min(1.0, maxDim / math.max(rawW, rawH));
      final outW = math.max(1, (rawW * scale).round());
      final outH = math.max(1, (rawH * scale).round());

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImageRect(
        img,
        srcRect,
        Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      final croppedImg = await picture.toImage(outW, outH);
      picture.dispose();

      final byteData =
          await croppedImg.toByteData(format: ui.ImageByteFormat.png);
      croppedImg.dispose();
      final outBytes = byteData?.buffer.asUint8List();
      if (outBytes != null && mounted) {
        Navigator.of(context).pop((
          bytes: outBytes,
          filename: _croppedFilename(widget.filename),
        ));
      }
    } finally {
      if (mounted) setState(() => _cropping = false);
    }
  }

  Widget _topActionPill({
    required IconData icon,
    String? label,
    String? tooltip,
    bool active = false,
    Color? backgroundColor,
    VoidCallback? onTap,
  }) {
    final bg = backgroundColor ??
        (active
            ? const Color(0xFF0284C7).withValues(alpha: 0.3)
            : Colors.white.withValues(alpha: 0.1));
    return Tooltip(
      message: tooltip ?? label ?? '',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: label != null ? 10 : 8,
              vertical: 7,
            ),
            decoration: active && backgroundColor == null
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF38BDF8)),
                  )
                : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: Colors.white),
                if (label != null) ...[
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: backgroundColor != null
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFF1E293B),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF334155)),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact = constraints.maxWidth < 600;
                  final closeBtn = IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 22),
                    onPressed:
                        _cropping ? null : () => Navigator.of(context).pop(),
                    padding: const EdgeInsets.all(4),
                    constraints: const BoxConstraints(),
                  );
                  final titleText = Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  );
                  final rotatePill = _topActionPill(
                    icon: Icons.rotate_right,
                    label: 'Rotate',
                    tooltip: 'Rotate 90°',
                    onTap: img == null || _cropping ? null : _rotateCurrentImage,
                  );
                  final resetPill = _topActionPill(
                    icon: Icons.rotate_left,
                    label: 'Reset',
                    tooltip: 'Reset orientation and crop',
                    onTap: img == null || _cropping ? null : _resetImage,
                  );
                  final editPill = _topActionPill(
                    icon: Icons.edit_outlined,
                    label: isCompact ? (_editMode ? 'Lock' : 'Crop') : null,
                    tooltip: _editMode ? 'Lock crop area' : 'Adjust crop area',
                    active: _editMode,
                    onTap: img == null || _cropping
                        ? null
                        : () => setState(() => _editMode = !_editMode),
                  );
                  final donePill = _topActionPill(
                    icon: Icons.check,
                    label: _cropping ? '...' : 'Done',
                    backgroundColor: const Color(0xFF0284C7),
                    onTap: img == null || _cropping ? null : _confirmAndSave,
                  );

                  if (isCompact) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            closeBtn,
                            const SizedBox(width: 8),
                            Expanded(child: titleText),
                            const SizedBox(width: 8),
                            donePill,
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            rotatePill,
                            const SizedBox(width: 8),
                            resetPill,
                            const SizedBox(width: 8),
                            editPill,
                          ],
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      closeBtn,
                      const SizedBox(width: 10),
                      Expanded(child: titleText),
                      const SizedBox(width: 10),
                      rotatePill,
                      const SizedBox(width: 8),
                      resetPill,
                      const SizedBox(width: 8),
                      editPill,
                      const SizedBox(width: 8),
                      donePill,
                    ],
                  );
                },
              ),
            ),
            Expanded(
              child: img == null
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final imgRect =
                              _fittedImageRect(constraints.biggest, img);
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: _editMode
                                ? (d) => _onPanStart(d, imgRect)
                                : null,
                            onPanUpdate: _editMode
                                ? (d) => _onPanUpdate(d, imgRect)
                                : null,
                            onPanEnd: _editMode
                                ? (_) => _dragMode = _DragMode.none
                                : null,
                            child: Stack(
                              children: [
                                Positioned.fromRect(
                                  rect: imgRect,
                                  child: RawImage(image: img, fit: BoxFit.fill),
                                ),
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _CropOverlayPainter(
                                      imgRect: imgRect,
                                      crop: _crop,
                                      showHandles: _editMode,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CropOverlayPainter extends CustomPainter {
  _CropOverlayPainter({
    required this.imgRect,
    required this.crop,
    this.showHandles = true,
  });

  final Rect imgRect;
  final Rect crop;
  final bool showHandles;

  @override
  void paint(Canvas canvas, Size size) {
    final cropRect = Rect.fromLTRB(
      imgRect.left + crop.left * imgRect.width,
      imgRect.top + crop.top * imgRect.height,
      imgRect.left + crop.right * imgRect.width,
      imgRect.top + crop.bottom * imgRect.height,
    );

    final overlayPath = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRect(cropRect),
    );
    canvas.drawPath(
      overlayPath,
      Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.65),
    );

    canvas.drawRect(
      cropRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (int i = 1; i <= 2; i++) {
      final x = cropRect.left + cropRect.width * i / 3;
      canvas.drawLine(Offset(x, cropRect.top), Offset(x, cropRect.bottom), gridPaint);
      final y = cropRect.top + cropRect.height * i / 3;
      canvas.drawLine(Offset(cropRect.left, y), Offset(cropRect.right, y), gridPaint);
    }

    if (showHandles) {
      final fillPaint = Paint()..color = Colors.white;
      final borderPaint = Paint()
        ..color = const Color(0xFF0284C7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      for (final corner in [
        cropRect.topLeft,
        cropRect.topRight,
        cropRect.bottomLeft,
        cropRect.bottomRight,
      ]) {
        canvas.drawCircle(corner, 10, fillPaint);
        canvas.drawCircle(corner, 10, borderPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CropOverlayPainter oldDelegate) =>
      oldDelegate.imgRect != imgRect ||
      oldDelegate.crop != crop ||
      oldDelegate.showHandles != showHandles;
}
