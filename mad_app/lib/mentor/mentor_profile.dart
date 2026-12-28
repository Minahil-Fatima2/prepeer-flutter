import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../app_gate.dart';
import '../screens/dashboard_screen.dart';
import '../shared/settings_shared.dart';
import '../services/notification_router.dart';
import '../ui/pp.dart';
import 'mentor_availability.dart';
import 'mentor_data.dart';
import 'mentor_onboarding.dart';
import 'mentor_reviews.dart';
import 'mentor_settings.dart';

String initialsOf(String name) {
  final p = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  if (p.isEmpty) return '?';
  if (p.length == 1) return p.first[0].toUpperCase();
  return (p.first[0] + p.last[0]).toUpperCase();
}

/// Navy profile header ("My Profile", Settings, avatar, name).
class ProfileHeader extends StatelessWidget {
  final String name;
  final String sub;
  final Widget? extra;
  final VoidCallback? onSettings;
  const ProfileHeader({
    super.key,
    required this.name,
    required this.sub,
    this.extra,
    this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, top + 14, 24, 22),
      decoration: const BoxDecoration(
        color: Pp.navy,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('My Profile', style: Pp.t(19, w: FontWeight.w700, c: Colors.white)),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSettings,
                child: Text('Settings', style: Pp.t(14, c: const Color(0xFFD3DDFB))),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              PpAvatar(initialsOf(name), size: 76, font: 26, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Pp.t(24, w: FontWeight.w700, c: Colors.white, h: 1.2)),
                    const SizedBox(height: 2),
                    Text(sub, style: Pp.t(14, c: const Color(0xFFD3DDFB))),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const PpChip('Verified',
                            kind: ChipKind.green,
                            fontSize: 12,
                            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2)),
                        if (extra != null) ...[const SizedBox(width: 8), extra!],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "You are in: Student mode | Mentor mode" card.
class ModeSwitchCard extends StatelessWidget {
  final bool mentor;
  final ValueChanged<bool> onPick;
  const ModeSwitchCard({super.key, required this.mentor, required this.onPick});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: PpCard(
          bottom: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('You are in', style: Pp.t(13, c: Pp.muted)),
              const SizedBox(height: 8),
              PpSeg(
                items: const ['Student mode', 'Mentor mode'],
                selected: mentor ? 1 : 0,
                blueActive: true,
                bottom: 0,
                onChanged: (i) => onPick(i == 1),
              ),
              const SizedBox(height: 8),
              Text(
                mentor
                    ? 'Switch to Student mode to find tutors and book sessions.'
                    : 'Switch to Mentor mode to help juniors. One account, two modes.',
                style: Pp.t(13, c: Pp.muted),
              ),
            ],
          ),
        ),
      );
}

/// 15 · My profile (Mentor)
class MentorProfileTab extends StatelessWidget {
  final AppUser? user;
  const MentorProfileTab({super.key, this.user});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: MentorStore.I.profile,
        builder: (context, _, _) => _profile(context),
      );

  Widget _profile(BuildContext context) {
    final store = MentorStore.I;
    return PpScreen(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      header: ProfileHeader(
        name: store.name,
        sub: '${store.department} · Semester ${store.semester}',
        extra: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_rounded, size: 15, color: Pp.amber),
            const SizedBox(width: 2),
            Text(
                store.reviewCount == 0
                    ? 'New mentor'
                    : '${store.ratingText} · ${store.reviewCount} reviews',
                style: Pp.t(13, w: FontWeight.w600, c: Pp.amber)),
          ],
        ),
        onSettings: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => MentorSettingsScreen(user: user))),
      ),
      children: [
        ModeSwitchCard(
          mentor: true,
          onPick: (m) {
            if (!m) showSwitchToStudentSheet(context, user: user);
          },
        ),
        const SizedBox(height: 12),
        PpCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _row('My reviews', true,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyReviewsScreen()))),
              _row('My courses', true,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyCoursesScreen()))),
              _row('Availability', false,
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AvailabilityScreen()))),
            ],
          ),
        ),
        btnRow([
          OutBtn('Edit profile',
              kind: OutKind.blue,
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const MentorEditProfileScreen()))),
          OutBtn('Blocked users',
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const BlockedUsersScreen()))),
        ]),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: () => showLogoutSheet(context),
            child: Text('Log out', style: Pp.t(15, w: FontWeight.w600, c: Pp.red)),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, bool border, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: border ? const Border(bottom: BorderSide(color: Pp.line)) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: Pp.t(15)),
              Text('›', style: Pp.t(14, c: Pp.muted)),
            ],
          ),
        ),
      );
}

/// Switch to Student mode (confirm sheet)
Future<void> showSwitchToStudentSheet(BuildContext context, {AppUser? user}) {
  return showPpSheet<void>(context, (ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sheetTitle('Switch to Student mode?'),
        sheetPara(
            "You'll go back to Home, Search and your bookings. Your tutor requests stay safe, and you can switch back any time."),
        fullW(PrimaryBtn('Switch to Student mode', onTap: () {
          Navigator.pop(ctx);
          if (ModeGate.switchTo(context, AppMode.student)) return;
          if (user == null) {
            ppSnack(context, 'Demo mode: no student account is connected.');
            return;
          }
          final student = AppUser(
            id: user.id,
            name: user.name,
            email: user.email,
            role: 'student',
            isVerified: user.isVerified,
          );
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => DashboardScreen(user: student)),
            (_) => false,
          );
        })),
        const SizedBox(height: 10),
        fullW(OutBtn('Cancel', height: 52, onTap: () => Navigator.pop(ctx))),
      ],
    );
  });
}

/// My courses
class MyCoursesScreen extends StatelessWidget {
  const MyCoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ValueListenableBuilder<List<MCourse>>(
      valueListenable: store.courses,
      builder: (context, list, _) => PpScreen(
        backTitle: 'My courses',
        fixedBottom: PrimaryBtn('+ Add course',
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AddCourseScreen(firstCourse: false)))),
        children: [
          if (list.isEmpty)
            const PpEmpty(
              top: 50,
              icon: Icons.menu_book_outlined,
              title: 'No courses yet',
              text: 'Add a course you passed. It goes live after the admin approves it.',
            ),
          for (final c in list)
            PpCard(
              bottom: 8,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => EditCourseScreen(course: c))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(c.name,
                        overflow: TextOverflow.ellipsis,
                        style: Pp.t(14, w: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  PpChip(
                    c.inReview ? 'In review' : (c.active ? 'Active' : 'Inactive'),
                    kind: c.inReview
                        ? ChipKind.yellow
                        : (c.active ? ChipKind.green : ChipKind.grey),
                    fontSize: 12,
                  ),
                ],
              ),
            ),
          if (list.isNotEmpty) Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text('Tap a course to edit it or turn it off.',
                style: Pp.t(13, c: Pp.muted)),
          ),
        ],
      ),
    );
  }
}

/// Edit course
class EditCourseScreen extends StatefulWidget {
  final MCourse course;
  const EditCourseScreen({super.key, required this.course});

  @override
  State<EditCourseScreen> createState() => _EditCourseScreenState();
}

class _EditCourseScreenState extends State<EditCourseScreen> {
  late final _name = TextEditingController(text: widget.course.name);
  late final _teacher = TextEditingController(text: widget.course.teacher);
  late bool _active = widget.course.active;

  @override
  void dispose() {
    _name.dispose();
    _teacher.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete this course?', style: Pp.t(18, w: FontWeight.w700)),
        content: Text('Students will no longer find it.', style: Pp.t(14.5, c: Pp.muted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true && mounted) {
      final store = MentorStore.I;
      store.courses.value =
          store.courses.value.where((c) => c != widget.course).toList();
      Navigator.pop(context);
      ppSnack(context, 'Course deleted.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Edit course',
      fixedBottom: PrimaryBtn('Save changes', onTap: () {
        if (_name.text.trim().isEmpty) {
          ppSnack(context, 'Course name can\'t be empty.');
          return;
        }
        final c = widget.course;
        c.name = _name.text.trim();
        c.teacher = _teacher.text.trim();
        c.active = _active;
        MentorStore.I.touchCourses();
        Navigator.pop(context);
        ppSnack(context, 'Course updated.');
      }),
      children: [
        PpField(label: 'Course name', controller: _name),
        PpField(label: 'Teacher', controller: _teacher),
        PpCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Active', style: Pp.t(15, w: FontWeight.w600)),
                    Text('Students can find and book this course',
                        style: Pp.t(12.5, c: Pp.muted)),
                  ],
                ),
              ),
              PpToggle(on: _active, onChanged: (v) => setState(() => _active = v)),
            ],
          ),
        ),
        Center(
          child: GestureDetector(
            onTap: _delete,
            child: Text('Delete course', style: Pp.t(15, w: FontWeight.w600, c: Pp.red)),
          ),
        ),
      ],
    );
  }
}

/// Notifications (list)
class MentorNotificationsScreen extends StatelessWidget {
  const MentorNotificationsScreen({super.key});

  Widget _item(MNotification n) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          n.unread = false;
          MentorStore.I.notifications.value =
              List<MNotification>.from(MentorStore.I.notifications.value);
          if (n.id.isNotEmpty) {
            NotificationRouter.open(
                {'role': 'mentor', 'type': NotificationRouter.typeForId(n.id)});
          }
        },
        child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Pp.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 6, right: 10),
              decoration: BoxDecoration(
                  color: n.unread ? Pp.blue : Colors.transparent, shape: BoxShape.circle),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.title, style: Pp.t(14.5, w: FontWeight.w600)),
                  Text(n.sub, style: Pp.t(13, c: Pp.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(n.time, style: Pp.t(12, c: Pp.muted)),
          ],
        ),
      ));

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ValueListenableBuilder<List<MNotification>>(
      valueListenable: store.notifications,
      builder: (context, list, _) => PpScreen(
        backTitle: 'Notifications',
        backBottom: 10,
        children: [
          if (list.isEmpty)
            const PpEmpty(
              top: 50,
              icon: Icons.notifications_none_rounded,
              title: 'No notifications yet',
              text: 'New requests and reviews show up here.',
            ),
          if (list.isNotEmpty) Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Today', style: Pp.t(15, w: FontWeight.w700)),
                GestureDetector(
                  onTap: () {
                    for (final n in list) {
                      n.unread = false;
                    }
                    store.notifications.value = List<MNotification>.from(list);
                  },
                  child: Text('Mark all read',
                      style: Pp.t(13.5, w: FontWeight.w600, c: Pp.blue)),
                ),
              ],
            ),
          ),
          for (final n in list.where((e) => e.group == 'Today')) _item(n),
          if (list.isNotEmpty) Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text('Earlier', style: Pp.t(13, w: FontWeight.w600, c: Pp.muted)),
          ),
          for (final n in list.where((e) => e.group == 'Earlier')) _item(n),
        ],
      ),
    );
  }
}
