import 'package:flutter/material.dart';

import '../ui/pp.dart';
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
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: Pp.t(12.5, c: Pp.muted, h: 1.2)),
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
    return ValueListenableBuilder<List<MSlot>>(
      valueListenable: store.slots,
      builder: (context, slots, _) => slots.isEmpty
          ? const MentorDashboardNew()
          : const MentorDashboard(),
    );
  }
}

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
          title: 'Tutor dashboard',
          titleTrailing: GestureDetector(
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AddCourseScreen(firstCourse: false))),
            child: Text('+ Add course', style: Pp.t(14, w: FontWeight.w700, c: Pp.blue)),
          ),
          children: [
            const SizedBox(height: 0),
            statsRow('18', 'Sessions taught', '4.9', 'Rating', '${pending.length}',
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

/// Dashboard (new mentor)
class MentorDashboardNew extends StatelessWidget {
  const MentorDashboardNew({super.key});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      title: 'Tutor dashboard',
      children: [
        statsRow('0', 'Sessions taught', '–', 'Rating', '0', 'New requests'),
        const SizedBox(height: 10),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Get ready to teach', style: Pp.t(16, w: FontWeight.w600)),
              const SizedBox(height: 12),
              Row(children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration:
                      const BoxDecoration(color: Pp.green, shape: BoxShape.circle),
                  child: const Icon(Icons.check, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Text('Approved'),
              ]),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AvailabilityScreen())),
                child: Row(children: [
                  const PpRadioDot(on: false, offBorder: Pp.blue),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Add your availability', style: Pp.t(15, w: FontWeight.w600)),
                      Text('Students book from these slots', style: Pp.t(12.5, c: Pp.muted)),
                    ],
                  ),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                const PpRadioDot(on: false),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Complete your profile', style: Pp.t(15, w: FontWeight.w600)),
                    Text('Add a short bio', style: Pp.t(12.5, c: Pp.muted)),
                  ],
                ),
              ]),
            ],
          ),
        ),
        const PpEmpty(
          icon: Icons.menu_rounded,
          title: 'No requests yet',
          text: 'When a student requests a session, it will appear here.',
        ),
      ],
    );
  }
}
