import 'dart:math';
import 'package:flutter/material.dart';
import '../models/cultivation.dart';
import '../models/cultivation_system.dart';

class LightningBolt {
  final double startX;
  final double delay; // 0-1
  final int seed;

  const LightningBolt({
    required this.startX,
    required this.delay,
    required this.seed,
  });
}

class BreakthroughScreen extends StatefulWidget {
  final int oldRealmIndex;
  final RealmInfo newInfo;
  final int totalSpiritEnergy;

  const BreakthroughScreen({
    super.key,
    required this.oldRealmIndex,
    required this.newInfo,
    required this.totalSpiritEnergy,
  });

  @override
  State<BreakthroughScreen> createState() => _BreakthroughScreenState();
}

class _BreakthroughScreenState extends State<BreakthroughScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late Animation<double> _darkenAnim;
  late Animation<double> _shakeAnim;
  late Animation<double> _revealAnim;
  late Animation<double> _glowAnim;

  final List<LightningBolt> _bolts = [];
  double _shakeOffsetX = 0;
  double _shakeOffsetY = 0;

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      duration: const Duration(milliseconds: 5500),
      vsync: this,
    );

    // Phase 1: Darken (0-0.15)
    _darkenAnim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _mainController,
          curve: const Interval(0.0, 0.15, curve: Curves.easeIn)),
    );

    // Phase 4: Shake (0.55-0.8)
    _shakeAnim = CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.55, 0.82, curve: Curves.easeInOut));

    // Phase 5: Reveal (0.78-1.0)
    _revealAnim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _mainController,
          curve: const Interval(0.78, 0.95, curve: Curves.easeOutBack)),
    );

    // Glow pulsing after reveal (0.85-1.0, loop in listener)
    _glowAnim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _mainController,
          curve: const Interval(0.85, 1.0, curve: Curves.easeInOut)),
    );

    // Generate lightning bolts
    final random = Random(DateTime.now().millisecondsSinceEpoch);
    for (int i = 0; i < 14; i++) {
      _bolts.add(LightningBolt(
        startX: 0.15 + random.nextDouble() * 0.7,
        delay: 0.18 + random.nextDouble() * 0.55,
        seed: random.nextInt(99999),
      ));
    }

    _mainController.addListener(() {
      _updateShake();
    });

    _mainController.forward();

    _mainController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        Future.delayed(const Duration(milliseconds: 1000), () {
          if (mounted) Navigator.of(context).pop();
        });
      }
    });
  }

  void _updateShake() {
    final shakeVal = _shakeAnim.value;
    if (shakeVal > 0) {
      final random = Random(42);
      final intensity = shakeVal * 20;
      setState(() {
        _shakeOffsetX = (random.nextDouble() - 0.5) * intensity;
        _shakeOffsetY = (random.nextDouble() - 0.5) * intensity;
      });
    }
  }

  @override
  void dispose() {
    _mainController.dispose();
    super.dispose();
  }

  Color get _realmColor => Color(realmColor(widget.newInfo.realmIndex));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _mainController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(_shakeOffsetX, _shakeOffsetY),
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color.lerp(const Color(0xFF1A0A2E), Colors.black,
                        _darkenAnim.value)!,
                    Color.lerp(const Color(0xFF0D0D0D), Colors.black,
                        _darkenAnim.value)!,
                  ],
                ),
              ),
              child: Stack(
                children: [
                  // Lightning bolts
                  ..._bolts.map((bolt) => _buildLightning(bolt)),

                  // Flash overlay
                  if (_mainController.value > 0.55 && _mainController.value < 0.8)
                    Positioned.fill(
                      child: _buildFlashOverlay(),
                    ),

                  // Energy particles during shake phase
                  if (_mainController.value > 0.55 && _mainController.value < 0.85)
                    ..._buildParticles(),

                  // Storm clouds
                  ..._buildClouds(),

                  // Center: breakthrough text
                  Center(
                    child: _buildBreakthroughText(),
                  ),

                  // Tribulation countdown
                  if (_mainController.value < 0.78)
                    Positioned(
                      top: 100,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Opacity(
                          opacity: 1 - _mainController.value,
                          child: Column(
                            children: [
                              Text(
                                _getTribulationName(),
                                style: TextStyle(
                                  color: Colors.red.withValues(alpha: 0.8),
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '渡劫中...',
                                style: TextStyle(
                                  color: Colors.red.withValues(alpha: 0.5),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _getTribulationName() {
    return switch (widget.newInfo.realmIndex) {
      1 => '一九天劫',
      2 => '三九天劫',
      3 => '六九天劫',
      4 => '九九天劫',
      5 => '紫霄神雷',
      6 => '混元天劫',
      7 => '寂灭天劫',
      8 => '飞升之劫',
      _ => '天劫',
    };
  }

  Widget _buildFlashOverlay() {
    final flashValue = (_mainController.value - 0.55) / 0.25;
    // Multiple flashes
    final flashIntensity =
        (sin(flashValue * 20) * 0.5 + 0.5) * (1 - flashValue) * 0.4;
    return Container(
      color: Colors.white.withValues(alpha: flashIntensity),
    );
  }

  List<Widget> _buildParticles() {
    final random = Random(123);
    final progress = (_mainController.value - 0.55) / 0.3;
    return List.generate(30, (i) {
      final x = random.nextDouble() * MediaQuery.of(context).size.width;
      final y = random.nextDouble() * MediaQuery.of(context).size.height;
      final size = 2.0 + random.nextDouble() * 4;
      final opacity = (sin(progress * 10 + i) * 0.5 + 0.5) * (1 - progress) * 0.6;

      return Positioned(
        left: x,
        top: y,
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFE0C070),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFFE0C070).withValues(alpha: 0.5),
                    blurRadius: 6),
              ],
            ),
          ),
        ),
      );
    });
  }

  List<Widget> _buildClouds() {
    final cloudPositions = [
      Offset(-80, 100),
      Offset(MediaQuery.of(context).size.width - 120, 150),
      Offset(-60, 35),
      Offset(MediaQuery.of(context).size.width - 100, 60),
    ];

    return List.generate(4, (i) {
      final baseX = cloudPositions[i].dx;
      final baseY = cloudPositions[i].dy;
      final moveIn = _darkenAnim.value;
      final targetX = i.isEven ? baseX + 100 : baseX - 100;
      final currentX = baseX + (targetX - baseX) * moveIn;

      return Positioned(
        left: currentX,
        top: baseY,
        child: Opacity(
          opacity: (0.3 + _darkenAnim.value * 0.5).clamp(0.0, 1.0),
          child: CustomPaint(
            size: const Size(200, 120),
            painter: _CloudPainter(seed: i * 7),
          ),
        ),
      );
    });
  }

  Widget _buildLightning(LightningBolt bolt) {
    final animValue = _mainController.value;
    if (animValue < bolt.delay) return const SizedBox.shrink();

    final boltProgress = ((animValue - bolt.delay) / 0.08).clamp(0.0, 1.0);
    if (boltProgress >= 1.0) return const SizedBox.shrink();

    final intensity = boltProgress < 0.1
        ? boltProgress / 0.1
        : boltProgress > 0.8
            ? (1.0 - boltProgress) / 0.2
            : 1.0;

    return Positioned.fill(
      child: Opacity(
        opacity: intensity,
        child: CustomPaint(
          size: MediaQuery.of(context).size,
          painter: _LightningPainter(
            startX: bolt.startX,
            seed: bolt.seed,
            intensity: intensity,
          ),
        ),
      ),
    );
  }

  Widget _buildBreakthroughText() {
    final scale = _revealAnim.value;
    final opacity = (_revealAnim.value * 3).clamp(0.0, 1.0);

    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: 0.5 + scale * 0.5,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Glow behind the text
            IgnorePointer(
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _realmColor.withValues(alpha: _glowAnim.value * 0.6),
                      blurRadius: 60,
                      spreadRadius: 20,
                    ),
                  ],
                ),
              ),
            ),
            // Text content
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '突破成功',
                  style: TextStyle(
                    color: const Color(0xFFFFD700),
                    fontSize: 18,
                    letterSpacing: 6,
                    shadows: [
                      Shadow(
                        color: const Color(0xFFFFD700).withValues(alpha: 0.8),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.newInfo.realmName,
                  style: TextStyle(
                    color: _realmColor,
                    fontSize: 42,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8,
                    shadows: [
                      Shadow(
                        color: _realmColor.withValues(alpha: 0.8),
                        blurRadius: 30,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: _realmColor.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    widget.newInfo.displayName,
                    style: TextStyle(
                      color: _realmColor.withValues(alpha: 0.8),
                      fontSize: 16,
                      letterSpacing: 3,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// --- Painters ---

class _CloudPainter extends CustomPainter {
  final int seed;

  _CloudPainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    final random = Random(seed);
    for (int i = 0; i < 5; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * 0.6;
      final r = 30 + random.nextDouble() * 50;
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LightningPainter extends CustomPainter {
  final double startX;
  final int seed;
  final double intensity;

  _LightningPainter({
    required this.startX,
    required this.seed,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final path = Path();
    double x = startX * size.width;

    path.moveTo(x, 0);

    for (double y = 0; y < size.height * 0.7; y += 15 + random.nextDouble() * 35) {
      x += (random.nextDouble() - 0.5) * 80;
      x = x.clamp(20.0, size.width - 20);
      path.lineTo(x, y);

      // Branch sometimes
      if (random.nextDouble() < 0.3) {
        final branchPath = Path();
        final branchX = x;
        final branchY = y;
        branchPath.moveTo(branchX, branchY);
        final branchEndX = branchX + (random.nextDouble() - 0.5) * 60;
        final branchLength = 20 + random.nextDouble() * 40;
        branchPath.lineTo(branchEndX, branchY + branchLength);

        final branchPaint = Paint()
          ..color = const Color(0xFFE8D5F5).withValues(alpha: intensity * 0.5)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke;
        canvas.drawPath(branchPath, branchPaint);
      }
    }

    // Main bolt
    final boltPaint = Paint()
      ..color = Colors.white.withValues(alpha: intensity)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    canvas.drawPath(path, boltPaint);

    // Glow
    final glowPaint = Paint()
      ..color = const Color(0xFFB39DDB).withValues(alpha: intensity * 0.4)
      ..strokeWidth = 14.0
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);

    canvas.drawPath(path, glowPaint);

    // Inner white core
    final corePaint = Paint()
      ..color = Colors.white.withValues(alpha: intensity)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, corePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
