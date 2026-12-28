import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/link_expired_screen.dart';
import '../auth/auth_service.dart';
import '../mentor/mentor_onboarding.dart';
import '../utils/app_colors.dart';
import '../widgets/primary_button.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';

/// Verify email: sent verification link to university email.
/// Page 7 of the PrePeer complete app flow.
class VerifyEmailScreen extends StatefulWidget {
  final String email;
  final bool isMentor;
  final bool initialEmailSent;

  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.isMentor = false,
    this.initialEmailSent = true,
  });

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const int _cooldownSeconds = 30;
  static const int _rateLimitCooldownSeconds = 60;
  Timer? _timer;
  Timer? _autoRetryTimer;
  int _cooldown = _cooldownSeconds;
  bool _resending = false;
  late bool _emailSent;

  @override
  void initState() {
    super.initState();
    _emailSent = widget.initialEmailSent;
    if (_emailSent) {
      _startCooldown(seconds: _cooldownSeconds);
    } else {
      _cooldown = 0;
      if (AuthService.instance.isSignedIn) {
        _autoRetryTimer = Timer(const Duration(seconds: 6), _autoRetrySend);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final reason = AuthService.instance.lastVerificationError;
        _showMessage(
          reason != null
              ? 'Account created. $reason'
              : 'Account created, but the verification email has not been sent yet. Tap "Resend email" below.',
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _autoRetryTimer?.cancel();
    super.dispose();
  }

  Future<void> _autoRetrySend() async {
    if (!mounted || _emailSent || _resending) return;
    setState(() => _resending = true);
    try {
      await AuthService.instance.resendVerification();
      if (!mounted) return;
      setState(() => _emailSent = true);
      _showMessage('Verification email sent to ${widget.email}');
      _startCooldown();
    } catch (_) {
      // Leave cooldown at 0 so the user can manually tap "Resend email".
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  void _startCooldown({int seconds = _cooldownSeconds}) {
    _timer?.cancel();
    setState(() => _cooldown = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _resend() async {
    if (_cooldown > 0 || _resending) return;
    _autoRetryTimer?.cancel();
    setState(() => _resending = true);
    try {
      await AuthService.instance.resendVerification();
      if (!mounted) return;
      setState(() => _emailSent = true);
      _showMessage('Verification email sent again');
      _startCooldown();
    } catch (e) {
      if (!mounted) return;
      final msg = '$e';
      _showMessage(msg);
      final lower = msg.toLowerCase();
      if (lower.contains('too many') || lower.contains('limit reached')) {
        _startCooldown(seconds: _rateLimitCooldownSeconds);
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _checkVerified() async {
    try {
      // Ask Firebase whether the link in the email was opened.
      final verified = await AuthService.instance.markVerified(widget.email);
      if (!mounted) return;
      if (verified == 0) {
        _showMessage(
            'Not verified yet. Open the link we emailed to ${widget.email}, then tap again.');
        return;
      }
      final user = await AuthService.instance.getUserByEmail(widget.email);
      if (!mounted) return;

      final isMentorMode = widget.isMentor ||
          (user != null && user.mentorStatus != 'none');

      if (isMentorMode) {
        _showMessage('Email verified! Awaiting mentor approval.');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const ApprovalPendingScreen(),
          ),
        );
      } else if (user != null) {
        _showMessage('Email verified! Welcome to PrePeer.');
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => DashboardScreen(user: user)),
          (_) => false,
        );
      } else {
        _showMessage('Email verified! Please log in.');
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    } catch (e) {
      if (mounted) _showMessage('Something went wrong: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.background,
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    child: const Icon(
                      Icons.mail_outline_rounded,
                      size: 32,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Check your inbox',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      text: _emailSent
                          ? 'We sent a link to '
                          : 'Verification email is pending for ',
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.textSecondary,
                      ),
                      children: [
                        TextSpan(
                          text: widget.email,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  const _StepRow(kind: 0, label: 'Account created'),
                  const SizedBox(height: 14),
                  const _StepRow(kind: 1, label: 'Verify your email'),
                  const SizedBox(height: 14),
                  _StepRow(
                    kind: widget.isMentor ? 1 : 2,
                    label: 'Mentor approval (mentors only)',
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(
                    label: "I've verified my email",
                    onPressed: _checkVerified,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: (_cooldown > 0 || _resending) ? null : _resend,
                    child: Text(
                      _resending
                          ? 'Sending...'
                          : _cooldown > 0
                              ? 'Resend email in ${_cooldown}s'
                              : 'Resend email',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: (_cooldown > 0 || _resending)
                            ? AppColors.textSecondary
                            : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              LinkExpiredScreen(email: widget.email),
                        ),
                      );
                    },
                    child: const Text(
                      'Test link expired screen',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// kind: 0 = done, 1 = current, 2 = pending
class _StepRow extends StatelessWidget {
  final int kind;
  final String label;

  const _StepRow({required this.kind, required this.label});

  @override
  Widget build(BuildContext context) {
    Widget marker;
    if (kind == 0) {
      marker = Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.success,
        ),
        child: const Icon(Icons.check, size: 14, color: Colors.white),
      );
    } else {
      marker = Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: kind == 1 ? AppColors.primary : AppColors.border,
            width: 2,
          ),
        ),
      );
    }

    return Row(
      children: [
        marker,
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: kind == 1 ? FontWeight.w600 : FontWeight.w400,
              color: kind == 0
                  ? AppColors.textMain
                  : (kind == 1 ? AppColors.primary : AppColors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }
}
