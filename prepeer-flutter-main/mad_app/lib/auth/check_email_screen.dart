import 'dart:async';

import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import 'auth_service.dart';

import '../ui/pp.dart';

/// Check your email: link sent for password reset.
/// Page 8 of the PrePeer complete app flow.
class CheckEmailScreen extends StatefulWidget {
  final String email;

  const CheckEmailScreen({super.key, required this.email});

  @override
  State<CheckEmailScreen> createState() => _CheckEmailScreenState();
}

class _CheckEmailScreenState extends State<CheckEmailScreen> {
  static const int _cooldownSeconds = 30;
  Timer? _timer;
  int _cooldown = _cooldownSeconds;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _resend() async {
    if (_cooldown > 0) return;
    try {
      await AuthService.instance.sendPasswordReset(widget.email);
      if (!mounted) return;
      ppSnack(context, 'Reset link sent again to ${widget.email}');
      _startCooldown();
    } catch (e) {
      if (mounted) ppSnack(context, '$e');
    }
  }

  void _openEmailApp() {
    // The new password is chosen on the page that the email link opens.
    // After that, the user logs in again here.
    ppSnack(context, 'Open the link in your email, set a new password, then log in.');
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Reset password',
      children: [
        const SizedBox(height: 70),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: Color(0xFFE8ECF8),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mail_outline_rounded,
              size: 38,
              color: Pp.blue,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Check your email',
            style: Pp.t(24, w: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'We sent a reset link to ${widget.email}. It works for 1 hour.',
              textAlign: TextAlign.center,
              style: Pp.t(15, c: Pp.muted, h: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: SizedBox(
            width: 220,
            child: PrimaryBtn('Open email app', onTap: _openEmailApp),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: GestureDetector(
            onTap: _cooldown > 0 ? null : _resend,
            child: Text.rich(
              TextSpan(
                text: "Didn't get it? ",
                style: Pp.t(14, c: Pp.muted),
                children: [
                  TextSpan(
                    text: _cooldown > 0
                        ? 'Resend in ${_cooldown}s'
                        : 'Resend link',
                    style: TextStyle(
                      color: _cooldown > 0 ? Pp.muted : Pp.blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
