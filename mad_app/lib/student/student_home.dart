import '../shared/home_header.dart';
import '../shared/report_screens.dart';
import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../services/notification_router.dart';
import '../ui/pp.dart';
import 'student_course_tutor.dart';
import 'student_nav.dart';
import 'student_profile.dart' show showSwitchToMentorSheet;

/// Student Home tab ("Find a senior").
class StudentHomeTab extends StatefulWidget {
  const StudentHomeTab({super.key});

  @override
  State<StudentHomeTab> createState() => _StudentHomeTabState();
}

class _StudentHomeTabState extends State<StudentHomeTab> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  void _go(String v) {
    studentSearchQuery.value = v.trim();
    _q.clear();
    studentTab.value = 1;
  }

  void _tonight() {
    studentFilters.value = SFilters(tonight: true);
    studentSearchQuery.value = '';
    studentTab.value = 1;
  }

  void _openCourse(SCourseInfo c) {
    final offers = StudentStore.I.search(c.name);
    if (offers.isEmpty) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => CourseDetailScreen(offer: offers.first)));
  }

  void _openTutor(STutor t) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => TutorProfileScreen(tutor: t)));

  Widget _bell(bool unread) => GestureDetector(
    onTap: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => const NotificationsScreen())),
    child: Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Pp.line),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Icons.notifications_none_rounded, size: 24, color: Pp.ink),
          if (unread)
            Positioned(
              top: 11,
              right: 12,
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                    color: Pp.amber, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _searchBox() => Container(
    height: 52,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: Pp.line),
    ),
    child: Row(
      children: [
        const Icon(Icons.search_rounded, size: 20, color: Pp.muted),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _q,
            textInputAction: TextInputAction.search,
            onSubmitted: _go,
            style: Pp.t(15),
            cursorColor: Pp.blue,
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: 'Course or teacher',
              hintStyle: Pp.t(15, c: Pp.muted),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _tonightBanner() {
    const ink = Color(0xFF1A1200);
    return GestureDetector(
      onTap: _tonight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Pp.amber,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text('Last-minute prep · Tonight',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Pp.t(14, w: FontWeight.w700, c: ink)),
            ),
            const SizedBox(width: 8),
            Text("See who's free ›", style: Pp.t(12.5, w: FontWeight.w600, c: ink)),
          ],
        ),
      ),
    );
  }

  Widget _courseCard(SCourseInfo c) => GestureDetector(
    onTap: () => _openCourse(c),
    child: Container(
      width: 170,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Pp.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PpChip('${c.tutors} ${c.tutors == 1 ? 'tutor' : 'tutors'}',
              kind: ChipKind.blue, fontSize: 12),
          const SizedBox(height: 8),
          Text(c.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Pp.t(17, w: FontWeight.w700)),
          Text(c.teacher,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Pp.t(13, c: Pp.muted)),
          const Spacer(),
          Text('${c.rating == 0 ? 'New' : '★ ${c.rating}'} · ${c.tutors} ${c.tutors == 1 ? 'tutor' : 'tutors'}',
              style: Pp.t(13, w: FontWeight.w600)),
        ],
      ),
    ),
  );

  Widget _tutorCard(STutor t) {
    final c = t.courses.first;
    return PpCard(
      onTap: () => _openTutor(t),
      bottom: 10,
      child: Row(
        children: [
          PpAvatar(t.initials, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.name, style: Pp.t(16, w: FontWeight.w700)),
                Text('${c.name} · Grade ${c.grade}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Pp.t(13, c: Pp.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PpChip(t.verified ? 'Verified' : 'Unverified',
              kind: t.verified ? ChipKind.green : ChipKind.grey, fontSize: 12),
        ],
      ),
    );
  }

  Widget _step(String n, String title, String sub) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Color(0xFFE8ECF8), shape: BoxShape.circle),
          child: Text(n, style: Pp.t(13.5, w: FontWeight.w700, c: Pp.navy, h: 1)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Pp.t(14.5, w: FontWeight.w600)),
              Text(sub, style: Pp.t(12.5, c: Pp.muted)),
            ],
          ),
        ),
      ],
    ),
  );

  /// First-time guide, shown until the student sends a first request.
  Widget _welcome(StudentStore store) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: PpCard(
      bottom: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Get started', style: Pp.t(18, w: FontWeight.w700)),
          Text('Your first session is three steps away.', style: Pp.t(13.5, c: Pp.muted)),
          _step('1', 'Find a tutor', 'Search by course or teacher'),
          _step('2', 'Send a request', 'Pick a free slot. Sessions are free'),
          _step('3', 'Chat', 'Opens as soon as the tutor accepts'),
        ],
      ),
    ),
  );

  Widget _noTutors(BuildContext context) => PpEmpty(
    top: 34,
    icon: Icons.school_outlined,
    title: 'No mentors yet',
    text: 'Mentors appear here once the admin approves them. Passed a course? You can help juniors too.',
    button: 'Become a mentor',
    onButton: () => showSwitchToMentorSheet(context),
  );

  @override
  Widget build(BuildContext context) {
    final store = StudentStore.I;
    return ListenableBuilder(
      listenable: Listenable.merge([store.catalog, store.bookings]),
      builder: (context, _) => _content(context, store),
    );
  }

  Widget _content(BuildContext context, StudentStore store) {
    return ValueListenableBuilder<List<SNote>>(
      valueListenable: store.notifications,
      builder: (context, notes, _) => ValueListenableBuilder<List<String>>(
        valueListenable: store.blocked,
        builder: (context, blocked, _) {
          final courses = store.popularCourses;
          final tutors = store.topTutors;
          return PpScreen(
            header: HomeHeader(
              name: store.name,
              subtitle: 'Find a senior',
              trailing: _bell(notes.any((n) => n.unread)),
            ),
            children: [
              const SizedBox(height: 6),
              const AccountNotice(),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text('Browse courses from verified peers at your university.',
                    style: Pp.t(14.5, c: Pp.muted)),
              ),
              _searchBox(),
              const SizedBox(height: 12),
              _tonightBanner(),
              const SizedBox(height: 12),
              if (store.live && store.bookings.value.isEmpty) _welcome(store),
              if (store.live && tutors.isEmpty) _noTutors(context),
              if (courses.isNotEmpty) ...[
                t2('Popular courses'),
                SizedBox(
                  height: 138,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: courses.length,
                    separatorBuilder: (_, i) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => _courseCard(courses[i]),
                  ),
                ),
              ],
              if (tutors.isNotEmpty) ...[
                t2(store.live ? 'Tutors' : 'Top-rated tutors'),
                ...tutors.map(_tutorCard),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Notifications (from the bell on Home).
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Widget _item(SNote n) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {
      n.unread = false;
      StudentStore.I.touchNotes();
      if (n.id.isNotEmpty) {
        NotificationRouter.open({'role': 'student', 'type': NotificationRouter.typeForId(n.id)});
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
          SizedBox(
            width: 18,
            child: n.unread
                ? Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                    color: Pp.blue, shape: BoxShape.circle),
              ),
            )
                : null,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.title, style: Pp.t(14.5, w: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(n.sub, style: Pp.t(13, c: Pp.muted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(n.time, style: Pp.t(12.5, c: Pp.muted)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Notifications',
      children: [
        ValueListenableBuilder<List<SNote>>(
          valueListenable: StudentStore.I.notifications,
          builder: (context, notes, _) {
            if (notes.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                    child: Text('No notifications yet.', style: Pp.t(15, c: Pp.muted))),
              );
            }
            final groups = <String>[];
            for (final n in notes) {
              if (!groups.contains(n.group)) groups.add(n.group);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var g = 0; g < groups.length; g++) ...[
                  Padding(
                    padding: EdgeInsets.only(top: g == 0 ? 0 : 18, bottom: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(groups[g], style: Pp.t(13.5, w: FontWeight.w700, c: Pp.muted)),
                        if (g == 0)
                          GestureDetector(
                            onTap: StudentStore.I.markAllRead,
                            child: Text('Mark all read',
                                style: Pp.t(13.5, w: FontWeight.w600, c: Pp.blue)),
                          ),
                      ],
                    ),
                  ),
                  ...notes.where((n) => n.group == groups[g]).map(_item),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}