import 'package:flutter/material.dart';

import '../app_gate.dart';
import '../data/student_data.dart';
import '../auth/auth_service.dart';
import '../mentor/mentor_data.dart';
import '../mentor/mentor_onboarding.dart';
import '../mentor/mentor_profile.dart' show ProfileHeader, ModeSwitchCard;
import '../shared/settings_shared.dart' show showLogoutSheet;
import '../ui/pp.dart';
import 'student_settings.dart';

class StudentProfileTab extends StatelessWidget {
  final AppUser user;
  const StudentProfileTab({super.key, required this.user});

  Widget _stat(String n, String label) => Expanded(
    child: PpCard(
      bottom: 0,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Text(n, style: Pp.t(26, w: FontWeight.w700, h: 1.1)),
          const SizedBox(height: 2),
          Text(label, style: Pp.t(12.5, c: Pp.muted)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: studentProfileTick,
      builder: (context, tick, _) => ValueListenableBuilder<List<SBooking>>(
        valueListenable: StudentStore.I.bookings,
        builder: (context, all, _) {
          final s = StudentStore.I;
          final booked = all
              .where((b) => b.status == SStatus.accepted || b.status == SStatus.pending)
              .length;
          final done = all.where((b) => b.status == SStatus.completed).length;
          final reviews = all.where((b) => b.reviewed).length;
          return PpScreen(
            header: ProfileHeader(
              name: s.name,
              sub: '${s.dept} · Semester ${s.semester}',
              onSettings: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => StudentSettingsScreen(user: user))),
            ),
            children: [
              ModeSwitchCard(
                mentor: false,
                onPick: (m) {
                  if (m) showSwitchToMentorSheet(context);
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _stat('$booked', 'Booked'),
                  const SizedBox(width: 10),
                  _stat('$done', 'Completed'),
                  const SizedBox(width: 10),
                  _stat('$reviews', 'Reviews'),
                ],
              ),
              const SizedBox(height: 12),
              btnRow([
                OutBtn('Edit profile',
                    kind: OutKind.blue,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => StudentEditProfileScreen(user: user)))),
                OutBtn('Blocked users',
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const StudentBlockedScreen()))),
              ]),
              const SizedBox(height: 18),
              Center(
                child: GestureDetector(
                  onTap: () => showLogoutSheet(context),
                  child: Text('Log out',
                      style: Pp.t(15, w: FontWeight.w600, c: Pp.red)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// "Switch to Mentor mode?" sheet.
Future<void> showSwitchToMentorSheet(BuildContext context) {
  return showPpSheet<void>(context, (ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sheetTitle('Switch to Mentor mode?'),
        sheetPara(
            "You'll see your Tutor dashboard and requests. Your student bookings and chats stay safe, and you can switch back any time."),
        fullW(PrimaryBtn('Switch to Mentor mode', onTap: () {
          Navigator.pop(ctx);
          if (MentorStore.I.approval.value == Approval.none) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const BecomeMentorScreen()));
          } else {
            ModeGate.switchTo(context, AppMode.mentor);
          }
        })),
        const SizedBox(height: 10),
        fullW(OutBtn('Cancel', height: 52, onTap: () => Navigator.pop(ctx))),
      ],
    );
  });
}

/// "Become a mentor" intro, then the Add course form.
class BecomeMentorScreen extends StatelessWidget {
  const BecomeMentorScreen({super.key});

  Widget _step(String n, String title, String sub) => PpCard(
    bottom: 10,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
              color: Color(0xFFE8ECF8), shape: BoxShape.circle),
          child: Text(n, style: Pp.t(14, w: FontWeight.w700, c: Pp.navy, h: 1)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Pp.t(14.5, w: FontWeight.w700)),
              Text(sub, style: Pp.t(12.5, c: Pp.muted)),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Become a mentor',
      fixedBottom: PrimaryBtn(
        'Add my first course',
        onTap: () => Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const AddCourseScreen())),
      ),
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: Pp.navy, borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Share what you passed',
                  style: Pp.t(22, w: FontWeight.w700, c: Colors.white, h: 1.2)),
              const SizedBox(height: 6),
              Text('Help juniors with the courses you already cleared.',
                  style: Pp.t(14, c: const Color(0xFFD3DDFB))),
            ],
          ),
        ),
        _step('1', 'Add a course and your grade', 'Only courses you passed'),
        _step('2', 'Upload transcript proof', 'So students can trust you'),
        _step('3', 'Wait for approval',
            'Usually 1 to 2 days. Keep using Student mode meanwhile.'),
      ],
    );
  }
}