import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/student_data.dart';
import '../data/when.dart';
import '../mentor/mentor_availability.dart' show fmtTime;
import '../ui/pp.dart';
import 'student_chat.dart';
import 'student_course_tutor.dart';
import 'student_nav.dart';
import 'student_session_day.dart';

/// "4:00 PM" + "5:00 PM" -> "4:00 – 5:00 PM"
String timeRange(String a, String b) {
  final am = a.split(' '), bm = b.split(' ');
  return am.last == bm.last ? '${am.first} – $b' : '$a – $b';
}

void joinSession(BuildContext context, SBooking b) {
  final link = b.link;
  if (link == null || link.isEmpty) {
    ppSnack(context, 'The tutor has not added a meeting link yet.');
    return;
  }
  Clipboard.setData(ClipboardData(text: link));
  ppSnack(context, 'Meeting link copied. Paste it in your browser to join.');
}

(String, ChipKind) bookingChip(SBooking b) {
  switch (b.status) {
    case SStatus.accepted:
      if (b.timeProposed) {
        return (b.proposedBy == 'tutor' ? 'New time proposed' : 'Change sent', ChipKind.blue);
      }
      return (b.soon ? 'Starts in 1 h' : 'Accepted', ChipKind.green);
    case SStatus.pending:
      if (b.timeProposed) {
        return (b.proposedBy == 'tutor' ? 'New time proposed' : 'Change sent', ChipKind.blue);
      }
      return ('Pending', ChipKind.yellow);
    case SStatus.completed:
      return ('Completed', ChipKind.grey);
    case SStatus.declined:
      return ('Declined', ChipKind.yellow);
    case SStatus.cancelled:
      return ('Cancelled', ChipKind.grey);
    case SStatus.noShow:
      return ('No-show', ChipKind.grey);
  }
}

// ------------------------------------------------------------------ tab
class StudentBookingsTab extends StatefulWidget {
  final int initial;
  const StudentBookingsTab({super.key, this.initial = 0});

  @override
  State<StudentBookingsTab> createState() => _StudentBookingsTabState();
}

class _StudentBookingsTabState extends State<StudentBookingsTab> {
  late int _seg = widget.initial;

  void _details(SBooking b) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => BookingDetailsScreen(booking: b)));

  Widget _empty() {
    switch (_seg) {
      case 0:
        return PpEmpty(
          top: 50,
          icon: Icons.event_available_outlined,
          title: 'No upcoming sessions',
          text: 'Find a tutor and request a session. Accepted sessions show up here.',
          button: 'Find a tutor',
          onButton: () => studentTab.value = 1,
        );
      case 1:
        return const PpEmpty(
          top: 50,
          icon: Icons.hourglass_empty_rounded,
          title: 'No pending requests',
          text: 'Requests you send wait here until the tutor replies.',
        );
      default:
        return const PpEmpty(
          top: 50,
          icon: Icons.history_rounded,
          title: 'No past sessions yet',
          text: 'Completed, declined and cancelled sessions appear here.',
        );
    }
  }

  Widget _buttons(SBooking b) {
    if (b.status == SStatus.accepted && b.timeProposed && b.proposedBy == 'tutor') {
      return fullW(OutBtn('Review change',
          kind: OutKind.fill,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => ReviewChangeScreen(booking: b)))));
    }
    switch (b.status) {
      case SStatus.accepted:
        return btnRow([
          if (b.soon)
            OutBtn('Join session', kind: OutKind.fill, onTap: () => joinSession(context, b))
          else
            OutBtn('Message',
                kind: OutKind.blue, onTap: () => openChatWith(context, b.tutor, b)),
          if (b.soon)
            OutBtn('Message',
                kind: OutKind.blue, onTap: () => openChatWith(context, b.tutor, b))
          else
            OutBtn('Details', onTap: () => _details(b)),
        ]);
      case SStatus.pending:
        if (b.timeProposed && b.proposedBy == 'tutor') {
          return fullW(OutBtn('Review change',
              kind: OutKind.fill,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => ReviewChangeScreen(booking: b)))));
        }
        return fullW(OutBtn('Cancel request',
            kind: OutKind.red,
            onTap: () => showCancelSheet(context, b, request: true)));
      case SStatus.completed:
        return btnRow([
          OutBtn(b.reviewed ? 'Reviewed' : 'Write a review',
              kind: OutKind.blue,
              opacity: b.reviewed ? .5 : 1,
              onTap: b.reviewed
                  ? null
                  : () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => WriteReviewScreen(booking: b)))),
          OutBtn('Session notes',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => SessionNotesScreen(booking: b)))),
        ]);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _card(SBooking b) {
    final (label, kind) = bookingChip(b);
    final proposed = b.status == SStatus.pending && b.timeProposed;
    final sub = proposed
        ? '${b.tutor.name} · ${b.proposedDate} · ${b.proposedTime}'
        : b.tutorLine;
    final hasButtons = b.status == SStatus.accepted ||
        b.status == SStatus.pending ||
        b.status == SStatus.completed;
    return PpCard(
      onTap: () => _details(b),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(b.course.name, style: Pp.t(15.5, w: FontWeight.w700))),
              const SizedBox(width: 8),
              PpChip(label, kind: kind, fontSize: 12),
            ],
          ),
          const SizedBox(height: 2),
          Text(sub, style: Pp.t(13.5, c: Pp.muted)),
          if (hasButtons) ...[const SizedBox(height: 12), _buttons(b)],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<SBooking>>(
      valueListenable: StudentStore.I.bookings,
      builder: (context, all, _) {
        final s = StudentStore.I;
        final list = _seg == 0 ? s.upcoming : (_seg == 1 ? s.pending : s.past);
        return PpScreen(
          title: 'My bookings',
          children: [
            PpSeg(
              items: const ['Upcoming', 'Pending', 'Past'],
              selected: _seg,
              onChanged: (i) => setState(() => _seg = i),
            ),
            if (list.isEmpty) _empty() else ...list.map(_card),
            if (_seg == 1 && list.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Center(
                  child: Text('Requests expire after 3 days with no reply.',
                      style: Pp.t(13, c: Pp.muted)),
                ),
              ),
          ],
        );
      },
    );
  }
}

// -------------------------------------------------------- booking details
class BookingDetailsScreen extends StatelessWidget {
  final SBooking booking;
  const BookingDetailsScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<SBooking>>(
      valueListenable: StudentStore.I.bookings,
      builder: (context, all, _) {
        final b = booking;
        final (label, kind) = bookingChip(b);
        final accepted = b.status == SStatus.accepted;
        final done = b.status == SStatus.completed;
        return PpScreen(
          backTitle: 'Booking',
          fixedBottom:
          accepted ? PrimaryBtn('Join session', onTap: () => joinSession(context, b)) : null,
          children: [
            PpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(b.course.name,
                              style: Pp.t(19, w: FontWeight.w700, h: 1.2))),
                      const SizedBox(width: 8),
                      PpChip(label, kind: kind, fontSize: 12),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => TutorProfileScreen(tutor: b.tutor))),
                    child: Row(
                      children: [
                        PpAvatar(b.tutor.initials, size: 36),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.tutor.name, style: Pp.t(14.5, w: FontWeight.w600)),
                            Text('Tutor · ${b.tutor.stars}',
                                style: Pp.t(12.5, c: Pp.muted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  InfoRow('Date', '${b.date} ${b.year}'),
                  InfoRow('Time', timeRange(b.time, b.endTime)),
                  InfoRow('Meeting link', b.link ?? 'Not added yet',
                      copyable: (b.link ?? '').isNotEmpty,
                      vColor: b.link == null ? const Color(0xFF9A5A00) : Pp.ink),
                ],
              ),
            ),
            if (accepted || done)
              PpCard(
                child: PpTimeline([
                  ('Requested', b.requested, 'd'),
                  ('Accepted', b.acceptedOn.isEmpty ? '—' : b.acceptedOn, 'd'),
                  ('Session', '${b.date} · ${b.time}', done ? 'd' : 'c'),
                  ('Completed', done ? 'Done' : 'After the session', done ? 'd' : 'n'),
                ]),
              ),
            if (b.status == SStatus.pending)
              PpCard(
                color: Pp.info,
                child: Text(
                    'Waiting for the tutor to reply. Requests expire after 3 days with no reply.',
                    style: Pp.t(13.5)),
              ),
            if (b.status == SStatus.declined)
              PpCard(
                color: Pp.info,
                child: Text('The tutor declined this request. You can pick another slot.',
                    style: Pp.t(13.5)),
              ),
            if (b.status == SStatus.cancelled)
              PpCard(
                color: Pp.info,
                child: Text(
                    'Cancelled${b.cancelReason == null ? '' : ' · ${b.cancelReason}'}.${b.cancelledLate ? ' Marked as late.' : ''}',
                    style: Pp.t(13.5)),
              ),
            if (accepted) ...[
              btnRow([
                OutBtn('Message',
                    kind: OutKind.blue,
                    onTap: () => openChatWith(context, b.tutor, b)),
                OutBtn('Reschedule',
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => RescheduleScreen(booking: b)))),
              ]),
              const SizedBox(height: 14),
              Center(
                child: GestureDetector(
                  onTap: () => showCancelSheet(context, b, onDone: () {
                    Navigator.pop(context);
                    ppSnack(context, 'Session cancelled.');
                  }),
                  child: Text('Cancel session',
                      style: Pp.t(14.5, w: FontWeight.w600, c: Pp.red)),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: GestureDetector(
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => SessionHappenedScreen(booking: b))),
                  child: Text('Session over? Tell us what happened',
                      style: Pp.t(13.5, w: FontWeight.w600, c: Pp.blue)),
                ),
              ),
            ],
            if (b.status == SStatus.pending && !b.timeProposed)
              Center(
                child: GestureDetector(
                  onTap: () => showCancelSheet(context, b, request: true, onDone: () {
                    Navigator.pop(context);
                    ppSnack(context, 'Request cancelled.');
                  }),
                  child: Text('Cancel request',
                      style: Pp.t(14.5, w: FontWeight.w600, c: Pp.red)),
                ),
              ),
            if (accepted && b.timeProposed && b.proposedBy == 'tutor')
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: fullW(OutBtn('Review new time',
                    kind: OutKind.blue,
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => ReviewChangeScreen(booking: b))))),
              ),
            if (b.status == SStatus.pending && b.timeProposed && b.proposedBy == 'tutor')
              fullW(PrimaryBtn('Review change',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => ReviewChangeScreen(booking: b))))),
          ],
        );
      },
    );
  }
}

// -------------------------------------------------------------- reschedule
class RescheduleScreen extends StatefulWidget {
  final SBooking booking;
  const RescheduleScreen({super.key, required this.booking});

  @override
  State<RescheduleScreen> createState() => _RescheduleScreenState();
}

class _RescheduleScreenState extends State<RescheduleScreen> {
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  late final List<SSlot> _free =
  widget.booking.tutor.slots.where((s) => !s.booked).toList();
  SSlot? _slot;
  late DateTime _date;
  final _reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    _slot = _free.isEmpty ? null : _free.first;
    _date = _next(_slot);
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool _okDay(DateTime x, SSlot s) {
    final wd = _days.indexOf(s.day) + 1;
    if (x.weekday != wd) return false;
    return !When.sameDay(x, DateTime.now()) || When.upcoming(x, s.from);
  }

  DateTime _next(SSlot? s) {
    var d = _today();
    if (s == null) return d;
    for (var i = 0; i < 15 && !_okDay(d, s); i++) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  bool get _anyTime => StudentStore.I.live && _free.isEmpty;
  TimeOfDay _time = const TimeOfDay(hour: 16, minute: 0);

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _pickDate() async {
    if (_anyTime) {
      final first = _today();
      final d = await showDatePicker(
          context: context,
          initialDate: _date,
          firstDate: first,
          lastDate: first.add(const Duration(days: 90)));
      if (d != null) setState(() => _date = d);
      return;
    }
    final s = _slot;
    if (s == null) return;
    final first = _today();
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: first,
      lastDate: first.add(const Duration(days: 90)),
      selectableDayPredicate: (x) => _okDay(x, s),
    );
    if (d != null) setState(() => _date = d);
  }

  void _send() {
    final s = _anyTime
        ? SSlot(When.weekday(_date), fmtTime(_time), StudentStore.addHours(fmtTime(_time), 1))
        : _slot;
    if (s == null) {
      ppSnack(context, 'This tutor has no other free slot.');
      return;
    }
    if (!When.upcoming(_date, s.from)) {
      ppSnack(context, 'That time has already passed. Pick a later time.');
      return;
    }
    if (widget.booking.reschedules < 2) {
      widget.booking.changeReason = _reason.text.trim();
    }
    final ok = StudentStore.I
        .proposeChange(widget.booking, StudentStore.dayLabel(_date), s.from, '${_date.year}');
    if (!ok) {
      ppSnack(context, 'You have already used both time changes.');
      return;
    }
    ppSnack(context, 'Reschedule request sent.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return PpScreen(
      backTitle: 'Reschedule',
      fixedBottom: PrimaryBtn('Send reschedule request', onTap: _send),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current time', style: Pp.t(12.5, c: Pp.muted)),
              Text('${b.course.name} · ${b.date} · ${b.time}',
                  style: Pp.t(14.5, w: FontWeight.w600)),
            ],
          ),
        ),
        t2(_anyTime ? 'Suggest a new time' : 'Pick a new slot', top: 6, bottom: 10),
        if (_anyTime)
          PpField(
            text: fmtTime(_time),
            readOnly: true,
            onTap: _pickTime,
            suffix: const Icon(Icons.schedule_rounded, size: 18, color: Pp.muted),
          )
        else if (_free.isEmpty)
          Text('No free slots right now.', style: Pp.t(14, c: Pp.muted))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in _free)
                SPill('${s.day} ${s.short}',
                    on: s == _slot,
                    onTap: () => setState(() {
                      _slot = s;
                      _date = _next(s);
                    })),
            ],
          ),
        t2('New date', top: 18, bottom: 10),
        PpField(
          text: '${StudentStore.dayLabel(_date)} ${_date.year}',
          readOnly: true,
          onTap: _pickDate,
          suffix: const Icon(Icons.calendar_today_outlined, size: 18, color: Pp.muted),
        ),
        PpField(
          label: 'Reason (optional)',
          controller: _reason,
          multiline: true,
          height: 90,
          hint: 'I have a lab on Monday',
        ),
        PpCard(
          color: Pp.info,
          child: Text(
            'Your tutor has to accept the new time. Your original time stays until then. You can reschedule up to 2 times.',
            style: Pp.t(13.5),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ cancel sheet
Future<void> showCancelSheet(BuildContext context, SBooking b,
    {bool request = false, VoidCallback? onDone}) {
  const reasons = ['Schedule clash', 'Found another tutor', 'No longer need it'];
  int sel = 0;
  return showPpSheet<void>(context, (ctx) {
    return StatefulBuilder(
      builder: (ctx, setS) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle(request ? 'Cancel this request?' : 'Cancel this session?'),
          sheetPara(request
              ? 'The tutor will not see this request any more.'
              : 'Pick a reason. Cancelling less than 2 hours before the session is marked as late.'),
          PpRadioList(
              items: reasons, selected: sel, onSelect: (i) => setS(() => sel = i)),
          const SizedBox(height: 6),
          fullW(PrimaryBtn(request ? 'Cancel request' : 'Cancel session',
              color: Pp.red, onTap: () {
                StudentStore.I.cancel(b, reasons[sel]);
                Navigator.pop(ctx);
                onDone?.call();
              })),
          const SizedBox(height: 10),
          fullW(OutBtn(request ? 'Keep request' : 'Keep session',
              height: 52, onTap: () => Navigator.pop(ctx))),
        ],
      ),
    );
  });
}

// ----------------------------------------------------------- review change
class ReviewChangeScreen extends StatelessWidget {
  final SBooking booking;
  const ReviewChangeScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return PpScreen(
      backTitle: 'New time proposed',
      fixedBottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          btnRow([
            OutBtn('Accept new time', kind: OutKind.fill, onTap: () {
              StudentStore.I.acceptChange(b);
              ppSnack(context, 'New time accepted.');
              Navigator.pop(context);
            }),
            OutBtn('Decline', onTap: () {
              StudentStore.I.declineChange(b);
              ppSnack(context, 'Declined. Your original time stays.');
              Navigator.pop(context);
            }),
          ]),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => RescheduleScreen(booking: b))),
            child: Text('Suggest another time',
                style: Pp.t(14, w: FontWeight.w600, c: Pp.blue)),
          ),
        ],
      ),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                      child: Text(b.course.name, style: Pp.t(15.5, w: FontWeight.w700))),
                  const PpChip('Time change', kind: ChipKind.blue, fontSize: 12),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  PpAvatar(b.tutor.initials, size: 36),
                  const SizedBox(width: 10),
                  Text(b.tutor.name, style: Pp.t(14.5, w: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current time', style: Pp.t(12.5, c: Pp.muted)),
              Text('${b.date} · ${b.time}', style: Pp.t(14.5, w: FontWeight.w600)),
              const SizedBox(height: 10),
              Text('Proposed time', style: Pp.t(12.5, c: Pp.muted)),
              Text('${b.proposedDate ?? b.date} · ${b.proposedTime ?? b.time}',
                  style: Pp.t(14.5, w: FontWeight.w600, c: Pp.blue)),
            ],
          ),
        ),
      ],
    );
  }
}