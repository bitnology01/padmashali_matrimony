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

class _DrawStroke {
  _DrawStroke({
    required this.points,
    required this.color,
    required this.widthRatio,
    required this.isEraser,
  });

  final List<Offset> points;
  final Color color;
  final double widthRatio;
  final bool isEraser;
}

class _ImageCropScreenState extends State<_ImageCropScreen> {
  ui.Image? _image;
  ui.Image? _croppedImage;
  bool _cropping = false;
  bool _exporting = false;
  Rect _crop = const Rect.fromLTRB(0.05, 0.05, 0.95, 0.95);
  _DragMode _dragMode = _DragMode.none;

  // Post-crop drawing state
  bool _drawMode = false;
  bool _isEraser = false;
  Color _brushColor = Colors.white;
  double _brushSize = 12.0;
  final List<_DrawStroke> _strokes = [];
  _DrawStroke? _activeStroke;
  double _lastCanvasWidth = 1.0;

  @override
  void initState() {
    super.initState();
    ui.decodeImageFromList(widget.bytes, (img) {
      if (mounted) {
        setState(() => _image = img);
      } else {
        img.dispose();
      }
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    _croppedImage?.dispose();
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
    if (_cropping || _exporting) return;
    if (_croppedImage != null) {
      final old = _croppedImage!;
      final rotated = await _rotateUiImage90(old);
      if (mounted) {
        setState(() {
          _croppedImage = rotated;
          _strokes.clear();
          _activeStroke = null;
        });
        old.dispose();
      } else {
        rotated.dispose();
      }
      return;
    }
    if (_image != null) {
      final old = _image!;
      final rotated = await _rotateUiImage90(old);
      if (mounted) {
        setState(() {
          _image = rotated;
          _crop = const Rect.fromLTRB(0.05, 0.05, 0.95, 0.95);
        });
        old.dispose();
      } else {
        rotated.dispose();
      }
    }
  }

  Future<void> _applyCrop() async {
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
      final outW = math.max(1, srcRect.width.round());
      final outH = math.max(1, srcRect.height.round());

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

      if (mounted) {
        _croppedImage?.dispose();
        setState(() {
          _croppedImage = croppedImg;
          _strokes.clear();
          _activeStroke = null;
          _drawMode = false;
          _isEraser = false;
        });
      } else {
        croppedImg.dispose();
      }
    } finally {
      if (mounted) setState(() => _cropping = false);
    }
  }

  Future<void> _exportFinalImage() async {
    final croppedImg = _croppedImage;
    if (croppedImg == null || _exporting) return;
    setState(() => _exporting = true);

    try {
      Uint8List? outBytes;
      if (_strokes.isEmpty) {
        final byteData = await croppedImg.toByteData(format: ui.ImageByteFormat.png);
        outBytes = byteData?.buffer.asUint8List();
      } else {
        final outW = croppedImg.width;
        final outH = croppedImg.height;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        final dstRect = Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble());
        canvas.drawImage(croppedImg, Offset.zero, Paint()..filterQuality = FilterQuality.high);
        canvas.saveLayer(dstRect, Paint());
        _paintStrokes(canvas, dstRect, _strokes);
        canvas.restore();

        final picture = recorder.endRecording();
        final mergedImg = await picture.toImage(outW, outH);
        final byteData = await mergedImg.toByteData(format: ui.ImageByteFormat.png);
        outBytes = byteData?.buffer.asUint8List();
        mergedImg.dispose();
        picture.dispose();
      }

      if (outBytes == null) {
        if (mounted) Navigator.of(context).pop((bytes: widget.bytes, filename: widget.filename));
        return;
      }
      if (mounted) {
        Navigator.of(context).pop((
          bytes: outBytes,
          filename: _croppedFilename(widget.filename),
        ));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _backToCrop() {
    if (_exporting) return;
    _croppedImage?.dispose();
    setState(() {
      _croppedImage = null;
      _strokes.clear();
      _activeStroke = null;
      _drawMode = false;
      _isEraser = false;
    });
  }

  Offset _toNormalizedPoint(Offset localPos, Rect imgRect) {
    final nx = ((localPos.dx - imgRect.left) / imgRect.width).clamp(0.0, 1.0);
    final ny = ((localPos.dy - imgRect.top) / imgRect.height).clamp(0.0, 1.0);
    return Offset(nx, ny);
  }

  void _onDrawStart(DragStartDetails details, Rect imgRect) {
    if (!_drawMode || imgRect.width <= 0 || imgRect.height <= 0) return;
    _lastCanvasWidth = imgRect.width;
    final pt = _toNormalizedPoint(details.localPosition, imgRect);
    setState(() {
      _activeStroke = _DrawStroke(
        points: [pt],
        color: _brushColor,
        widthRatio: _brushSize / _lastCanvasWidth,
        isEraser: _isEraser,
      );
    });
  }

  void _onDrawUpdate(DragUpdateDetails details, Rect imgRect) {
    if (!_drawMode || _activeStroke == null || imgRect.width <= 0 || imgRect.height <= 0) {
      return;
    }
    final pt = _toNormalizedPoint(details.localPosition, imgRect);
    setState(() {
      _activeStroke!.points.add(pt);
    });
  }

  void _onDrawEnd() {
    if (_activeStroke == null) return;
    setState(() {
      _strokes.add(_activeStroke!);
      _activeStroke = null;
    });
  }

  Widget _buildDrawingToolbar() {
    return Container(
      color: const Color(0xFF1A1A1A),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // White color button
            _ColorToolButton(
              color: Colors.white,
              label: 'White',
              selected: !_isEraser && _brushColor == Colors.white,
              onTap: () => setState(() {
                _isEraser = false;
                _brushColor = Colors.white;
              }),
            ),
            const SizedBox(width: 10),
            // Black color button
            _ColorToolButton(
              color: Colors.black,
              label: 'Black',
              selected: !_isEraser && _brushColor == Colors.black,
              onTap: () => setState(() {
                _isEraser = false;
                _brushColor = Colors.black;
              }),
            ),
            const SizedBox(width: 16),
            Container(width: 1, height: 28, color: Colors.white24),
            const SizedBox(width: 12),
            // Brush size decrease
            IconButton(
              tooltip: 'Decrease brush size',
              onPressed: _brushSize <= 4.0
                  ? null
                  : () => setState(() => _brushSize = (_brushSize - 4.0).clamp(4.0, 48.0)),
              icon: const Icon(Icons.remove_circle_outline, color: Colors.white),
            ),
            Container(
              constraints: const BoxConstraints(minWidth: 36),
              alignment: Alignment.center,
              child: Text(
                '${_brushSize.round()}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
            // Brush size increase
            IconButton(
              tooltip: 'Increase brush size',
              onPressed: _brushSize >= 48.0
                  ? null
                  : () => setState(() => _brushSize = (_brushSize + 4.0).clamp(4.0, 48.0)),
              icon: const Icon(Icons.add_circle_outline, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Container(width: 1, height: 28, color: Colors.white24),
            const SizedBox(width: 12),
            // Eraser button
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _isEraser = true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _isEraser ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isEraser ? Colors.white : Colors.white38,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cleaning_services_outlined,
                      size: 18,
                      color: _isEraser ? Colors.black : Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Eraser',
                      style: TextStyle(
                        color: _isEraser ? Colors.black : Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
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
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
    final croppedImg = _croppedImage;
    final isPostCrop = croppedImg != null;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: isPostCrop
            ? IconButton(
                tooltip: 'Back to Crop',
                onPressed: _exporting ? null : _backToCrop,
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: Text(isPostCrop && _drawMode ? 'Draw on Image' : widget.title),
        actions: isPostCrop
            ? [
                IconButton(
                  tooltip: 'Rotate 90°',
                  onPressed: _exporting ? null : _rotateCurrentImage,
                  icon: const Icon(Icons.rotate_right, color: Colors.white),
                ),
                if (_strokes.isNotEmpty)
                  IconButton(
                    tooltip: 'Undo',
                    onPressed: _exporting
                        ? null
                        : () => setState(() {
                              _strokes.removeLast();
                            }),
                    icon: const Icon(Icons.undo, color: Colors.white),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    tooltip: _drawMode ? 'Hide Brush Tools' : 'Brush / Draw',
                    onPressed: _exporting
                        ? null
                        : () => setState(() => _drawMode = !_drawMode),
                    style: _drawMode
                        ? IconButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                          )
                        : null,
                    icon: const Icon(Icons.brush),
                  ),
                ),
              ]
            : [
                IconButton(
                  tooltip: 'Rotate 90°',
                  onPressed: img == null || _cropping ? null : _rotateCurrentImage,
                  icon: const Icon(Icons.rotate_right, color: Colors.white),
                ),
                TextButton(
                  onPressed: img == null || _cropping
                      ? null
                      : () => setState(() {
                            _crop = const Rect.fromLTRB(0.0, 0.0, 1.0, 1.0);
                          }),
                  child: const Text('Full', style: TextStyle(color: Colors.white70)),
                ),
                TextButton(
                  onPressed: _cropping
                      ? null
                      : () => Navigator.of(context).pop((
                            bytes: widget.bytes,
                            filename: widget.filename,
                          )),
                  child: const Text('Use Original', style: TextStyle(color: Colors.white)),
                ),
              ],
      ),
      body: img == null
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : isPostCrop
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final imgRect = _fittedImageRect(constraints.biggest, croppedImg);
                      final allStrokes = <_DrawStroke>[
                        ..._strokes,
                        if (_activeStroke != null) _activeStroke!,
                      ];
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: _drawMode ? (d) => _onDrawStart(d, imgRect) : null,
                        onPanUpdate: _drawMode ? (d) => _onDrawUpdate(d, imgRect) : null,
                        onPanEnd: _drawMode ? (_) => _onDrawEnd() : null,
                        child: Stack(
                          children: [
                            Positioned.fromRect(
                              rect: imgRect,
                              child: RawImage(image: croppedImg, fit: BoxFit.fill),
                            ),
                            Positioned.fromRect(
                              rect: imgRect,
                              child: ClipRect(
                                child: CustomPaint(
                                  painter: _DrawingOverlayPainter(
                                    strokes: allStrokes,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final imgRect = _fittedImageRect(constraints.biggest, img);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (d) => _onPanStart(d, imgRect),
                        onPanUpdate: (d) => _onPanUpdate(d, imgRect),
                        onPanEnd: (_) => _dragMode = _DragMode.none,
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
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isPostCrop && _drawMode) _buildDrawingToolbar(),
            Container(
              color: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                      ),
                      onPressed: (_cropping || _exporting)
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: isPostCrop
                        ? FilledButton.icon(
                            onPressed: _exporting ? null : _exportFinalImage,
                            icon: _exporting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.check),
                            label: Text(_exporting ? 'Saving...' : 'Done & Upload'),
                          )
                        : FilledButton.icon(
                            onPressed: img == null || _cropping ? null : _applyCrop,
                            icon: _cropping
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.crop),
                            label: Text(_cropping ? 'Cropping...' : 'Crop & Use'),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _paintStrokes(Canvas canvas, Rect targetRect, List<_DrawStroke> strokes) {
  for (final stroke in strokes) {
    if (stroke.points.isEmpty) continue;
    final strokeW = (stroke.widthRatio * targetRect.width).clamp(1.0, 200.0);
    final paint = Paint()
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (stroke.isEraser) {
      paint.blendMode = BlendMode.clear;
    } else {
      paint.color = stroke.color;
    }

    if (stroke.points.length == 1) {
      final p = Offset(
        targetRect.left + stroke.points[0].dx * targetRect.width,
        targetRect.top + stroke.points[0].dy * targetRect.height,
      );
      canvas.drawCircle(p, strokeW / 2, paint..style = PaintingStyle.fill);
    } else {
      final path = Path();
      final first = stroke.points.first;
      path.moveTo(
        targetRect.left + first.dx * targetRect.width,
        targetRect.top + first.dy * targetRect.height,
      );
      for (int i = 1; i < stroke.points.length; i++) {
        final pt = stroke.points[i];
        path.lineTo(
          targetRect.left + pt.dx * targetRect.width,
          targetRect.top + pt.dy * targetRect.height,
        );
      }
      canvas.drawPath(path, paint);
    }
  }
}

class _DrawingOverlayPainter extends CustomPainter {
  _DrawingOverlayPainter({required this.strokes});

  final List<_DrawStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    if (strokes.isEmpty) return;
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());
    _paintStrokes(canvas, rect, strokes);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DrawingOverlayPainter oldDelegate) => true;
}

class _ColorToolButton extends StatelessWidget {
  const _ColorToolButton({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? Colors.amber : Colors.white38,
              width: selected ? 2.5 : 1.2,
            ),
          ),
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white54, width: 1),
            ),
          ),
        ),
      ),
    );
  }
}

class _CropOverlayPainter extends CustomPainter {
  _CropOverlayPainter({required this.imgRect, required this.crop});

  final Rect imgRect;
  final Rect crop;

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
      Paint()..color = Colors.black.withValues(alpha: 0.58),
    );

    canvas.drawRect(
      cropRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..strokeWidth = 1;
    for (int i = 1; i <= 2; i++) {
      final x = cropRect.left + cropRect.width * i / 3;
      canvas.drawLine(Offset(x, cropRect.top), Offset(x, cropRect.bottom), gridPaint);
      final y = cropRect.top + cropRect.height * i / 3;
      canvas.drawLine(Offset(cropRect.left, y), Offset(cropRect.right, y), gridPaint);
    }

    final handlePaint = Paint()..color = Colors.white;
    for (final corner in [
      cropRect.topLeft,
      cropRect.topRight,
      cropRect.bottomLeft,
      cropRect.bottomRight,
    ]) {
      canvas.drawCircle(corner, 7, handlePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CropOverlayPainter oldDelegate) =>
      oldDelegate.imgRect != imgRect || oldDelegate.crop != crop;
}
