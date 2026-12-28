import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'data/live_sync.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'auth/auth_service.dart';
import 'controllers/app_controller.dart';
import 'firebase_options.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'services/fcm_service.dart';
import 'services/notification_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  Get.put(AppController(), permanent: true);
  FcmService.instance.onNotificationTap = NotificationRouter.open;
  await FcmService.instance.initialize();
  LiveSync.report = (m) => _messenger.currentState
      ?.showSnackBar(SnackBar(content: Text(m)));
  runApp(const PrePeerApp());
}

final _messenger = GlobalKey<ScaffoldMessengerState>();

class PrePeerApp extends StatelessWidget {
  const PrePeerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      scaffoldMessengerKey: _messenger,
      title: 'PrePeer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter',
        scaffoldBackgroundColor: const Color(0xFF0b0f19),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1e3a8a),
          brightness: Brightness.dark,
        ),
      ),
      // Very large phone font settings broke labels apart, so cap the scaling.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: child!,
      ),
      home: const PrePeerFlow(),
    );
  }
}

class PrePeerFlow extends StatefulWidget {
  const PrePeerFlow({super.key});

  @override
  State<PrePeerFlow> createState() => _PrePeerFlowState();
}

class _PrePeerFlowState extends State<PrePeerFlow> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    // Automatically transition to onboarding after 2.5 seconds
    Future.delayed(const Duration(milliseconds: 2500), () async {
      // Auto-login: an active Firebase session goes straight to the dashboard.
      try {
        final user = await AuthService.instance.getSessionUser();
        if (user != null && user.isVerified && mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => DashboardScreen(user: user)),
          );
          return;
        }
      } catch (_) {}
      if (mounted && _showSplash) {
        setState(() {
          _showSplash = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Onboarding Screen (Base) with navigation to your screens
          OnboardingScreen(
            onContinueTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignUpScreen()),
              );
            },
            onLoginTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),

          // Splash Screen (Overlay with fade/scale animation)
          AnimatedOpacity(
            opacity: _showSplash ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
            child: IgnorePointer(
              ignoring: !_showSplash,
              child: SplashScreen(
                onTap: () {
                  setState(() {
                    _showSplash = false;
                  });
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SplashScreen extends StatelessWidget {
  final VoidCallback onTap;

  const SplashScreen({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: const EdgeInsets.all(25),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF020617), Color(0xFF0f172a), Color(0xFF1e3a8a)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Status Dot
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Color(0xFF10b981),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),

              // Logo & Title Section
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    margin: const EdgeInsets.only(bottom: 28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color.fromRGBO(0, 0, 0, 0.3),
                          blurRadius: 30,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Center(
                      // Logo painter now draws on the full tile (see LogoPainter)
                      child: CustomPaint(
                        size: const Size(112, 112),
                        painter: LogoPainter(),
                      ),
                    ),
                  ),
                  const Text(
                    'PrePeer',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'CAMPUS PEER MENTORSHIP',
                    style: TextStyle(
                      color: Color(0xFFf59e0b),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Learn from seniors who passed',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFcbd5e1),
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),
                ],
              ),

              // Loading Section
              Column(
                children: [
                  Container(
                    width: 64,
                    height: 6,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1e293b),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        backgroundColor: const Color(0xFF1e293b),
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFf59e0b)),
                      ),
                    ),
                  ),
                  const Text(
                    'Initializing secure session...',
                    style: TextStyle(
                      color: Color(0xFF94a3b8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  final VoidCallback onContinueTap;
  final VoidCallback onLoginTap;

  const OnboardingScreen({
    super.key,
    required this.onContinueTap,
    required this.onLoginTap,
  });

  static const Color _navy = Color(0xFF1B2F72);
  static const Color _ink = Color(0xFF0F1530);
  static const Color _muted = Color(0xFF5B6478);

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FC),
        body: Column(
          children: [
            // ───────── Top hero section ─────────
            Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF1E3A8A),
                    Color(0xFF1C3680),
                    Color(0xFF17254A),
                  ],
                  stops: [0.0, 0.4, 1.0],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: Stack(
                children: [
                  // Decorative circles
                  Positioned(
                    top: -70,
                    right: -60,
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.fromRGBO(80, 120, 220, 0.18),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -60,
                    left: -50,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.fromRGBO(167, 160, 190, 0.28),
                      ),
                    ),
                  ),

                  // Content
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, topInset + 20, 24, 48),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Logo tile
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(13),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color.fromRGBO(8, 16, 48, 0.35),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: CustomPaint(
                                size: const Size(46, 46),
                                painter: LogoPainter(),
                              ),
                            ),
                            // Welcome pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color.fromRGBO(255, 255, 255, 0.18),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: const Text(
                                'Welcome',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Pass your toughest courses with PrePeer',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Find seniors from your own university who already passed the same course.',
                          style: TextStyle(
                            color: Color(0xFFD3DDFB),
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ───────── Bottom content ─────────
            Expanded(
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                        child: IntrinsicHeight(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Spacer(),

                                // Ayesha K. verified card
                                _buildMentorCard(),
                                const SizedBox(height: 18),

                                // Review cards
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: _buildReviewCard(),
                                ),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: _buildPrepPill(),
                                ),
                                const SizedBox(height: 22),

                                // Feature checks
                                const _CheckRow(
                                    text: 'Verified university student emails only'),
                                const SizedBox(height: 12),
                                const _CheckRow(
                                    text: 'Instant 1-on-1 session booking & notes'),

                                const Spacer(),

                                // Button and Login
                                SizedBox(
                                  height: 56,
                                  child: ElevatedButton(
                                    onPressed: onContinueTap,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _navy,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      elevation: 10,
                                      shadowColor:
                                      const Color.fromRGBO(27, 47, 114, 0.35),
                                    ),
                                    child: const Text(
                                      'Continue with University Email',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                GestureDetector(
                                  onTap: onLoginTap,
                                  behavior: HitTestBehavior.opaque,
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Already have an account? ',
                                        style: TextStyle(
                                          color: _muted,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        'Log in',
                                        style: TextStyle(
                                          color: _navy,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          decoration: TextDecoration.underline,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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

  Widget _buildMentorCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(15, 29, 77, 0.18),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFFDEFC4),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const Text(
              'AK',
              style: TextStyle(
                color: Color(0xFF9A5A00),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ayesha K.',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Data Structures · Grade A · Semester 7',
                  style: TextStyle(color: _muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFD9F5E5),
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Text(
              'Verified',
              style: TextStyle(
                color: Color(0xFF0B6B3F),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard() {
    return Container(
      width: 250,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE9ECF3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Data Structures',
            style: TextStyle(
              color: _ink,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4),
          Text(
            "Grade A · Dr. Khan's section",
            style: TextStyle(color: _muted, fontSize: 12.5),
          ),
          SizedBox(height: 4),
          Text(
            '★★★★★',
            style: TextStyle(
              color: Color(0xFFC97A00),
              fontSize: 14,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrepPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFF5A524),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Text(
        'Last-minute prep · Tonight',
        style: TextStyle(
          color: Color(0xFF1A1200),
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String text;

  const _CheckRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: Color(0xFFD9F5E5),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, size: 14, color: Color(0xFF0B6B3F)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Color(0xFF2A3146), fontSize: 14),
          ),
        ),
      ],
    );
  }
}

// Custom Painter for the thin-lined PP logo.
// It draws on the whole white tile (60x60 design grid, scaled to the tile size),
// so give it the same size as the tile: CustomPaint(size: Size(tile, tile)).
class LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bluePaint = Paint()
      ..color = const Color(0xFF1E3FA0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final orangePaint = Paint()
      ..color = const Color(0xFFD9780A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.scale(size.width / 60.0, size.height / 60.0);

    // Blue 'P'
    final bluePath = Path()
      ..moveTo(19, 44)
      ..lineTo(19, 16)
      ..lineTo(29.3, 16)
      ..arcToPoint(
        const Offset(29.3, 28.5),
        radius: const Radius.circular(6.25),
        clockwise: true,
      )
      ..lineTo(19, 28.5);
    canvas.drawPath(bluePath, bluePaint);

    // Orange 'P' (drawn on top, overlapping the blue bowl)
    final orangePath = Path()
      ..moveTo(29.5, 44)
      ..lineTo(29.5, 19.5)
      ..lineTo(39.8, 19.5)
      ..arcToPoint(
        const Offset(39.8, 32),
        radius: const Radius.circular(6.25),
        clockwise: true,
      )
      ..lineTo(29.5, 32);
    canvas.drawPath(orangePath, orangePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
