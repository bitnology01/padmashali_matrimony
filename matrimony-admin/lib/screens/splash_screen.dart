import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../services/api_client.dart';
import '../services/app_language.dart';
import '../theme/app_theme.dart';
import 'admin_shell.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Future<bool> _sessionCheckFuture;

  @override
  void initState() {
    super.initState();
    _sessionCheckFuture = ApiClient.instance
        .tryRefreshSession()
        .timeout(
          const Duration(seconds: 15),
          onTimeout: () => ApiClient.instance.hasSession,
        );
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.75, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.75, curve: Curves.easeOutCubic),
      ),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goToLogin();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _goToLogin() async {
    if (!mounted) return;
    final hasSession = await _sessionCheckFuture;
    if (!mounted) return;
    if (hasSession) {
      DemoStore.instance.loadAllFromBackend();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AdminShell()),
      );
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.1),
            radius: 1.05,
            stops: [0.0, 0.45, 0.8, 1.0],
            colors: [
              Colors.white,
              Color(0xFFF0F9FF),
              Color(0xFFE0F2FE),
              Color(0xFFBAE6FD),
            ],
          ),
        ),
        child: Stack(
          children: [
          // Very tiny faded blinking hearts across the white background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return _BlinkingTinyHearts(progress: _controller.value);
              },
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SizedBox(
                      width: 190,
                      height: 200,
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          final angle = _controller.value * 2 * math.pi;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              // Stationary 3D metallic ring + V-prong setting
                              CustomPaint(
                                size: const Size(170, 180),
                                painter: _RingBandPainter(),
                              ),
                              // Instant 60fps 3D faceted blue diamond between the V-prongs
                              Positioned(
                                top: 6,
                                child: CustomPaint(
                                  size: const Size(42, 42),
                                  painter: _Diamond3DPainter(angle: angle),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.only(bottom: 32, left: 24, right: 24),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr('Padmashali Matrimony'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            tr('Made with'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Image.asset(
                            'assets/images/bitnology_logo.png',
                            height: 36,
                            fit: BoxFit.contain,
                          ),
                        ],
                      ),
                    ),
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

class _BlinkingTinyHearts extends StatelessWidget {
  final double progress;

  const _BlinkingTinyHearts({required this.progress});

  static const List<({double fx, double fy, double size, double phase})>
      _hearts = [
    (fx: 0.12, fy: 0.12, size: 11, phase: 0.0),
    (fx: 0.84, fy: 0.14, size: 10, phase: 1.2),
    (fx: 0.28, fy: 0.22, size: 12, phase: 2.4),
    (fx: 0.72, fy: 0.25, size: 11, phase: 0.7),
    (fx: 0.10, fy: 0.40, size: 10, phase: 3.1),
    (fx: 0.90, fy: 0.44, size: 12, phase: 1.9),
    (fx: 0.18, fy: 0.62, size: 11, phase: 2.8),
    (fx: 0.82, fy: 0.64, size: 10, phase: 0.5),
    (fx: 0.34, fy: 0.74, size: 12, phase: 1.5),
    (fx: 0.68, fy: 0.76, size: 11, phase: 3.8),
    (fx: 0.14, fy: 0.85, size: 10, phase: 2.1),
    (fx: 0.86, fy: 0.87, size: 12, phase: 0.9),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: _hearts.map((h) {
            final blink =
                0.5 + 0.5 * math.sin(progress * 4 * math.pi + h.phase);
            final opacity = 0.05 + (0.14 * blink);
            return Positioned(
              left: constraints.maxWidth * h.fx,
              top: constraints.maxHeight * h.fy,
              child: Icon(
                Icons.favorite_rounded,
                size: h.size,
                color: const Color(0xFFEC4899).withValues(alpha: opacity),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _RingBandPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 20;
    final r = size.width / 2 - 20;

    // 1. Soft sky-blue outer ambient glow
    final glowRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    canvas.drawOval(
      glowRect,
      Paint()
        ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // 2. Subtle slate-silver 3D depth rim shifted slightly down
    canvas.drawCircle(
      Offset(cx, cy + 3),
      r,
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );

    // 3. Crisp outer silver border
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..color = const Color(0xFF64748B).withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15,
    );

    // 4. Main metallic silver + sky-blue band
    final mainRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    canvas.drawOval(
      mainRect,
      Paint()
        ..shader = const SweepGradient(
          colors: [
            Colors.white,
            Color(0xFFE2E8F0),
            Color(0xFF93C5FD),
            Color(0xFFCBD5E1),
            Color(0xFF7DD3FC),
            Colors.white,
          ],
        ).createShader(mainRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13.5,
    );

    // 5. Crisp white curved specular highlight arc along the top of the band
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r - 1.5),
      -2.55,
      1.95,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.0,
    );

    // 6. V-shaped prongs extending upward from the top collar
    final topY = cy - r;
    final prongPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.2;
    canvas.drawLine(
      Offset(cx - 5, topY - 2),
      Offset(cx - 12, topY - 15),
      prongPaint,
    );
    canvas.drawLine(
      Offset(cx + 5, topY - 2),
      Offset(cx + 12, topY - 15),
      prongPaint,
    );

    // 7. Rounded metallic collar at the top of the ring
    final collarRect = Rect.fromCenter(
      center: Offset(cx, topY),
      width: 22,
      height: 11,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(collarRect, const Radius.circular(4)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF7DD3FC),
            Colors.white,
            Color(0xFFCBD5E1),
          ],
        ).createShader(collarRect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Vec3 {
  final double x;
  final double y;
  final double z;

  const _Vec3(this.x, this.y, this.z);
}

class _Diamond3DPainter extends CustomPainter {
  final double angle;

  const _Diamond3DPainter({required this.angle});

  @override
  void paint(Canvas canvas, Size size) {
    const int sides = 8;
    const double tableRadius = 0.56;
    const double girdleRadius = 0.96;
    const double topY = -0.58;
    const double girdleY = -0.14;
    const double bottomY = 0.88;
    const double tiltX = 0.0;

    final List<_Vec3> tableVerts = [];
    final List<_Vec3> girdleVerts = [];

    for (int i = 0; i < sides; i++) {
      final a = angle + (i * 2 * math.pi / sides);
      tableVerts.add(_Vec3(
        tableRadius * math.cos(a),
        topY,
        tableRadius * math.sin(a),
      ));
      girdleVerts.add(_Vec3(
        girdleRadius * math.cos(a + math.pi / sides),
        girdleY,
        girdleRadius * math.sin(a + math.pi / sides),
      ));
    }
    const apex = _Vec3(0, bottomY, 0);

    _Vec3 tilt(_Vec3 v) {
      final cosT = math.cos(tiltX);
      final sinT = math.sin(tiltX);
      return _Vec3(
        v.x,
        v.y * cosT - v.z * sinT,
        v.y * sinT + v.z * cosT,
      );
    }

    Offset project(_Vec3 v) {
      final scale = (size.width * 0.44) / (1.0 - v.z * 0.18);
      return Offset(
        size.width / 2 + v.x * scale,
        size.height / 2 + v.y * scale,
      );
    }

    final faces = <({List<_Vec3> pts, double depth, Color color})>[];

    // Light direction from top-front-left
    const lx = -0.4;
    const ly = -0.7;
    const lz = 0.6;

    Color shadeFace(List<_Vec3> pts, Color base) {
      final a = pts[0];
      final b = pts[1];
      final c = pts[2];
      final ux = b.x - a.x, uy = b.y - a.y, uz = b.z - a.z;
      final vx = c.x - a.x, vy = c.y - a.y, vz = c.z - a.z;
      var nx = uy * vz - uz * vy;
      var ny = uz * vx - ux * vz;
      var nz = ux * vy - uy * vx;
      final len = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (len > 0) {
        nx /= len;
        ny /= len;
        nz /= len;
      }
      if (nz < 0) return base;
      final dot = (nx * lx + ny * ly + nz * lz).clamp(-1.0, 1.0);
      final t = ((dot + 1.0) * 0.5).clamp(0.0, 1.0);
      return Color.lerp(const Color(0xFF0369A1), Colors.white, t * 0.88)!;
    }

    bool isFront(List<_Vec3> pts) {
      final p0 = project(pts[0]);
      final p1 = project(pts[1]);
      final p2 = project(pts[2]);
      return ((p1.dx - p0.dx) * (p2.dy - p0.dy) -
              (p1.dy - p0.dy) * (p2.dx - p0.dx)) >
          0;
    }

    // Top table polygon
    final tiltedTable = tableVerts.map(tilt).toList();
    final tiltedGirdle = girdleVerts.map(tilt).toList();
    final tiltedApex = tilt(apex);

    faces.add((
      pts: tiltedTable,
      depth: tiltedTable.fold(0.0, (s, v) => s + v.z) / sides,
      color: const Color(0xFFE0F2FE),
    ));

    // Crown facets + Pavilion facets
    for (int i = 0; i < sides; i++) {
      final next = (i + 1) % sides;
      final crown1 = [tiltedTable[i], tiltedTable[next], tiltedGirdle[i]];
      if (isFront(crown1)) {
        faces.add((
          pts: crown1,
          depth: (crown1[0].z + crown1[1].z + crown1[2].z) / 3,
          color: shadeFace(crown1, const Color(0xFF38BDF8)),
        ));
      }
      final crown2 = [
        tiltedTable[next],
        tiltedGirdle[next],
        tiltedGirdle[i],
      ];
      if (isFront(crown2)) {
        faces.add((
          pts: crown2,
          depth: (crown2[0].z + crown2[1].z + crown2[2].z) / 3,
          color: shadeFace(crown2, const Color(0xFF7DD3FC)),
        ));
      }
      final pav = [tiltedGirdle[i], tiltedGirdle[next], tiltedApex];
      if (isFront(pav)) {
        faces.add((
          pts: pav,
          depth: (pav[0].z + pav[1].z + pav[2].z) / 3,
          color: shadeFace(pav, const Color(0xFF0EA5E9)),
        ));
      }
    }

    // Painter's algorithm sort (back to front)
    faces.sort((a, b) => a.depth.compareTo(b.depth));

    // Soft glow behind diamond
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.34,
      Paint()
        ..color = const Color(0xFFBAE6FD).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    final strokePaint = Paint()
      ..color = const Color(0xFF0369A1).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (final f in faces) {
      final path = Path();
      final first = project(f.pts.first);
      path.moveTo(first.dx, first.dy);
      for (int i = 1; i < f.pts.length; i++) {
        final p = project(f.pts[i]);
        path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = f.color);
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Diamond3DPainter oldDelegate) =>
      oldDelegate.angle != angle;
}
