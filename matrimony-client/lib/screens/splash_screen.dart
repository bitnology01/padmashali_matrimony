import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../services/api_client.dart';
import '../services/client_store.dart';
import 'consent_screen.dart';
import 'login_screen.dart';
import 'main_shell_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _brandFade;
  late final Animation<Offset> _brandSlide;
  late final Future<UserRole?> _sessionCheck;

  static const List<_HeartSpec> _hearts = [
    _HeartSpec(leftFactor: 0.12, topFactor: 0.14, size: 11, phase: 0.0),
    _HeartSpec(leftFactor: 0.82, topFactor: 0.12, size: 10, phase: 1.1),
    _HeartSpec(leftFactor: 0.28, topFactor: 0.22, size: 12, phase: 2.3),
    _HeartSpec(leftFactor: 0.68, topFactor: 0.24, size: 10, phase: 0.7),
    _HeartSpec(leftFactor: 0.10, topFactor: 0.42, size: 12, phase: 3.1),
    _HeartSpec(leftFactor: 0.88, topFactor: 0.38, size: 11, phase: 1.9),
    _HeartSpec(leftFactor: 0.18, topFactor: 0.62, size: 10, phase: 4.2),
    _HeartSpec(leftFactor: 0.84, topFactor: 0.58, size: 12, phase: 2.8),
    _HeartSpec(leftFactor: 0.34, topFactor: 0.74, size: 11, phase: 5.0),
    _HeartSpec(leftFactor: 0.72, topFactor: 0.72, size: 10, phase: 3.6),
    _HeartSpec(leftFactor: 0.14, topFactor: 0.86, size: 11, phase: 1.4),
    _HeartSpec(leftFactor: 0.86, topFactor: 0.84, size: 12, phase: 4.6),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    final brandCurve = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.75, curve: Curves.easeOutCubic),
    );
    _brandFade = Tween<double>(begin: 0, end: 1).animate(brandCurve);
    _brandSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(brandCurve);

    _sessionCheck = ClientApiClient.instance
        .tryRefreshSession()
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => ClientApiClient.instance.savedRole,
        );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _navigateNext();
      }
    });

    _controller.forward();
  }

  Future<void> _navigateNext() async {
    final role = await _sessionCheck;
    if (!mounted) return;
    if (role != null) {
      if (ClientApiClient.instance.requiresConsent) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => ConsentScreen(role: role),
          ),
        );
      } else {
        ClientStore.instance.loadAll(role);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => MainShellScreen(role: role),
          ),
        );
      }
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.1),
            radius: 1.05,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF0F9FF),
              Color(0xFFE0F2FE),
              Color(0xFFBAE6FD),
            ],
            stops: [0.0, 0.45, 0.8, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Ambient blinking pink hearts
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Stack(
                  children: _hearts.map((heart) {
                    final wave = (math.sin(
                              _controller.value * math.pi * 4 + heart.phase,
                            ) +
                            1) /
                        2;
                    final opacity = 0.05 + wave * 0.14;
                    return Positioned(
                      left: size.width * heart.leftFactor,
                      top: size.height * heart.topFactor,
                      child: Icon(
                        Icons.favorite_rounded,
                        size: heart.size,
                        color: const Color(0xFFEC4899).withValues(alpha: opacity),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            // Center 3D Ring + Rotating 3D Diamond
            Center(
              child: Transform.translate(
                offset: const Offset(0, -36),
                child: SizedBox(
                  width: 170,
                  height: 198,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      // Upright 3D metallic ring band
                      Positioned(
                        top: 34,
                        child: CustomPaint(
                          size: const Size(152, 152),
                          painter: _RingPainter(),
                        ),
                      ),
                      // Rotating 40x40 3D faceted sky-blue diamond mounted on top prong collar
                      Positioned(
                        top: 10,
                        child: AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            return CustomPaint(
                              size: const Size(40, 40),
                              painter: _Diamond3DPainter(
                                rotationY: _controller.value * 2 * math.pi,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom animated branding
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 32, left: 24, right: 24),
                  child: FadeTransition(
                    opacity: _brandFade,
                    child: SlideTransition(
                      position: _brandSlide,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Padmashali Matrimony',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Made with',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF475569),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Image(
                            image: ExactAssetImage(
                              'assets/images/bitnology_logo.png',
                            ),
                            height: 36,
                            fit: BoxFit.contain,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeartSpec {
  const _HeartSpec({
    required this.leftFactor,
    required this.topFactor,
    required this.size,
    required this.phase,
  });

  final double leftFactor;
  final double topFactor;
  final double size;
  final double phase;
}

class _RingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    const outerRadius = 60.0;
    const strokeWidth = 14.0;
    final rect = Rect.fromCircle(center: center, radius: outerRadius);

    // 1. Soft sky-blue drop shadow beneath the ring
    final shadowPaint = Paint()
      ..color = const Color(0xFF38BDF8).withValues(alpha: 0.30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(center.translate(0, 8), outerRadius, shadowPaint);

    // 2. Inner thickness/depth ring (subtle 3D bevel)
    final depthPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 3
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFBAE6FD),
          Color(0xFF64748B),
          Color(0xFF94A3B8),
        ],
      ).createShader(rect);
    canvas.drawCircle(center.translate(0, 2.5), outerRadius, depthPaint);

    // 3. Platinum / sky-blue SweepGradient metallic face
    final bandPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = const SweepGradient(
        colors: [
          Color(0xFFE0F2FE),
          Color(0xFFF8FAFC),
          Color(0xFF93C5FD),
          Color(0xFFE2E8F0),
          Color(0xFF7DD3FC),
          Color(0xFFFFFFFF),
          Color(0xFFE0F2FE),
        ],
        stops: [0.0, 0.18, 0.36, 0.55, 0.74, 0.90, 1.0],
      ).createShader(rect);
    canvas.drawCircle(center, outerRadius, bandPaint);

    // 4. Crisp white top rim highlight
    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius + strokeWidth * 0.32),
      -math.pi * 0.82,
      math.pi * 0.64,
      false,
      highlightPaint,
    );

    // 5. Small 3D prong collar at the top of the ring
    final collarCenter = Offset(center.dx, center.dy - outerRadius - 3);
    final collarRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: collarCenter, width: 22, height: 11),
      const Radius.circular(4),
    );
    final collarPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFF7DD3FC),
          Color(0xFFFFFFFF),
          Color(0xFF94A3B8),
        ],
      ).createShader(collarRect.outerRect);
    canvas.drawRRect(collarRect, collarPaint);

    // Left & right prong tips hugging the diamond pavilion
    final prongPaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(collarCenter.dx - 8, collarCenter.dy - 3),
      Offset(collarCenter.dx - 13, collarCenter.dy - 14),
      prongPaint,
    );
    canvas.drawLine(
      Offset(collarCenter.dx + 8, collarCenter.dy - 3),
      Offset(collarCenter.dx + 13, collarCenter.dy - 14),
      prongPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Vec3 {
  const _Vec3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _Vec3 rotateY(double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return _Vec3(x * c + z * s, y, -x * s + z * c);
  }

  _Vec3 rotateX(double angle) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    return _Vec3(x, y * c - z * s, y * s + z * c);
  }

  _Vec3 operator -(_Vec3 other) =>
      _Vec3(x - other.x, y - other.y, z - other.z);

  _Vec3 cross(_Vec3 other) => _Vec3(
        y * other.z - z * other.y,
        z * other.x - x * other.z,
        x * other.y - y * other.x,
      );

  double dot(_Vec3 other) => x * other.x + y * other.y + z * other.z;

  _Vec3 normalized() {
    final len = math.sqrt(x * x + y * y + z * z);
    if (len == 0) return const _Vec3(0, 0, 1);
    return _Vec3(x / len, y / len, z / len);
  }
}

class _Diamond3DPainter extends CustomPainter {
  _Diamond3DPainter({required this.rotationY});

  final double rotationY;

  static const int _sides = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 1;
    final scale = size.width * 0.44;
    const tiltX = 0.28;

    // Build 8-sided brilliant diamond vertices
    final table = <_Vec3>[];
    final girdle = <_Vec3>[];
    for (var i = 0; i < _sides; i++) {
      final a = (i / _sides) * 2 * math.pi;
      table.add(
        _Vec3(0.52 * math.cos(a), -0.46, 0.52 * math.sin(a))
            .rotateY(rotationY)
            .rotateX(tiltX),
      );
      girdle.add(
        _Vec3(0.95 * math.cos(a), -0.10, 0.95 * math.sin(a))
            .rotateY(rotationY)
            .rotateX(tiltX),
      );
    }
    final culet = const _Vec3(0, 0.92, 0).rotateY(rotationY).rotateX(tiltX);

    final faces = <({List<_Vec3> verts, double avgZ, Color color})>[];
    final lightDir = const _Vec3(-0.45, -0.75, 0.55).normalized();

    Color shadeFacet(List<_Vec3> verts, double baseHighlight) {
      final v1 = verts[1] - verts[0];
      final v2 = verts[2] - verts[0];
      final normal = v1.cross(v2).normalized();
      final intensity = (normal.dot(lightDir) * 0.5 + 0.5).clamp(0.0, 1.0);
      final t = (intensity * 0.78 + baseHighlight * 0.22).clamp(0.0, 1.0);
      return Color.lerp(
        const Color(0xFF0369A1),
        const Color(0xFFE0F2FE),
        t,
      )!;
    }

    // Top 8-sided table
    final tableZ =
        table.fold<double>(0, (sum, v) => sum + v.z) / table.length;
    faces.add((
      verts: table,
      avgZ: tableZ,
      color: const Color(0xFFE0F2FE),
    ));

    // Crown facets (8 quads between table and girdle)
    for (var i = 0; i < _sides; i++) {
      final next = (i + 1) % _sides;
      final quad = [table[i], table[next], girdle[next], girdle[i]];
      final avgZ = quad.fold<double>(0, (s, v) => s + v.z) / 4;
      faces.add((
        verts: quad,
        avgZ: avgZ,
        color: shadeFacet(quad, 0.55),
      ));
    }

    // Pavilion facets (8 triangles from girdle to culet)
    for (var i = 0; i < _sides; i++) {
      final next = (i + 1) % _sides;
      final tri = [girdle[i], girdle[next], culet];
      final avgZ = tri.fold<double>(0, (s, v) => s + v.z) / 3;
      faces.add((
        verts: tri,
        avgZ: avgZ,
        color: shadeFacet(tri, 0.20),
      ));
    }

    // Painter's algorithm: draw furthest faces first
    faces.sort((a, b) => a.avgZ.compareTo(b.avgZ));

    Offset project(_Vec3 v) {
      final perspective = 3.2 / (3.2 - v.z * 0.45);
      return Offset(
        cx + v.x * scale * perspective,
        cy + v.y * scale * perspective,
      );
    }

    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = Colors.white.withValues(alpha: 0.65);

    for (final face in faces) {
      final path = Path();
      final first = project(face.verts.first);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < face.verts.length; i++) {
        final pt = project(face.verts[i]);
        path.lineTo(pt.dx, pt.dy);
      }
      path.close();

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = face.color,
      );
      canvas.drawPath(path, edgePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Diamond3DPainter oldDelegate) =>
      oldDelegate.rotationY != rotationY;
}
