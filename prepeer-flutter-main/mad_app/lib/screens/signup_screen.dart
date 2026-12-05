import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/signup_mentor_course.dart';
import '../auth/signup_student_details.dart';
import '../auth/auth_service.dart';
import '../utils/app_colors.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';
import 'login_screen.dart';

/// Sign up (Start as) - Step 1 of 2.
/// Page 6 of the PrePeer complete app flow.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isMentor = false;
  bool _busy = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _next() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    _busy = true;
    try {
      final email = _emailCtrl.text.trim();

      // Check if email already registered
      if (await AuthService.instance.emailExists(email)) {
        if (!mounted) return;
        _showMessage(
            'An account with this email already exists. Please log in.');
        return;
      }

      if (!mounted) return;

      // Navigate to Step 2 based on selected role
      if (_isMentor) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SignupMentorCourseScreen(
              name: _nameCtrl.text.trim(),
              email: email,
              password: _passCtrl.text,
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SignupStudentDetailsScreen(
              name: _nameCtrl.text.trim(),
              email: email,
              password: _passCtrl.text,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) _showMessage('Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Widget _bar(Color color) {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Progress bar (Step 1 of 2)
                        Row(
                          children: [
                            Expanded(child: _bar(AppColors.primary)),
                            const SizedBox(width: 8),
                            Expanded(child: _bar(const Color(0xFFD5DAE5))),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'STEP 1 OF 2',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Start as',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Student Card
                        _RoleCard(
                          letter: 'S',
                          title: 'Student',
                          subtitle: 'Find seniors, notes and sessions',
                          badgeColor: const Color(0xFF1E3A8A),
                          letterColor: Colors.white,
                          selected: !_isMentor,
                          onTap: () => setState(() => _isMentor = false),
                        ),
                        const SizedBox(height: 10),

                        // Mentor Card
                        _RoleCard(
                          letter: 'M',
                          title: 'Mentor',
                          subtitle: 'Share what you passed and help juniors',
                          badgeColor: const Color(0xFFF59E0B),
                          letterColor: Colors.white,
                          selected: _isMentor,
                          onTap: () => setState(() => _isMentor = true),
                        ),
                        const SizedBox(height: 10),

                        const Text(
                          'You can switch between Student and Mentor any time from Profile.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Full name
                        AppTextField(
                          hint: 'Full name',
                          controller: _nameCtrl,
                          textInputAction: TextInputAction.next,
                          validator: Validators.name,
                        ),
                        const SizedBox(height: 12),

                        // University email
                        AppTextField(
                          hint: 'University email',
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: Validators.universityEmail,
                        ),
                        const SizedBox(height: 12),

                        // Password
                        AppTextField(
                          hint: 'Password',
                          controller: _passCtrl,
                          isPassword: true,
                          textInputAction: TextInputAction.next,
                          validator: Validators.newPassword,
                        ),
                        const SizedBox(height: 12),

                        // Confirm password
                        AppTextField(
                          hint: 'Confirm password',
                          controller: _confirmCtrl,
                          isPassword: true,
                          textInputAction: TextInputAction.done,
                          validator: Validators.confirmPassword(_passCtrl),
                        ),

                        const Spacer(),
                        const SizedBox(height: 20),

                        PrimaryButton(
                          label: _busy ? 'Checking...' : 'Next',
                          onPressed: _busy ? () {} : _next,
                        ),
                        const SizedBox(height: 16),

                        Center(
                          child: GestureDetector(
                            onTap: _openLogin,
                            child: const Text.rich(
                              TextSpan(
                                text: 'Already have an account? ',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Log in',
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String letter;
  final String title;
  final String subtitle;
  final Color badgeColor;
  final Color letterColor;
  final bool selected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.letter,
    required this.title,
    required this.subtitle,
    required this.badgeColor,
    required this.letterColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                letter,
                style: TextStyle(
                  color: letterColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : const Color(0xFFD5DAE5),
                  width: 1.5,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
