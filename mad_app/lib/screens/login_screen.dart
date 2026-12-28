import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../admin/admin_login_screen.dart';
import '../auth/forgot_password_screen.dart';
import '../auth/auth_service.dart';
import '../utils/app_colors.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/auth_logo.dart';
import '../widgets/primary_button.dart';
import 'dashboard_screen.dart';
import 'signup_screen.dart';
import 'verify_email_screen.dart';

/// Log in screen (no role tabs; opens in last used mode).
/// Pages 7 and 8 of the PrePeer complete app flow.
class LoginScreen extends StatefulWidget {
  final bool showInitialError;

  const LoginScreen({super.key, this.showInitialError = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passCtrl;
  bool _busy = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.showInitialError) {
      _emailCtrl = TextEditingController(
          text: 'fa24-bcs-165@students.cuisahiwal.edu.pk');
      _passCtrl = TextEditingController(text: 'wrongpass');
      _errorMessage = 'Wrong email or password. Try again.';
    } else {
      _emailCtrl = TextEditingController();
      _passCtrl = TextEditingController();
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _login() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    try {
      final email = _emailCtrl.text.trim();
      final result = await AuthService.instance.login(
        email: email,
        password: _passCtrl.text,
      );
      if (!mounted) return;

      switch (result.status) {
        case LoginStatus.noAccount:
          setState(() {
            _errorMessage = 'Wrong email or password. Try again.';
          });
          break;
        case LoginStatus.wrongPassword:
          setState(() {
            _errorMessage = 'Wrong email or password. Try again.';
          });
          break;
        case LoginStatus.wrongRole:
          setState(() {
            _errorMessage = 'Wrong email or password. Try again.';
          });
          break;
        case LoginStatus.notVerified:
          _showMessage('Please verify your email first.');
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VerifyEmailScreen(
                email: email,
                initialEmailSent: false,
              ),
            ),
          );
          break;
        case LoginStatus.success:
          _showMessage('Welcome back, ${result.user!.name}!');
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) => DashboardScreen(user: result.user!)),
            (route) => false,
          );
          break;
      }
    } catch (e) {
      if (mounted) _showMessage('Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Developer check: long-press the "Welcome back" title.
  Future<void> _showDbDump() async {
    final dump = await AuthService.instance.debugDump();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Database check'),
        content: Text(dump),
      ),
    );
  }

  void _forgotPassword() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ForgotPasswordScreen(initialEmail: _emailCtrl.text.trim()),
      ),
    );
  }

  void _resendVerification() {
    if (!AuthService.instance.isSignedIn) {
      _showMessage(
        'Enter your email and password and tap Log in to resend your verification email.',
      );
      return;
    }
    final email = _emailCtrl.text.trim().isEmpty
        ? 'fa24-bcs-165@students.cuisahiwal.edu.pk'
        : _emailCtrl.text.trim();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VerifyEmailScreen(
          email: email,
          initialEmailSent: false,
        ),
      ),
    );
  }

  void _openAdminLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
    );
  }

  void _openSignUp() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const SignUpScreen()),
    );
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
                  SizedBox(
                    width: double.infinity,
                    child: Stack(
                      children: [
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: 280,
                          child: _Header(
                            topInset: media.padding.top,
                            onTitleLongPress: _showDbDump,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 200, 24, 0),
                          child: _buildCard(),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        24, 24, 24, 20 + media.padding.bottom),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: _openSignUp,
                          child: const Text.rich(
                            TextSpan(
                              text: 'New here? ',
                              style: TextStyle(
                                  fontSize: 14, color: AppColors.textSecondary),
                              children: [
                                TextSpan(
                                  text: 'Create an account',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.only(top: 12),
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _openAdminLogin,
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shield_outlined,
                                    size: 15, color: AppColors.textSecondary),
                                SizedBox(width: 6),
                                Text.rich(
                                  TextSpan(
                                    text: 'Staff? ',
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textSecondary),
                                    children: [
                                      TextSpan(
                                        text: 'Admin log in',
                                        style: TextStyle(
                                          color: Color(0xFF1F2937),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Error banner if any
            if (_errorMessage != null)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

            AppTextField(
              hint: 'University email',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.universityEmail,
              fillColor: AppColors.background,
            ),
            const SizedBox(height: 14),
            AppTextField(
              hint: 'Password',
              controller: _passCtrl,
              isPassword: true,
              textInputAction: TextInputAction.done,
              validator: Validators.loginPassword,
              fillColor: AppColors.background,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _forgotPassword,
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
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: _busy ? 'Logging in...' : 'Log in',
              onPressed: _busy ? () {} : _login,
            ),
            const SizedBox(height: 14),
            const Center(
              child: Text(
                "You'll open in the mode you used last.",
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
              Center(
                child: GestureDetector(
                  onTap: _resendVerification,
                  child: const Text.rich(
                    TextSpan(
                      text: 'Not verified yet? ',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                      children: [
                        TextSpan(
                          text: 'Resend link',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final double topInset;
  final VoidCallback? onTitleLongPress;

  const _Header({required this.topInset, this.onTitleLongPress});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, topInset + 28, 24, 0),
      decoration: const BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: CustomPaint(
                size: const Size(32, 32),
                painter: AuthLogoPainter(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onLongPress: onTitleLongPress,
            child: const Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Log in with your university email',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFFD3DDFB),
            ),
          ),
        ],
      ),
    );
  }
}
