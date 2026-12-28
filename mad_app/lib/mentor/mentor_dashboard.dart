import 'mentor_profile.dart' show MentorNotificationsScreen;
import '../shared/home_header.dart';
import '../shared/report_screens.dart';
import 'package:flutter/material.dart';

import '../ui/pp.dart';
import 'mentor_profile.dart' show MyCoursesScreen;
import 'mentor_settings.dart' show MentorEditProfileScreen;
import 'mentor_availability.dart';
import 'mentor_bookings.dart';
import 'mentor_data.dart';
import 'mentor_onboarding.dart';
import 'mentor_requests.dart';

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Pp.line),
            boxShadow: const [
              BoxShadow(
                  color: Color.fromRGBO(30, 50, 100, .04),
                  blurRadius: 3,
                  offset: Offset(0, 1)),
            ],
          ),
          child: Column(
            children: [
              Text(value, style: Pp.t(22, w: FontWeight.w700, h: 1.2)),
              const SizedBox(height: 2),
              // Same label area in every box so the three stay equal.
              SizedBox(
                height: 36,
                child: Center(
                  child: Text(label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: Pp.t(12, c: Pp.muted, h: 1.2)),
                ),
              ),
            ],
          ),
        ),
      );
}

Widget statsRow(String a, String al, String b, String bl, String c, String cl) => Row(
      children: [
        _Stat(a, al),
        const SizedBox(width: 12),
        _Stat(b, bl),
        const SizedBox(width: 12),
        _Stat(c, cl),
      ],
    );

/// The Dashboard tab. Shows the "new mentor" version until availability is set.
class MentorDashboardTab extends StatelessWidget {
  const MentorDashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ListenableBuilder(
      listenable: Listenable.merge(
          [store.slots, store.bookings, store.courses, store.profile, store.notifications]),
      builder: (context, _) {
        final fresh = store.live
            ? store.bookings.value.isEmpty &&
                (store.slots.value.isEmpty ||
                    store.bio.isEmpty ||
                    !store.courses.value.any((c) => c.active && !c.inReview))
            : store.slots.value.isEmpty;
        // Not const: the numbers inside have to refresh.
        return fresh ? MentorDashboardNew() : MentorDashboard();
      },
    );
  }
}

Widget _bell(BuildContext context, MentorStore store) => HomeBell(
      unread: store.notifications.value.any((n) => n.unread),
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const MentorNotificationsScreen())),
    );

/// 16 · Tutor dashboard
class MentorDashboard extends StatelessWidget {
  const MentorDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ValueListenableBuilder<List<MBooking>>(
      valueListenable: store.bookings,
      builder: (context, _, _) {
        final pending = store.pendingRequests;
        final next = store.upcoming.isEmpty ? null : store.upcoming.first;
        return PpScreen(
          header: HomeHeader(
            name: store.name,
            subtitle: 'Tutor dashboard',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AddCourseScreen(firstCourse: false))),
                  child: Text('+ Add course',
                      style: Pp.t(14, w: FontWeight.w700, c: Colors.white)),
                ),
                const SizedBox(width: 14),
                _bell(context, store),
              ],
            ),
          ),
          children: [
            const SizedBox(height: 6),
            const AccountNotice(),
            statsRow('${store.sessionsTaught}', 'Sessions taught', store.ratingText, 'Rating',
                '${pending.length}',
                pending.length == 1 ? 'New request' : 'New requests'),
            const SizedBox(height: 6),
            t2('Incoming requests'),
            if (pending.isEmpty)
              PpCard(
                child: Text('No new requests', style: Pp.t(15, c: Pp.muted)),
              ),
            for (final b in pending)
              PpCard(
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => RequestDetailsScreen(booking: b))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        PpAvatar(b.initials),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(b.student, style: Pp.t(17, w: FontWeight.w600)),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text('${b.course} · ${b.date} · ${b.time}',
                                    style: Pp.t(13, c: Pp.muted)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    btnRow([
                      OutBtn('Accept', kind: OutKind.fill, onTap: () {
                        final clash = store.clashFor(b);
                        if (clash != null) {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => RequestDetailsScreen(booking: b)));
                        } else {
                          store.accept(b);
                          ppSnack(context, 'Request accepted. Chat is now open.');
                        }
                      }),
                      OutBtn('Decline', onTap: () => showDeclineSheet(context, b)),
                    ]),
                  ],
                ),
              ),
            t2('Upcoming sessions', top: 6),
            if (next == null)
              PpCard(child: Text('No upcoming sessions', style: Pp.t(15, c: Pp.muted)))
            else
              PpCard(
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => MentorBookingDetails(booking: next))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${next.course} · ${next.date}',
                        style: Pp.t(15, w: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('${next.student} · ${next.time}', style: Pp.t(13, c: Pp.muted)),
                    const SizedBox(height: 6),
                    Text(
                      next.link == null
                          ? 'No meeting link yet — tap to add one.'
                          : next.link!,
                      style: Pp.t(13.5, c: Pp.blue),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Dashboard (new mentor): a checklist that ticks itself off.
class MentorDashboardNew extends StatelessWidget {
  const MentorDashboardNew({super.key});

  Widget _item(BuildContext context, String title, String sub, bool done, Widget screen) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
          child: Row(children: [
            done ? const _Done() : const PpRadioDot(on: false, offBorder: Pp.blue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Pp.t(15, w: FontWeight.w600)),
                  Text(sub, style: Pp.t(12.5, c: Pp.muted)),
                ],
              ),
            ),
            Text('›', style: Pp.t(16, c: Pp.muted)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    final live = store.live;
    final hasCourse = store.courses.value.any((c) => c.active && !c.inReview);
    return PpScreen(
      header: HomeHeader(
        name: store.name,
        subtitle: 'Tutor dashboard',
        trailing: _bell(context, store),
      ),
      children: [
        const SizedBox(height: 6),
        const AccountNotice(),
        statsRow('0', 'Sessions taught', '–', 'Rating', '0', 'New requests'),
        const SizedBox(height: 10),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(live ? 'Get ready to teach, ${store.name.split(' ').first}' : 'Get ready to teach',
                  style: Pp.t(16, w: FontWeight.w600)),
              const SizedBox(height: 12),
              const Row(children: [_Done(), SizedBox(width: 12), Text('Approved')]),
              _item(context, 'Add your availability',
                  live ? 'So students can pick a time' : 'Students book from these slots',
                  live && store.slots.value.isNotEmpty, const AvailabilityScreen()),
              _item(context, 'Complete your profile', 'Add a short bio',
                  live && store.bio.isNotEmpty, const MentorEditProfileScreen()),
              if (live)
                _item(context, 'Offer a course', 'Needs one approved, active course', hasCourse,
                    const MyCoursesScreen()),
            ],
          ),
        ),
        if (live && hasCourse)
          const PpEmpty(
            icon: Icons.check_rounded,
            title: 'You are visible to students',
            text: 'When a student requests a session, it will appear here.',
          )
        else
          const PpEmpty(
            icon: Icons.menu_rounded,
            title: 'No requests yet',
            text: 'When a student requests a session, it will appear here.',
          ),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done();
  @override
  Widget build(BuildContext context) => Container(
        width: 26,
        height: 26,
        decoration: const BoxDecoration(color: Pp.green, shape: BoxShape.circle),
        child: const Icon(Icons.check, size: 16, color: Colors.white),
      );
}
