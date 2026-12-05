import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../ui/pp.dart';

/// Password updated: confirmation that new password is saved.
/// Page 9 of the PrePeer complete app flow.
class PasswordUpdatedScreen extends StatelessWidget {
  const PasswordUpdatedScreen({super.key});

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
            child: const Icon(
              Icons.check_rounded,
              size: 44,
              color: Pp.blue,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Password updated',
            style: Pp.t(24, w: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'You can now log in with your new password.',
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
              'Log in',
              onTap: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
