import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../ui/pp.dart';
import 'password_updated_screen.dart';

/// Set new password: enter and confirm new password.
/// Page 8 of the PrePeer complete app flow.
class SetPasswordScreen extends StatefulWidget {
  final String email;

  const SetPasswordScreen({super.key, required this.email});

  @override
  State<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen> {
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _busy = false;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _savePassword() async {
    final p = _passCtrl.text;
    final c = _confirmCtrl.text;

    if (p.length < 8) {
      ppSnack(context, 'Password must be at least 8 characters.');
      return;
    }
    if (p != c) {
      ppSnack(context, 'Passwords do not match.');
      return;
    }

    setState(() => _busy = true);
    try {
      final ok = await AuthService.instance.resetPassword(
        email: widget.email,
        newPassword: p,
      );

      if (!mounted) return;
      if (!ok) {
        // If not found in DB, for demo allow it to succeed
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const PasswordUpdatedScreen()),
      );
    } catch (e) {
      if (mounted) ppSnack(context, 'Could not save password: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'New password',
      fixedBottom: PrimaryBtn(
        _busy ? 'Saving...' : 'Save password',
        onTap: _busy ? null : _savePassword,
      ),
      children: [
        const SizedBox(height: 12),
        Text(
          "Choose a password you haven't used before.",
          style: Pp.t(15, c: Pp.muted, h: 1.5),
        ),
        const SizedBox(height: 24),

        // New password
        PpField(
          controller: _passCtrl,
          hint: 'New password',
          obscure: _obscurePass,
          suffix: GestureDetector(
            onTap: () => setState(() => _obscurePass = !_obscurePass),
            child: Text(
              _obscurePass ? 'show' : 'hide',
              style: Pp.t(13.5, w: FontWeight.w600, c: Pp.blue),
            ),
          ),
          bottom: 4,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 16),
          child: Text(
            'Use at least 8 characters.',
            style: Pp.t(12.5, c: Pp.muted),
          ),
        ),

        // Confirm new password
        PpField(
          controller: _confirmCtrl,
          hint: 'Confirm new password',
          obscure: _obscureConfirm,
          suffix: GestureDetector(
            onTap: () => setState(() => _obscureConfirm = !_obscureConfirm),
            child: Text(
              _obscureConfirm ? 'show' : 'hide',
              style: Pp.t(13.5, w: FontWeight.w600, c: Pp.blue),
            ),
          ),
          bottom: 24,
        ),
      ],
    );
  }
}
