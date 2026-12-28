import '../shared/report_screens.dart';
import 'package:flutter/material.dart';
import '../data/when.dart';
import 'mentor_availability.dart' show fmtTime;

import '../ui/pp.dart';
import 'mentor_chat.dart';
import 'mentor_data.dart';
import 'mentor_requests.dart';
import 'mentor_reviews.dart';

/// A booking card used in the Bookings lists.
class _BookingCard extends StatelessWidget {
  final String course;
  final String line;
  final String chipText;
  final ChipKind chipKind;
  final List<Widget>? buttons;
  final VoidCallback? onTap;
  const _BookingCard({
    required this.course,
    required this.line,
    required this.chipText,
    required this.chipKind,
    this.buttons,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => PpCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(course, style: Pp.t(15, w: FontWeight.w600))),
                PpChip(chipText, kind: chipKind),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(top: 2, bottom: buttons != null ? 12 : 4),
              child: Text(line, style: Pp.t(15, c: Pp.muted)),
            ),
            if (buttons != null) btnRow(buttons!),
          ],
        ),
      );
}

/// 11 · Bookings tab (Upcoming / Pending / Past)
class MentorBookingsTab extends StatefulWidget {
  final int initial;
  const MentorBookingsTab({super.key, this.initial = 0});

  @override
  State<MentorBookingsTab> createState() => _MentorBookingsTabState();
}

class _MentorBookingsTabState extends State<MentorBookingsTab> {
  late int _seg = widget.initial;

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ValueListenableBuilder<List<MBooking>>(
      valueListenable: store.bookings,
      builder: (context, _, _) {
        final cards = <Widget>[];
        if (_seg == 0) {
          for (final b in store.upcoming) {
            cards.add(_BookingCard(
              course: b.course,
              line: b.line,
              chipText: b.awaitingStudent ? 'New time sent' : 'Accepted',
              chipKind: b.awaitingStudent ? ChipKind.blue : ChipKind.green,
              onTap: () => _open(b),
              buttons: [
                OutBtn('Message', kind: OutKind.blue, onTap: () => openChatFor(context, b)),
                b.link == null
                    ? OutBtn('Add link', onTap: () => _open(b))
                    : OutBtn('Details', onTap: () => _open(b)),
              ],
            ));
          }
          if (cards.isEmpty) cards.add(_empty('No upcoming sessions'));
        } else if (_seg == 1) {
          for (final b in store.pendingRequests) {
            cards.add(_BookingCard(
              course: b.course,
              line: b.line,
              chipText: 'New request',
              chipKind: ChipKind.yellow,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => RequestDetailsScreen(booking: b))),
              buttons: [
                OutBtn('Accept', kind: OutKind.fill, onTap: () {
                  if (store.clashFor(b) != null) {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => RequestDetailsScreen(booking: b)));
                  } else {
                    store.accept(b);
                    ppSnack(context, 'Request accepted. Chat is now open.');
                  }
                }),
                OutBtn('Decline', onTap: () => showDeclineSheet(context, b)),
              ],
            ));
          }
          for (final b in store.timeChanges) {
            cards.add(_BookingCard(
              course: b.course,
              line: '${b.student} · ${b.date}',
              chipText: 'Time change asked',
              chipKind: ChipKind.blue,
              buttons: [
                OutBtn('Review change',
                    kind: OutKind.fill,
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => TimeChangeScreen(booking: b)))),
              ],
            ));
          }
          if (cards.isEmpty) {
            cards.add(_empty('No pending requests'));
          } else {
            cards.add(Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Text('Requests expire after 3 days with no reply.',
                    textAlign: TextAlign.center, style: Pp.t(13.5, c: Pp.muted)),
              ),
            ));
          }
        } else {
          for (final b in store.past) {
            switch (b.status) {
              case BStatus.completed:
                cards.add(_BookingCard(
                  course: b.course,
                  line: b.line,
                  chipText: 'Completed',
                  chipKind: ChipKind.grey,
                  buttons: [
                    OutBtn('View review',
                        kind: OutKind.blue,
                        onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const MyReviewsScreen()))),
                    OutBtn('Session notes',
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => MentorSessionNotes(booking: b)))),
                  ],
                ));
              case BStatus.declined:
                cards.add(_BookingCard(
                  course: b.course,
                  line: '${b.student} · ${b.date}',
                  chipText: 'Declined',
                  chipKind: ChipKind.yellow,
                ));
              case BStatus.studentCancelled:
                cards.add(_BookingCard(
                  course: b.course,
                  line: '${b.student} · ${b.date}',
                  chipText: 'Student cancelled',
                  chipKind: ChipKind.grey,
                ));
              case BStatus.noShow:
                cards.add(_BookingCard(
                  course: b.course,
                  line: '${b.student} · ${b.date}',
                  chipText: 'No-show',
                  chipKind: ChipKind.grey,
                ));
              case BStatus.mentorCancelled:
                cards.add(_BookingCard(
                  course: b.course,
                  line: '${b.student} · ${b.date}',
                  chipText: 'You cancelled',
                  chipKind: ChipKind.grey,
                ));
              default:
                break;
            }
          }
          if (cards.isEmpty) cards.add(_empty('No past sessions'));
        }
        return PpScreen(
          title: 'Bookings',
          children: [
            PpSeg(
              items: const ['Upcoming', 'Pending', 'Past'],
              selected: _seg,
              onChanged: (i) => setState(() => _seg = i),
            ),
            ...cards,
          ],
        );
      },
    );
  }

  Widget _empty(String t) => PpEmpty(
        top: 50,
        icon: Icons.event_note_outlined,
        title: t,
        text: switch (_seg) {
          0 => 'Sessions you accept show up here.',
          1 => 'New requests from students wait here for your reply.',
          _ => 'Completed, declined and cancelled sessions appear here.',
        },
      );

  void _open(MBooking b) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => MentorBookingDetails(booking: b)));
}

/// Booking details (Booking)
class MentorBookingDetails extends StatefulWidget {
  final MBooking booking;

  /// Show the "Ended" chip and open the "Did this session happen?" sheet.
  final bool openCompletedSheet;

  /// Open the "Cancel this session?" sheet straight away (used by the gallery).
  final bool openCancelSheet;
  const MentorBookingDetails({
    super.key,
    required this.booking,
    this.openCompletedSheet = false,
    this.openCancelSheet = false,
  });

  @override
  State<MentorBookingDetails> createState() => _MentorBookingDetailsState();
}

class _MentorBookingDetailsState extends State<MentorBookingDetails> {
  MBooking get b => widget.booking;

  @override
  void initState() {
    super.initState();
    if (widget.openCompletedSheet) {
      b.ended = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _completedSheet();
      });
    }
    if (widget.openCancelSheet) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _cancelSheet();
      });
    }
  }

  void _completedSheet() {
    showPpSheet<void>(context, (ctx) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Did this session happen?'),
          sheetPara('Marking it completed lets the student write a review.'),
          fullW(PrimaryBtn('Yes, mark completed', onTap: () {
            b.status = BStatus.completed;
            b.ended = false;
            MentorStore.I.touchBookings();
            Navigator.pop(ctx);
            Navigator.pop(context);
            ppSnack(context, 'Session marked as completed.');
          })),
          const SizedBox(height: 10),
          fullW(OutBtn("Student didn't show up", kind: OutKind.red, height: 52, onTap: () {
            b.status = MentorStore.I.live ? BStatus.noShow : BStatus.completed;
            b.ended = false;
            MentorStore.I.touchBookings();
            Navigator.pop(ctx);
            Navigator.pop(context);
            ppSnack(context, 'No-show reported. Thanks for letting us know.');
          })),
          const SizedBox(height: 10),
          fullW(OutBtn('Not yet', height: 52, onTap: () {
            b.ended = false;
            Navigator.pop(ctx);
            setState(() {});
          })),
        ],
      );
    }).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _cancelSheet() {
    int sel = 0;
    showPpSheet<void>(context, (ctx) {
      return StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sheetTitle('Cancel this session?'),
            sheetPara(
                'The student is notified right away. Cancelling often can lower your rating.'),
            PpRadioList(
              items: const [
                "I'm busy at that time",
                'Something came up',
                'Student asked me to',
              ],
              selected: sel,
              onSelect: (i) => setS(() => sel = i),
            ),
            fullW(PrimaryBtn('Cancel session', color: Pp.red, onTap: () {
              b.status = BStatus.mentorCancelled;
              MentorStore.I.touchBookings();
              Navigator.pop(ctx);
              Navigator.pop(context);
              ppSnack(context, 'Session cancelled. ${b.student} was notified.');
            })),
            const SizedBox(height: 10),
            fullW(OutBtn('Keep session', height: 52, onTap: () => Navigator.pop(ctx))),
          ],
        ),
      );
    });
  }

  Future<void> _reschedule() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 120)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 17, minute: 0));
    if (t == null || !mounted) return;
    const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final mm = t.minute.toString().padLeft(2, '0');
    final date = '${wd[d.weekday - 1]}, ${d.day} ${mo[d.month - 1]}';
    final time = '$h12:$mm ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
    if (MentorStore.I.live) {
      // The student has to agree before the time changes.
      b.proposedDate = date;
      b.proposedYear = '${d.year}';
      b.proposedTime = time;
      b.awaitingStudent = true;
    } else {
      b.date = date;
      b.year = '${d.year}';
      b.time = time;
    }
    b.timeChange = false;
    MentorStore.I.touchBookings();
    setState(() {});
    ppSnack(context, 'New time sent to ${b.student}.');
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<MBooking>>(
        valueListenable: MentorStore.I.bookings,
        builder: (context, _, _) => _details(context),
      );

  Widget _reportLink(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Center(
          child: GestureDetector(
            onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ReportPersonScreen(
                        name: b.student,
                        userId: b.studentId,
                        session: '${b.course} · ${b.date}'))),
            child: Text('Report ${b.student.split(' ').first}',
                style: Pp.t(14, w: FontWeight.w600, c: Pp.muted)),
          ),
        ),
      );

  Widget _details(BuildContext context) {
    final hasLink = b.link != null;
    return PpScreen(
      backTitle: 'Booking',
      fixedBottom: b.status != BStatus.accepted && MentorStore.I.live ? null : PrimaryBtn(
        hasLink ? 'Mark as completed' : 'Add meeting link',
        onTap: () async {
          if (hasLink) {
            setState(() => b.ended = true);
            _completedSheet();
          } else {
            await Navigator.push(
                context, MaterialPageRoute(builder: (_) => MeetingLinkScreen(booking: b)));
            if (mounted) setState(() {});
          }
        },
      ),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                      child: Text(b.course, style: Pp.t(19, w: FontWeight.w700, h: 1.2))),
                  PpChip(
                    b.ended ? 'Ended' : _statusLabel(b.status),
                    kind: b.ended ? ChipKind.yellow : _statusKind(b.status),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  PpAvatar(b.initials, size: 38, font: 14),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.student, style: Pp.t(15, w: FontWeight.w600)),
                      Text('Student · Semester ${b.semester}', style: Pp.t(12.5, c: Pp.muted)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              InfoRow('Date', b.dateLine),
              InfoRow('Time', b.slot.isEmpty ? b.time : b.slot),
              InfoRow('Meeting link', hasLink ? b.link! : 'Not added yet',
                  copyable: hasLink,
                  vColor: hasLink ? null : const Color(0xFF9A5A00)),
            ],
          ),
        ),
        PpCard(
          child: PpTimeline([
            ('Requested', b.requested, 'd'),
            ('Accepted', b.acceptedOn, 'd'),
            ('Session', '${b.date} · ${b.time}', b.status == BStatus.completed ? 'd' : 'c'),
            ('Completed', b.status == BStatus.completed ? 'Done' : 'Mark it after the session',
                b.status == BStatus.completed ? 'd' : 'n'),
          ]),
        ),
        if (b.status == BStatus.accepted || !MentorStore.I.live) ...[
          btnRow([
            OutBtn('Message', kind: OutKind.blue, onTap: () => openChatFor(context, b)),
            OutBtn('Reschedule', onTap: _reschedule),
          ]),
          const SizedBox(height: 14),
          Center(
            child: GestureDetector(
              onTap: _cancelSheet,
              child: Text('Cancel session', style: Pp.t(15, w: FontWeight.w600, c: Pp.red)),
            ),
          ),
        ],
        _reportLink(context),
      ],
    );
  }
}

String _statusLabel(BStatus s) => switch (s) {
      BStatus.accepted => 'Accepted',
      BStatus.completed => 'Completed',
      BStatus.pending => 'Pending',
      BStatus.declined => 'Declined',
      BStatus.studentCancelled => 'Student cancelled',
      BStatus.mentorCancelled => 'You cancelled',
      BStatus.noShow => 'No-show',
    };

ChipKind _statusKind(BStatus s) => switch (s) {
      BStatus.accepted => ChipKind.green,
      BStatus.pending => ChipKind.yellow,
      BStatus.declined => ChipKind.yellow,
      _ => ChipKind.grey,
    };

/// Meeting link
class MeetingLinkScreen extends StatefulWidget {
  final MBooking booking;
  const MeetingLinkScreen({super.key, required this.booking});

  @override
  State<MeetingLinkScreen> createState() => _MeetingLinkScreenState();
}

class _MeetingLinkScreenState extends State<MeetingLinkScreen> {
  late final _c = TextEditingController(text: widget.booking.link ?? '');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return PpScreen(
      backTitle: 'Meeting link',
      fixedBottom: PrimaryBtn('Save link', onTap: () {
        final v = _c.text.trim();
        if (v.isEmpty) {
          ppSnack(context, 'Paste a meeting link first.');
          return;
        }
        b.link = v;
        MentorStore.I.touchBookings();
        Navigator.pop(context);
        ppSnack(context, 'Meeting link saved.');
      }),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(b.course, style: Pp.t(17, w: FontWeight.w600)),
              Text('${b.student} · ${b.date} · ${b.time}', style: Pp.t(15, c: Pp.muted)),
            ],
          ),
        ),
        t2('Link', top: 22),
        PpField(controller: _c, hint: 'https://meet.google.com/…', bottom: 12),
        Text(
          'The student sees this link in Booking details and gets a reminder 1 hour before.',
          style: Pp.t(13.5, c: Pp.muted),
        ),
      ],
    );
  }
}

/// Time change request ("New time proposed")
class TimeChangeScreen extends StatelessWidget {
  final MBooking booking;
  const TimeChangeScreen({super.key, required this.booking});

  Future<void> _suggest(BuildContext context) async {
    if (MentorStore.I.live) {
      final now = DateTime.now();
      final d = await showDatePicker(
          context: context,
          initialDate: now.add(const Duration(days: 1)),
          firstDate: now,
          lastDate: now.add(const Duration(days: 120)));
      if (d == null || !context.mounted) return;
      final t = await showTimePicker(
          context: context, initialTime: const TimeOfDay(hour: 17, minute: 0));
      if (t == null || !context.mounted) return;
      booking.proposedDate = When.label(d);
      booking.proposedYear = '${d.year}';
      booking.proposedTime = fmtTime(t);
      booking.awaitingStudent = true;
      booking.timeChange = false;
      MentorStore.I.touchBookings();
      Navigator.pop(context);
      ppSnack(context, 'Suggestion sent to ${booking.student}.');
      return;
    }
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Suggest another time', style: Pp.t(18, w: FontWeight.w700)),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(hintText: 'e.g. Sun, 22 Nov · 4:00 PM'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send')),
        ],
      ),
    );
    final text = c.text.trim();
    c.dispose();
    if (ok == true && text.isNotEmpty && context.mounted) {
      booking.timeChange = false;
      MentorStore.I.touchBookings();
      Navigator.pop(context);
      ppSnack(context, 'Suggestion sent to ${booking.student}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return PpScreen(
      backTitle: 'New time proposed',
      fixedBottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          btnRow([
            OutBtn('Accept new time', kind: OutKind.fill, height: 56, fontSize: 16, onTap: () {
              b.year = b.proposedYear ?? b.year;
              b.date = b.proposedDate ?? b.date;
              b.time = b.proposedTime ?? b.time;
              b.slot = '';
              b.timeChange = false;
              MentorStore.I.touchBookings();
              Navigator.pop(context);
              ppSnack(context, 'New time accepted.');
            }),
            OutBtn('Decline', height: 56, fontSize: 16, onTap: () {
              b.timeChange = false;
              MentorStore.I.touchBookings();
              Navigator.pop(context);
              ppSnack(context, 'Time change declined.');
            }),
          ]),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => _suggest(context),
            child: Text('Suggest another time',
                style: Pp.t(15, w: FontWeight.w600, c: Pp.blue)),
          ),
        ],
      ),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(b.course, style: Pp.t(15, w: FontWeight.w600)),
                  const PpChip('Time change', kind: ChipKind.blue),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  PpAvatar(b.initials, size: 38, font: 14),
                  const SizedBox(width: 12),
                  Text(b.student, style: Pp.t(15, w: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current time', style: Pp.t(13, c: Pp.muted)),
              Text('${b.date} · ${b.time}', style: Pp.t(15, w: FontWeight.w600)),
              const SizedBox(height: 12),
              Text('Proposed time', style: Pp.t(13, c: Pp.muted)),
              Text('${b.proposedDate} · ${b.proposedTime}',
                  style: Pp.t(15, w: FontWeight.w600, c: Pp.blue)),
            ],
          ),
        ),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reason', style: Pp.t(13, c: Pp.muted)),
              Text(b.changeReason ?? ''),
            ],
          ),
        ),
      ],
    );
  }
}
