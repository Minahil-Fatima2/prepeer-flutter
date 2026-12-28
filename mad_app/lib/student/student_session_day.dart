import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../shared/chat_attachment.dart';
import '../ui/pp.dart';

/// "Did your session happen?"
class SessionHappenedScreen extends StatelessWidget {
  final SBooking booking;
  const SessionHappenedScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return PpScreen(
      children: [
        const SizedBox(height: 86),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
                color: Color(0xFFE8ECF8), shape: BoxShape.circle),
            child: Center(
                child: Text('?',
                    style: Pp.t(36, w: FontWeight.w600, c: Pp.blue, h: 1))),
          ),
        ),
        const SizedBox(height: 18),
        Center(
            child: Text('Did your session happen?',
                style: Pp.t(22, w: FontWeight.w700))),
        const SizedBox(height: 8),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              '${b.course.name} with ${b.tutor.name}, ${b.date} · ${b.time}. Your answer helps keep PrePeer reliable.',
              textAlign: TextAlign.center,
              style: Pp.t(15, c: Pp.muted, h: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: SizedBox(
            width: 240,
            child: PrimaryBtn('Yes, it happened', height: 50, onTap: () {
              StudentStore.I.markHappened(b);
              ppSnack(context, 'Marked as completed. You can now write a review.');
              Navigator.pop(context);
            }),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            width: 240,
            child: OutBtn("Tutor didn't show up", kind: OutKind.red, onTap: () {
              StudentStore.I.reportNoShow(b);
              ppSnack(context, 'Thanks. We will look into it.');
              Navigator.pop(context);
            }),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'Still ongoing? '),
                TextSpan(
                    text: 'Ask me later',
                    style: Pp.t(13.5, w: FontWeight.w700, c: Pp.blue)),
              ]),
              style: Pp.t(13.5, c: Pp.muted),
            ),
          ),
        ),
      ],
    );
  }
}

/// Session notes (shared by the tutor, plus private notes).
class SessionNotesScreen extends StatefulWidget {
  final SBooking booking;
  const SessionNotesScreen({super.key, required this.booking});

  @override
  State<SessionNotesScreen> createState() => _SessionNotesScreenState();
}

class _SessionNotesScreenState extends State<SessionNotesScreen> {
  late final _mine = TextEditingController(text: widget.booking.myNotes);

  @override
  void dispose() {
    _mine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return PpScreen(
      backTitle: 'Session notes',
      fixedBottom: PrimaryBtn('Save notes', onTap: () {
        b.myNotes = _mine.text.trim();
        StudentStore.I.touchBookings();
        Navigator.pop(context);
        ppSnack(context, 'Notes saved.');
      }),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(b.course.name, style: Pp.t(15, w: FontWeight.w600)),
              Text('${b.tutor.name} · ${b.date}', style: Pp.t(13, c: Pp.muted)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
          child: Text('FROM YOUR TUTOR',
              style: Pp.t(12.5, w: FontWeight.w600, c: Pp.muted, ls: .6)),
        ),
        PpCard(
          child: b.tutorNotes.isEmpty
              ? Text('Your tutor has not shared notes yet.',
              style: Pp.t(14, c: Pp.muted))
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final n in b.tutorNotes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('• $n', style: Pp.t(14.5)),
                ),
            ],
          ),
        ),
        if (b.noteFiles.isNotEmpty) NoteFileList(files: b.noteFiles),
        if (b.file != null)
          PpCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.file!, style: Pp.t(15, w: FontWeight.w600)),
                    Text('Shared by ${b.tutor.name}', style: Pp.t(12.5, c: Pp.muted)),
                  ],
                ),
                GestureDetector(
                  onTap: () => ppSnack(context, 'Opening ${b.file}…'),
                  child: Text('Open',
                      style: Pp.t(15, w: FontWeight.w600, c: Pp.blue)),
                ),
              ],
            ),
          ),
        PpField(
          label: 'My own notes (private)',
          controller: _mine,
          multiline: true,
          height: 90,
          hint: 'Write your own notes here',
        ),
      ],
    );
  }
}

/// Write a review (only completed sessions, one per session).
class WriteReviewScreen extends StatefulWidget {
  final SBooking booking;
  const WriteReviewScreen({super.key, required this.booking});

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  int _stars = 0;
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (_stars == 0) {
      ppSnack(context, 'Tap a star to rate first.');
      return;
    }
    if (_text.text.length > 1000) {
      ppSnack(context, 'Keep your review under 1000 characters.');
      return;
    }
    StudentStore.I.review(widget.booking, _stars, _text.text.trim());
    ppSnack(context, 'Thanks for your review.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.booking.tutor;
    return PpScreen(
      backTitle: 'Review',
      fixedBottom: PrimaryBtn('Submit review', onTap: _submit),
      children: [
        Center(child: PpAvatar(t.initials, size: 72, radius: 20)),
        const SizedBox(height: 14),
        Center(
            child: Text('How was your session?',
                style: Pp.t(24, w: FontWeight.w700))),
        const SizedBox(height: 4),
        Center(
            child: Text('Rate ${t.name} to help other learners.',
                style: Pp.t(14, c: Pp.muted))),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 5; i++)
              GestureDetector(
                onTap: () => setState(() => _stars = i + 1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                      i < _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 44,
                      color: Pp.amber),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
              _stars == 0 ? 'Tap a star to rate' : 'Tap a star to rate · $_stars of 5',
              style: Pp.t(13, c: Pp.muted)),
        ),
        const SizedBox(height: 16),
        PpField(
          controller: _text,
          multiline: true,
          height: 130,
          bottom: 6,
          hint: 'Share what worked, what could be better… (optional)',
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _text,
          builder: (context, v, _) => Align(
            alignment: Alignment.centerRight,
            child: Text('${v.text.length}/1000', style: Pp.t(12.5, c: Pp.muted)),
          ),
        ),
      ],
    );
  }
}