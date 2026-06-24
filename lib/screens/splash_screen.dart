import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import '../main_shell.dart';
import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late AnimationController _floatCtrl;
  late AnimationController _rippleCtrl;
  late AnimationController _contentCtrl;
  late AnimationController _dotsCtrl;
  late AnimationController _handWaveCtrl;

  late Animation<double> _pulse;
  late Animation<double> _float;
  late Animation<double> _ripple1;
  late Animation<double> _ripple2;
  late Animation<double> _ripple3;
  late Animation<double> _contentFade;
  late Animation<Offset> _contentSlide;
  late Animation<double> _taglineFade;
  late Animation<Offset> _taglineSlide;
  late Animation<double> _handScale;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);

    _pulse = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _floatCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3000))
      ..repeat(reverse: true);

    _float = Tween<double>(begin: 0, end: -10).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut),
    );

    _rippleCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3000))
      ..repeat();

    _ripple1 = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _rippleCtrl, curve: const Interval(0.0, 0.8)),
    );
    _ripple2 = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _rippleCtrl, curve: const Interval(0.25, 1.0)),
    );
    _ripple3 = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _rippleCtrl, curve: const Interval(0.5, 1.0)),
    );

    _contentCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _contentFade = Tween<double>(begin: 0, end: 1).animate(_contentCtrl);
    _contentSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(_contentCtrl);

    _dotsCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _taglineFade = Tween<double>(begin: 0, end: 1).animate(_dotsCtrl);
    _taglineSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(_dotsCtrl);

    // Hand wave animation
    _handWaveCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _handScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _handWaveCtrl, curve: Curves.elasticOut),
    );

    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _contentCtrl.forward();
    });

    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _handWaveCtrl.forward();
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _dotsCtrl.forward();
    });

    // 5 seconds splash
    Timer(const Duration(milliseconds: 5000), () async {
      if (mounted) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await AuthService.instance.syncCurrentUserProfile();
        }
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
                user == null ? const LoginScreen() : const MainShell(),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _floatCtrl.dispose();
    _rippleCtrl.dispose();
    _contentCtrl.dispose();
    _dotsCtrl.dispose();
    _handWaveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0A1F8F),
              Color(0xFF1A3CFF),
              Color(0xFF2D5BFF),
              Color(0xFF4F8DFF),
            ],
            stops: [0.0, 0.4, 0.7, 1.0],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            _buildStarParticles(size),
            _buildRipples(size),
            _buildDecorativeCircles(size),
            _buildMainContent(),
            _buildBottomLabel(),
          ],
        ),
      ),
    );
  }

  Widget _buildStarParticles(Size size) {
    final positions = [
      [0.15, 0.18],
      [0.82, 0.25],
      [0.10, 0.65],
      [0.88, 0.60],
      [0.30, 0.80],
      [0.70, 0.15],
      [0.50, 0.88],
      [0.22, 0.40],
    ];

    return AnimatedBuilder(
      animation: _dotsCtrl,
      builder: (_, __) => Stack(
        children: positions.asMap().entries.map((e) {
          final delay = e.key * 0.12;
          final opacity = ((_dotsCtrl.value - delay).clamp(0.0, 1.0)) * 0.5;
          final safeOpacity = (opacity *
                  (0.4 +
                      0.6 *
                          sin(DateTime.now().millisecondsSinceEpoch / 800.0 +
                              e.key)))
              .clamp(0.0, 1.0);

          return Positioned(
            left: e.value[0] * size.width,
            top: e.value[1] * size.height,
            child: Opacity(
              opacity: safeOpacity,
              child: Container(
                width: e.key % 3 == 0 ? 5 : 3,
                height: e.key % 3 == 0 ? 5 : 3,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildRipples(Size size) {
    final center = Offset(size.width / 2, size.height * 0.38);
    return AnimatedBuilder(
      animation: _rippleCtrl,
      builder: (_, __) => CustomPaint(
        size: size,
        painter: _RipplePainter(
          center: center,
          ripple1: _ripple1.value,
          ripple2: _ripple2.value,
          ripple3: _ripple3.value,
          maxRadius: size.width * 0.65,
        ),
      ),
    );
  }

  Widget _buildDecorativeCircles(Size size) {
    return Stack(
      children: [
        Positioned(
          top: -60,
          right: -60,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.04),
            ),
          ),
        ),
        Positioned(
          bottom: -80,
          left: -50,
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.04),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMainContent() {
    return FadeTransition(
      opacity: _contentFade,
      child: SlideTransition(
        position: _contentSlide,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated hand icon exactly like login screen
            AnimatedBuilder(
              animation:
                  Listenable.merge([_handWaveCtrl, _floatCtrl, _pulseCtrl]),
              builder: (_, __) {
                return Transform.translate(
                  offset: Offset(0, _float.value),
                  child: Transform.scale(
                    scale: _handScale.value * _pulse.value,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2D5BFF),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          '🤟',
                          style: TextStyle(fontSize: 62),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),
            const Text(
              'SignBridge',
              style: TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'SIGN LANGUAGE DETECTOR',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 3.5,
              ),
            ),
            const SizedBox(height: 32),
            // Tagline with fade in
            FadeTransition(
              opacity: _taglineFade,
              child: SlideTransition(
                position: _taglineSlide,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'Bridging silence with intelligence',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomLabel() {
    return Positioned(
      bottom: 40,
      child: FadeTransition(
        opacity: _taglineFade,
        child: Text(
          'POWERED BY AI',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  final Offset center;
  final double ripple1, ripple2, ripple3, maxRadius;

  _RipplePainter({
    required this.center,
    required this.ripple1,
    required this.ripple2,
    required this.ripple3,
    required this.maxRadius,
  });

  void _draw(Canvas canvas, double progress) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: (1 - progress) * 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, maxRadius * progress, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _draw(canvas, ripple1);
    _draw(canvas, ripple2);
    _draw(canvas, ripple3);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
