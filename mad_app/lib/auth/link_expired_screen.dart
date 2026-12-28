import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../screens/verify_email_screen.dart';
import '../ui/pp.dart';
import 'auth_service.dart';

/// Link expired: shown when email verification link has timed out.
/// Page 7 of the PrePeer complete app flow.
class LinkExpiredScreen extends StatelessWidget {
  final String email;

  const LinkExpiredScreen({
    super.key,
    this.email = 'fa24-bcs-165@students.cuisahiwal.edu.pk',
  });

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      children: [
        const SizedBox(height: 120),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: Color(0xFFE8ECF8),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '!',
                style: Pp.t(40, w: FontWeight.w700, c: Pp.blue, h: 1),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'This link has expired',
            style: Pp.t(24, w: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Text(
              'Verification links work for 24 hours. We can send you a new one.',
              textAlign: TextAlign.center,
              style: Pp.t(15, c: Pp.muted, h: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: SizedBox(
            width: 200,
            child: PrimaryBtn(
              'Send a new link',
              onTap: () async {
                final nav = Navigator.of(context);
                var sent = false;
                try {
                  await AuthService.instance.resendVerification();
                  sent = true;
                  if (context.mounted) {
                    ppSnack(context, 'New verification link sent to $email');
                  }
                } catch (e) {
                  if (context.mounted) ppSnack(context, '$e');
                }
                nav.pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => VerifyEmailScreen(
                      email: email,
                      initialEmailSent: sent,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: Text(
              'Back to Log in',
              style: Pp.t(14, w: FontWeight.w600, c: Pp.blue),
            ),
          ),
        ),
      ],
    );
  }
}
