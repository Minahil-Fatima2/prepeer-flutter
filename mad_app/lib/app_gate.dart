import 'package:flutter/material.dart';

import 'admin/admin_screens.dart';
import 'data/student_data.dart';
import 'auth/auth_service.dart';
import 'mentor/mentor_data.dart';
import 'mentor/mentor_onboarding.dart';
import 'mentor/mentor_shell.dart';
import 'shared/settings_shared.dart' show AppPrefs;
import 'student/student_shell.dart';

enum AppMode { student, mentor }

/// Holds the current mode (one account, two modes).
class ModeGate extends StatefulWidget {
  final AppUser user;
  const ModeGate({super.key, required this.user});

  /// Call from any Student or Mentor screen.
  static bool switchTo(BuildContext context, AppMode mode) {
    final state = context.findAncestorStateOfType<ModeGateState>();
    if (state != null) {
      state.switchTo(mode);
      return true;
    }
    return false;
  }

  @override
  State<ModeGate> createState() => ModeGateState();
}

class ModeGateState extends State<ModeGate> {
  late AppMode _mode;

  static Approval _fromDb(String s) {
    switch (s) {
      case 'pending':
        return Approval.pending;
      case 'approved':
        return Approval.approved;
      case 'rejected':
        return Approval.rejected;
      default:
        return Approval.none;
    }
  }

  static String _toDb(Approval a) {
    switch (a) {
      case Approval.pending:
        return 'pending';
      case Approval.approved:
        return 'approved';
      case Approval.rejected:
        return 'rejected';
      case Approval.none:
        return 'none';
    }
  }

  bool get _approved => MentorStore.I.approval.value == Approval.approved;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    final initialApproval = (u.role == 'mentor' && u.mentorStatus == 'none')
        ? Approval.approved
        : _fromDb(u.mentorStatus);
    MentorStore.I.approval.value = initialApproval;
    MentorStore.I.approval.addListener(_saveApproval);
    MentorStore.I.name = u.name;
    if (u.rejectReason.isNotEmpty) MentorStore.I.rejectReason = u.rejectReason;
    AppPrefs.openIn = u.openIn;
    StudentStore.I.load(u);
    if (u.openIn == 1) {
      _mode = AppMode.student;
    } else if (u.openIn == 2) {
      _mode = _approved ? AppMode.mentor : AppMode.student;
    } else {
      _mode = ((u.lastMode == 'mentor' || u.role == 'mentor') && _approved)
          ? AppMode.mentor
          : AppMode.student;
    }
  }

  @override
  void dispose() {
    MentorStore.I.approval.removeListener(_saveApproval);
    super.dispose();
  }

  Future<void> _saveApproval() async {
    try {
      await AuthService.instance
          .setMentorStatus(widget.user.id, _toDb(MentorStore.I.approval.value));
    } catch (_) {}
  }

  void switchTo(AppMode mode) {
    if (mode == AppMode.mentor) {
      switch (MentorStore.I.approval.value) {
        case Approval.none:
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const AddCourseScreen()));
          return;
        case Approval.pending:
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const ApprovalPendingScreen()));
          return;
        case Approval.rejected:
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => const NotApprovedScreen()));
          return;
        case Approval.approved:
          break;
      }
    }
    if (mode == _mode) return;
    setState(() => _mode = mode);
    AuthService.instance.setLastMode(widget.user.id, mode.name).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.user.role == 'admin') return const AdminShell();
    return _mode == AppMode.mentor
        ? MentorShell(key: const ValueKey('mentor'), user: widget.user)
        : StudentShell(key: const ValueKey('student'), user: widget.user);
  }
}