import 'package:flutter/material.dart';

import 'auth_service.dart';

import '../ui/pp.dart';
import '../utils/validators.dart';
import 'check_email_screen.dart';

/// Forgot password: enter university email to send reset link.
/// Page 8 of the PrePeer complete app flow.
class ForgotPasswordScreen extends StatefulWidget {
  final String? initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _emailCtrl =
      TextEditingController(text: widget.initialEmail ?? '');
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  void _sendResetLink() {
    final email = _emailCtrl.text.trim();
    final err = Validators.universityEmail(email);
    if (err != null) {
      ppSnack(context, err);
      return;
    }

    setState(() => _busy = true);
    AuthService.instance.sendPasswordReset(email).then((_) {
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CheckEmailScreen(email: email),
        ),
      );
    }).catchError((Object e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ppSnack(context, '$e');
    });
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Reset password',
      fixedBottom: PrimaryBtn(
        _busy ? 'Sending...' : 'Send reset link',
        onTap: _busy ? null : _sendResetLink,
      ),
      children: [
        const SizedBox(height: 12),
        Text(
          'Forgot your password?',
          style: Pp.t(26, w: FontWeight.w700, h: 1.2),
        ),
        const SizedBox(height: 10),
        Text(
          "Enter your university email and we'll send you a link to set a new password.",
          style: Pp.t(15, c: Pp.muted, h: 1.5),
        ),
        const SizedBox(height: 28),
        PpField(
          controller: _emailCtrl,
          hint: 'University email',
          keyboard: TextInputType.emailAddress,
        ),
        const SizedBox(height: 20),
        Center(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Text.rich(
              TextSpan(
                text: 'Remembered it? ',
                style: Pp.t(14, c: Pp.muted),
                children: const [
                  TextSpan(
                    text: 'Back to log in',
                    style: TextStyle(
                      color: Pp.blue,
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
