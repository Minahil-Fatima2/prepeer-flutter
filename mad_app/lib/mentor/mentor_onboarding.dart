import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../ui/pp.dart';
import 'mentor_availability.dart';
import 'mentor_data.dart';
import 'mentor_verification_service.dart';

/// "Add a course" (also used for "Submit for approval").
class AddCourseScreen extends StatefulWidget {
  /// When true the screen moves on to "Waiting for approval" after submit.
  final bool firstCourse;
  const AddCourseScreen({super.key, this.firstCourse = true});

  @override
  State<AddCourseScreen> createState() => _AddCourseScreenState();
}

class _AddCourseScreenState extends State<AddCourseScreen> {
  final _name = TextEditingController();
  final _teacher = TextEditingController();
  final _sem = TextEditingController();
  final _grade = TextEditingController();
  final _cgpa = TextEditingController();
  final _bio = TextEditingController();
  PickedProofFile? _proofFile;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _teacher.dispose();
    _sem.dispose();
    _grade.dispose();
    _cgpa.dispose();
    _bio.dispose();
    super.dispose();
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

  Future<void> _submit() async {
    if (_busy) return;
    if (_name.text.trim().isEmpty ||
        _teacher.text.trim().isEmpty ||
        _sem.text.trim().isEmpty ||
        _grade.text.trim().isEmpty) {
      ppSnack(context, 'Fill in every field first.');
      return;
    }
    final cgpaErr = MentorVerificationService.validateCgpa(_cgpa.text);
    if (cgpaErr != null) {
      ppSnack(context, cgpaErr);
      return;
    }
    final bioErr = MentorVerificationService.validateBio(_bio.text);
    if (bioErr != null) {
      ppSnack(context, bioErr);
      return;
    }
    if (_proofFile == null) {
      ppSnack(context, 'Upload your transcript or result proof first.');
      return;
    }

    setState(() => _busy = true);
    try {
      String? proofUrl;
      String? proofName = _proofFile!.name;
      String? proofMime = _proofFile!.mimeType;
      int? proofSize = _proofFile!.sizeBytes;

      if (AuthService.instance.isSignedIn) {
        final uploaded =
            await MentorVerificationService.instance.uploadProof(_proofFile!);
        proofUrl = uploaded.url;
        proofName = uploaded.fileName;
        proofMime = uploaded.mimeType;
        proofSize = uploaded.sizeBytes;

        await AuthService.instance.submitMentorApplication(
          code: '',
          courseName: _name.text.trim(),
          grade: _grade.text.trim().toUpperCase(),
          teacher: _teacher.text.trim(),
          cgpa: _cgpa.text.trim(),
          bio: _bio.text.trim(),
          proofUrl: proofUrl,
          proofFileName: proofName,
          proofMimeType: proofMime,
          proofSizeBytes: proofSize,
          courseSemester: _sem.text.trim(),
        );
      }

      final store = MentorStore.I;
      // Signed-in mentors get the course back from Firestore.
      if (!store.live) {
      store.courses.value = [
        ...store.courses.value,
        MCourse('', _name.text.trim(),
            teacher: _teacher.text.trim(),
            semester: _sem.text.trim(),
            grade: _grade.text.trim().toUpperCase(),
            inReview: true),
      ];
      }

      if (!mounted) return;
      if (widget.firstCourse) {
        store.approval.value = Approval.pending;
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const ApprovalPendingScreen()));
      } else {
        Navigator.pop(context);
        ppSnack(context, 'Course and proof sent for admin approval.');
      }
    } catch (e) {
      if (mounted) ppSnack(context, 'Could not submit application: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Add a course',
      fixedBottom: PrimaryBtn(
        _busy ? 'Uploading & Submitting...' : 'Submit for approval',
        onTap: _busy ? null : _submit,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 0, bottom: 12),
          child: Text(
            'Only add courses you passed. Admin reviews your CGPA, bio, and transcript proof.',
            style: Pp.t(14, c: Pp.muted),
          ),
        ),
        PpField(
            label: 'Course name', controller: _name, hint: 'Data Structures'),
        PpField(label: 'Teacher', controller: _teacher, hint: 'Dr. Khan'),
        Row(
          children: [
            Expanded(
                child: PpField(
                    label: 'Semester',
                    controller: _sem,
                    hint: '4',
                    keyboard: TextInputType.number)),
            const SizedBox(width: 10),
            Expanded(child: PpField(label: 'Grade', controller: _grade, hint: 'A')),
            const SizedBox(width: 10),
            Expanded(
                child: PpField(
                    label: 'CGPA',
                    controller: _cgpa,
                    hint: '3.65',
                    keyboard:
                        const TextInputType.numberWithOptions(decimal: true))),
          ],
        ),
        PpField(
          label: 'Expertise & bio',
          controller: _bio,
          hint: 'Topics you mastered and how you help juniors',
          multiline: true,
          height: 96,
        ),
        TranscriptProofCard(
          file: _proofFile,
          uploading: _busy,
          onPick: _pickProof,
        ),
      ],
    );
  }
}

class _CheckCircle extends StatelessWidget {
  const _CheckCircle();
  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(color: Pp.green, shape: BoxShape.circle),
        child: const Icon(Icons.check, size: 16, color: Colors.white),
      );
}

/// "Waiting for approval" (navy full screen with a white card).
class ApprovalPendingScreen extends StatelessWidget {
  const ApprovalPendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return DefaultTextStyle(
      style: Pp.t(15),
      child: Scaffold(
        backgroundColor: Pp.navy,
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(22, top + 76, 22, 24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: Pp.bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: Pp.blue, width: 2),
                  ),
                  child: const Icon(Icons.hourglass_top_rounded, size: 36, color: Pp.blue),
                ),
                const SizedBox(height: 16),
                Text('Waiting for approval',
                    textAlign: TextAlign.center, style: Pp.t(26, w: FontWeight.w700, h: 1.2)),
                const SizedBox(height: 8),
                Text(
                  "We're checking your transcript. You can start teaching once you're approved.",
                  textAlign: TextAlign.center,
                  style: Pp.t(15, c: Pp.muted),
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(children: [
                        _CheckCircle(),
                        SizedBox(width: 12),
                        Text('Account created'),
                      ]),
                      const SizedBox(height: 12),
                      const Row(children: [
                        _CheckCircle(),
                        SizedBox(width: 12),
                        Text('Course submitted'),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        const PpRadioDot(on: false, offBorder: Pp.blue),
                        const SizedBox(width: 12),
                        Text('Admin review', style: Pp.t(15, w: FontWeight.w600, c: Pp.blue)),
                      ]),
                      Padding(
                        padding: const EdgeInsets.only(left: 38, top: 4, bottom: 18),
                        child: Text('Usually takes 1 to 2 days.',
                            style: Pp.t(13, c: Pp.muted)),
                      ),
                    ],
                  ),
                ),
                fullW(PrimaryBtn('Use Student mode meanwhile',
                    onTap: () => Navigator.maybePop(context))),
                const SizedBox(height: 14),
                Text("We'll notify you when it's done.", style: Pp.t(14, c: Pp.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "You're approved!"
class ApprovedScreen extends StatelessWidget {
  const ApprovedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      scroll: true,
      children: [
        PpEmpty(
          icon: Icons.check_rounded,
          title: "You're approved!",
          text: 'You can now accept requests. Add your availability so students can book you.',
          button: 'Set availability',
          onButton: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const AvailabilityScreen())),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Go to '),
                TextSpan(
                    text: 'Dashboard',
                    style: Pp.t(14, w: FontWeight.w700, c: Pp.blue)),
              ]),
              style: Pp.t(14, c: Pp.muted),
            ),
          ),
        ),
      ],
    );
  }
}

/// "Not approved" (Application).
class NotApprovedScreen extends StatelessWidget {
  const NotApprovedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reason = MentorStore.I.rejectReason;
    return PpScreen(
      backTitle: 'Application',
      fixedBottom: PrimaryBtn(
        'Upload again',
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const AddCourseScreen())),
      ),
      children: [
        PpBanner(red: true, spans: [
          TextSpan(
              text: "Your application wasn't approved.",
              style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: '\nReason: $reason.'),
        ]),
        if (!MentorStore.I.live || MentorStore.I.rejected != null)
          PpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PpChip(MentorStore.I.rejected?.name ?? 'Course',
                    kind: ChipKind.blue),
                const SizedBox(height: 6),
                Text(MentorStore.I.rejected?.name ?? 'Data Structures',
                    style: Pp.t(19, w: FontWeight.w700, h: 1.2)),
                const SizedBox(height: 2),
                Text(
                    MentorStore.I.rejected == null
                        ? 'Grade A · Submitted 12 Nov'
                        : 'Grade ${MentorStore.I.rejected!.grade} · Submitted ${MentorStore.I.rejected!.teacher}',
                    style: Pp.t(13, c: Pp.muted)),
              ],
            ),
          ),
        PpCard(
          color: Pp.info,
          child: Text(
            'Upload a clear photo or PDF of your grade sheet and submit again. You can keep using Student mode.',
            style: Pp.t(13.5),
          ),
        ),
      ],
    );
  }
}
