import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/auth_service.dart';
import '../screens/dashboard_screen.dart';
import '../utils/app_colors.dart';
import '../widgets/app_text_field.dart';

/// Admin log in (grey). Opened from the "Staff? Admin log in" link at the
/// bottom of the login screen. Admin accounts can't be created in the app.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  static const _slate = Color(0xFF1F2937);
  static const _slateDark = Color(0xFF111827);

  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _login() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final result = await AuthService.instance.loginAsAdmin(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (!mounted) return;
      final user = result.user;
      if (result.status == LoginStatus.success &&
          user != null &&
          user.role == 'admin') {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => DashboardScreen(user: user)),
          (route) => false,
        );
        return;
      }
      if (result.status == LoginStatus.success) {
        // A normal account signed in here: undo the saved session.
        await AuthService.instance.clearSession();
      }
      // One message for every failure, so nobody can probe for admin emails.
      _message('Wrong email or password. Try again.');
    } catch (e) {
      if (mounted) _message('Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        height: 300,
                        padding: EdgeInsets.fromLTRB(24, media.padding.top + 36, 24, 0),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [_slateDark, _slate],
                          ),
                          borderRadius:
                              BorderRadius.vertical(bottom: Radius.circular(32)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFF374151),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.shield_outlined,
                                  color: Colors.white, size: 26),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Admin log in',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'For PrePeer staff only',
                              style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 224, 24, 0),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AppTextField(
                                  hint: 'Admin email',
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  fillColor: AppColors.background,
                                  validator: (v) {
                                    final e = (v ?? '').trim();
                                    if (e.isEmpty) return 'Enter your admin email';
                                    if (!e.contains('@')) return 'Enter a valid email';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                AppTextField(
                                  hint: 'Password',
                                  controller: _passCtrl,
                                  isPassword: true,
                                  textInputAction: TextInputAction.done,
                                  fillColor: AppColors.background,
                                  validator: (v) =>
                                      (v == null || v.isEmpty) ? 'Enter your password' : null,
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => _message(
                                        'Ask the PrePeer team to reset an admin password.'),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text(
                                      'Forgot password?',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  height: 52,
                                  child: ElevatedButton(
                                    onPressed: _busy ? null : _login,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _slate,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14)),
                                      textStyle: const TextStyle(
                                          fontSize: 15, fontWeight: FontWeight.w600),
                                    ),
                                    child: Text(_busy ? 'Logging in...' : 'Log in as admin'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(24, 24, 24, 32 + media.padding.bottom),
                    child: GestureDetector(
                      onTap: () => Navigator.maybePop(context),
                      child: const Text.rich(
                        TextSpan(
                          text: 'Not staff? ',
                          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                          children: [
                            TextSpan(
                              text: 'Student and mentor log in',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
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
          ],
        ),
      ),
    );
  }
}
