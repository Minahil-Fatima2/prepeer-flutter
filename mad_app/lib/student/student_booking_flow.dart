import '../mentor/mentor_availability.dart' show fmtTime;
import '../data/when.dart';
import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../ui/pp.dart';
import 'student_nav.dart';

/// "Request a session": slot, date, length and a note. Sessions are free.
class BookingRequestScreen extends StatefulWidget {
  final SOffer offer;
  final SSlot? initialSlot;
  const BookingRequestScreen({super.key, required this.offer, this.initialSlot});

  @override
  State<BookingRequestScreen> createState() => _BookingRequestScreenState();
}

class _BookingRequestScreenState extends State<BookingRequestScreen> {
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  late final List<SSlot> _free =
  widget.offer.tutor.slots.where((s) => !s.booked).toList();
  SSlot? _slot;
  late DateTime _date;
  int _hours = 1;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _slot = widget.initialSlot ?? (_free.isEmpty ? null : _free.first);
    _date = _nextDate(_slot);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// Is [x] bookable for slot [s]? Today counts while the slot still lies ahead.
  bool _okDay(DateTime x, SSlot s) {
    final wd = _days.indexOf(s.day) + 1;
    if (x.weekday != wd) return false;
    return !When.sameDay(x, DateTime.now()) || When.upcoming(x, s.from);
  }

  /// First date from today that fits the slot (same day is allowed).
  DateTime _nextDate(SSlot? s) {
    var d = _today();
    if (s == null) return d;
    for (var i = 0; i < 15 && !_okDay(d, s); i++) {
      d = d.add(const Duration(days: 1));
    }
    return d;
  }

  /// Tutors who have not set weekly times can still be asked for any time.
  bool get _anyTime => StudentStore.I.live && _free.isEmpty;
  TimeOfDay _time = const TimeOfDay(hour: 16, minute: 0);

  Future<void> _pickTime() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  Future<void> _pickAnyDate() async {
    final first = _today();
    final d = await showDatePicker(
        context: context,
        initialDate: _date.isBefore(first) ? first : _date,
        firstDate: first,
        lastDate: first.add(const Duration(days: 90)));
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickDate() async {
    if (_anyTime) return _pickAnyDate();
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
        ? SSlot(When.weekday(_date), fmtTime(_time),
            StudentStore.addHours(fmtTime(_time), _hours))
        : _slot;
    if (s == null) {
      ppSnack(context, 'This tutor has no free slot right now.');
      return;
    }
    if (!When.upcoming(_date, s.from)) {
      ppSnack(context, 'That time has already passed. Pick a later time.');
      return;
    }
    final b = StudentStore.I.request(
      tutor: widget.offer.tutor,
      course: widget.offer.course,
      slot: s,
      date: _date,
      hours: _hours,
      note: _note.text.trim(),
    );
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => RequestSentScreen(booking: b)));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.offer.tutor, c = widget.offer.course;
    return PpScreen(
      backTitle: 'Request a session',
      fixedBottom: PrimaryBtn('Send request', onTap: _send),
      children: [
        PpCard(
          child: Row(
            children: [
              PpAvatar(t.initials, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name, style: Pp.t(15.5, w: FontWeight.w700)),
                    Text('${t.name} · ${c.teacher}', style: Pp.t(13, c: Pp.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        t2(_anyTime ? 'Suggest a time' : 'Choose a slot', top: 6, bottom: 10),
        if (_anyTime) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('This tutor has not set weekly times yet, so suggest one.',
                style: Pp.t(13.5, c: Pp.muted)),
          ),
          PpField(
            text: fmtTime(_time),
            readOnly: true,
            onTap: _pickTime,
            suffix: const Icon(Icons.schedule_rounded, size: 18, color: Pp.muted),
          ),
        ] else if (_free.isEmpty)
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
                      _date = _nextDate(s);
                    })),
            ],
          ),
        t2('Date and length', top: 18, bottom: 10),
        Row(
          children: [
            Expanded(
              child: PpField(
                text: '${StudentStore.dayLabel(_date)} ${_date.year}',
                readOnly: true,
                bottom: 0,
                onTap: _pickDate,
                suffix: const Icon(Icons.calendar_today_outlined,
                    size: 18, color: Pp.muted),
              ),
            ),
            const SizedBox(width: 10),
            SPill('1 hr', on: _hours == 1, onTap: () => setState(() => _hours = 1)),
            const SizedBox(width: 8),
            SPill('2 hrs', on: _hours == 2, onTap: () => setState(() => _hours = 2)),
          ],
        ),
        const SizedBox(height: 12),
        PpField(
          label: 'Note to tutor (optional)',
          controller: _note,
          multiline: true,
          height: 96,
          hint: 'Trees and graph traversal',
        ),
        PpCard(
          color: Pp.info,
          child: Text(
            "This session is free. The tutor will accept or decline, and you'll get a notification.",
            style: Pp.t(13.5),
          ),
        ),
      ],
    );
  }
}

/// "Request sent" confirmation.
class RequestSentScreen extends StatelessWidget {
  final SBooking booking;
  const RequestSentScreen({super.key, required this.booking});

  void _home(BuildContext context, int tab) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    studentTab.value = tab;
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      children: [
        PpEmpty(
          icon: Icons.check_rounded,
          title: 'Request sent',
          text:
          '${booking.tutor.name} usually replies within a day. You will get a notification when your request is accepted.',
          button: 'View my bookings',
          onButton: () => _home(context, 2),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: () => _home(context, 0),
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Back to '),
                TextSpan(
                    text: 'Home', style: Pp.t(14, w: FontWeight.w700, c: Pp.blue)),
              ]),
              style: Pp.t(14, c: Pp.muted),
            ),
          ),
        ),
      ],
    );
  }
}