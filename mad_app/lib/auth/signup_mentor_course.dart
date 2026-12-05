import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../mentor/mentor_data.dart';
import '../mentor/mentor_verification_service.dart';
import '../screens/verify_email_screen.dart';
import '../shared/settings_shared.dart';
import '../ui/pp.dart';

/// Sign up step 2 (Mentor): Add a course you passed + verification proof.
class SignupMentorCourseScreen extends StatefulWidget {
  final String name;
  final String email;
  final String password;

  const SignupMentorCourseScreen({
    super.key,
    required this.name,
    required this.email,
    required this.password,
  });

  @override
  State<SignupMentorCourseScreen> createState() =>
      _SignupMentorCourseScreenState();
}

class _SignupMentorCourseScreenState extends State<SignupMentorCourseScreen> {
  static const _departments = [
    'Computer Science',
    'Software Eng.',
    'Electrical',
    'Business',
    'Mathematics',
    'Physics',
  ];

  static const _grades = ['A', 'A-', 'B+', 'B', 'B-', 'C+', 'C'];

  String _dept = 'Computer Science';
  final _codeCtrl = TextEditingController();
  final _courseNameCtrl = TextEditingController();
  String _grade = 'A';
  final _teacherCtrl = TextEditingController();
  final _cgpaCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _rollCtrl = TextEditingController();
  PickedProofFile? _proofFile;
  bool _agreed = true;
  bool _busy = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _courseNameCtrl.dispose();
    _teacherCtrl.dispose();
    _cgpaCtrl.dispose();
    _bioCtrl.dispose();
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

  void _pickGrade() {
    showPpSheet<void>(context, (ctx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Select Grade'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _grades.map((g) {
              final sel = _grade == g;
              return GestureDetector(
                onTap: () {
                  setState(() => _grade = g);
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
                    g,
                    style: Pp.t(16,
                        w: FontWeight.w600, c: sel ? Colors.white : Pp.ink),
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

  Future<void> _pickProof() async {
    try {
      final picked = await MentorVerificationService.instance.pickProofFile();
      if (picked != null && mounted) {
        setState(() => _proofFile = picked);
        ppSnack(context, 'Selected ${picked.name} (${picked.formattedSize})');
      }
    } catch (e) {
      if (mounted) ppSnack(context, '$e');
    }
  }

  Future<void> _createAccount() async {
    if (_busy) return;
    final code = _codeCtrl.text.trim().toUpperCase();
    final courseName = _courseNameCtrl.text.trim();
    final teacher = _teacherCtrl.text.trim();
    if (code.isEmpty) {
      ppSnack(context, 'Please enter a course code.');
      return;
    }
    if (courseName.isEmpty) {
      ppSnack(context, 'Please enter the course name.');
      return;
    }
    if (teacher.isEmpty) {
      ppSnack(context, 'Please enter teacher name.');
      return;
    }
    final cgpaErr = MentorVerificationService.validateCgpa(_cgpaCtrl.text);
    if (cgpaErr != null) {
      ppSnack(context, cgpaErr);
      return;
    }
    final bioErr = MentorVerificationService.validateBio(_bioCtrl.text);
    if (bioErr != null) {
      ppSnack(context, bioErr);
      return;
    }
    if (_proofFile == null) {
      ppSnack(context, 'Please upload your transcript or result proof.');
      return;
    }
    if (!_agreed) {
      ppSnack(context, 'Please agree to the Terms and Privacy policy.');
      return;
    }
    if (!CloudinaryConfig.isConfigured) {
      ppSnack(
        context,
        'Cloudinary is not configured. Set CLOUDINARY_CLOUD_NAME & CLOUDINARY_UPLOAD_PRESET in lib/config/cloudinary_config.dart.',
      );
      return;
    }

    setState(() => _busy = true);
    try {
      // Upload transcript proof first so a failed upload never leaves an orphan Auth account.
      final uploaded =
          await MentorVerificationService.instance.uploadProof(_proofFile!);

      await AuthService.instance.registerUser(
        name: widget.name,
        email: widget.email,
        password: widget.password,
        role: 'mentor',
        dept: _dept,
        semester: '4',
        roll: _rollCtrl.text.trim(),
        cgpa: _cgpaCtrl.text.trim(),
        bio: _bioCtrl.text.trim(),
      );

      await AuthService.instance.submitMentorApplication(
        code: code,
        courseName: courseName,
        grade: _grade,
        teacher: teacher,
        cgpa: _cgpaCtrl.text.trim(),
        bio: _bioCtrl.text.trim(),
        proofUrl: uploaded.url,
        proofFileName: uploaded.fileName,
        proofMimeType: uploaded.mimeType,
        proofSizeBytes: uploaded.sizeBytes,
      );

      MentorStore.I.courses.value = [
        ...MentorStore.I.courses.value,
        MCourse(
          code,
          courseName,
          teacher: teacher,
          grade: _grade,
          inReview: true,
        ),
      ];

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => VerifyEmailScreen(
            email: widget.email,
            isMentor: true,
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
        _busy ? 'Uploading & Creating...' : 'Create account',
        onTap: _busy ? null : _createAccount,
      ),
      children: [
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
          'Mentor verification\n& first course',
          style: Pp.t(26, w: FontWeight.w700, h: 1.2),
        ),
        const SizedBox(height: 20),

        PpField(
          label: 'Department',
          text: _dept,
          readOnly: true,
          onTap: _pickDepartment,
          suffix: const Icon(Icons.arrow_drop_down, color: Pp.muted),
        ),
        PpField(
          label: 'Roll number (optional)',
          controller: _rollCtrl,
          hint: 'FA24-BCS-165',
        ),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: PpField(
                label: 'Course code',
                controller: _codeCtrl,
                hint: 'CS-201',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: PpField(
                label: 'Grade',
                text: _grade,
                readOnly: true,
                onTap: _pickGrade,
                suffix: const Icon(Icons.arrow_drop_down, color: Pp.muted),
              ),
            ),
          ],
        ),
        PpField(
          label: 'Course name',
          controller: _courseNameCtrl,
          hint: 'Data Structures',
        ),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: PpField(
                label: 'Teacher',
                controller: _teacherCtrl,
                hint: 'Dr. Khan',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: PpField(
                label: 'CGPA',
                controller: _cgpaCtrl,
                hint: '3.65',
                keyboard: const TextInputType.numberWithOptions(decimal: true),
              ),
            ),
          ],
        ),
        PpField(
          label: 'Expertise & bio',
          controller: _bioCtrl,
          hint: 'Topics you can teach and your tutoring style',
          multiline: true,
          height: 96,
        ),

        const SizedBox(height: 4),
        TranscriptProofCard(
          file: _proofFile,
          uploading: _busy,
          onPick: _pickProof,
        ),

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
