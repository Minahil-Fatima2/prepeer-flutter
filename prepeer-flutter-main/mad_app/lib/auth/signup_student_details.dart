import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../screens/verify_email_screen.dart';
import '../shared/settings_shared.dart';
import '../ui/pp.dart';

/// Sign up step 2 (Student): Tell us about your studies.
/// Page 6 of the PrePeer complete app flow.
class SignupStudentDetailsScreen extends StatefulWidget {
  final String name;
  final String email;
  final String password;

  const SignupStudentDetailsScreen({
    super.key,
    required this.name,
    required this.email,
    required this.password,
  });

  @override
  State<SignupStudentDetailsScreen> createState() =>
      _SignupStudentDetailsScreenState();
}

class _SignupStudentDetailsScreenState
    extends State<SignupStudentDetailsScreen> {
  static const _departments = [
    'Computer Science',
    'Software Eng.',
    'Electrical',
    'Business',
    'Mathematics',
    'Physics',
  ];

  static const _semesters = ['1', '2', '3', '4', '5', '6', '7', '8'];

  String _dept = 'Computer Science';
  String _semester = '4';
  final _rollCtrl = TextEditingController(text: 'FA24-BCS-165');
  bool _agreed = true;
  bool _busy = false;

  @override
  void dispose() {
    _rollCtrl.dispose();
    super.dispose();
  }

  void _pickDepartment() {
    showPpSheet<void>(context, (ctx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Select Department'),
          ..._departments.map((d) => ListTile(
                title: Text(d, style: Pp.t(15)),
                trailing: _dept == d
                    ? const Icon(Icons.check, color: Pp.blue)
                    : null,
                onTap: () {
                  setState(() => _dept = d);
                  Navigator.pop(ctx);
                },
              )),
        ],
      );
    });
  }

  void _pickSemester() {
    showPpSheet<void>(context, (ctx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Select Semester'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _semesters.map((s) {
              final sel = _semester == s;
              return GestureDetector(
                onTap: () {
                  setState(() => _semester = s);
                  Navigator.pop(ctx);
                },
                child: Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? Pp.blue : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: sel ? Pp.blue : Pp.line),
                  ),
                  child: Text(
                    s,
                    style: Pp.t(16,
                        w: FontWeight.w600,
                        c: sel ? Colors.white : Pp.ink),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],
      );
    });
  }

  Future<void> _createAccount() async {
    if (_busy) return;
    if (!_agreed) {
      ppSnack(context, 'Please agree to the Terms and Privacy policy.');
      return;
    }

    setState(() => _busy = true);
    try {
      await AuthService.instance.registerUser(
        name: widget.name,
        email: widget.email,
        password: widget.password,
        role: 'student',
        dept: _dept,
        semester: _semester,
        roll: _rollCtrl.text.trim(),
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => VerifyEmailScreen(
            email: widget.email,
            isMentor: false,
          ),
        ),
      );
    } catch (e) {
      if (mounted) ppSnack(context, 'Could not create account: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Sign up',
      fixedBottom: PrimaryBtn(
        _busy ? 'Creating...' : 'Create account',
        onTap: _busy ? null : _createAccount,
      ),
      children: [
        // Two blue bars for Step 2 of 2
        Row(
          children: [
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: Pp.blue,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: Pp.blue,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'STEP 2 OF 2',
          style: Pp.t(12, w: FontWeight.w700, c: Pp.muted, ls: 1),
        ),
        const SizedBox(height: 6),
        Text(
          'Tell us about your\nstudies',
          style: Pp.t(26, w: FontWeight.w700, h: 1.2),
        ),
        const SizedBox(height: 24),

        // Department field
        PpField(
          label: 'Department',
          text: _dept,
          readOnly: true,
          onTap: _pickDepartment,
          suffix: const Icon(Icons.arrow_drop_down, color: Pp.muted),
        ),

        // Semester field
        PpField(
          label: 'Semester',
          text: _semester,
          readOnly: true,
          onTap: _pickSemester,
          suffix: const Icon(Icons.arrow_drop_down, color: Pp.muted),
        ),

        // Roll number (optional) field
        PpField(
          label: 'Roll number (optional)',
          controller: _rollCtrl,
          hint: 'FA24-BCS-165',
        ),

        const SizedBox(height: 8),

        // Terms and Privacy Checkbox
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _agreed = !_agreed),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _agreed ? Pp.blue : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: _agreed ? Pp.blue : Pp.line,
                    width: 1.5,
                  ),
                ),
                child: _agreed
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TermsScreen()),
                  ),
                  child: Text.rich(
                    TextSpan(
                      text: 'I agree to the ',
                      style: Pp.t(13.5, c: Pp.ink),
                      children: const [
                        TextSpan(
                          text: 'Terms and Privacy policy',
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
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
