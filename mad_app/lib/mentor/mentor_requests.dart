import 'package:flutter/material.dart';

import '../ui/pp.dart';
import 'mentor_data.dart';

/// "Request" details, and the "Time clash" version.
class RequestDetailsScreen extends StatelessWidget {
  final MBooking booking;

  /// Force the clash banner (used by the gallery). When null it is worked out
  /// from the accepted sessions.
  final MBooking? clashWith;
  const RequestDetailsScreen({super.key, required this.booking, this.clashWith});

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    final clash = clashWith ?? store.clashFor(booking);
    final code = store.codeFor(booking.course);
    return PpScreen(
      backTitle: 'Request',
      fixedBottom: btnRow([
        OutBtn('Accept',
            kind: OutKind.fill,
            height: 56,
            fontSize: 17,
            opacity: clash != null ? .4 : 1,
            onTap: clash != null
                ? null
                : () {
                    store.accept(booking);
                    Navigator.pop(context);
                    ppSnack(context, 'Request accepted. Chat is now open.');
                  }),
        OutBtn('Decline',
            height: 56, fontSize: 17, onTap: () => showDeclineSheet(context, booking, popScreen: true)),
      ]),
      children: [
        PpCard(
          child: Row(
            children: [
              PpAvatar(booking.initials),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(booking.student, style: Pp.t(17, w: FontWeight.w600)),
                    Text('Student · Semester ${booking.semester}',
                        style: Pp.t(13, c: Pp.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (clash != null)
          PpBanner(spans: [
            const TextSpan(
                text: 'Time clash.', style: TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(
                text:
                    ' You already have ${clash.course} with ${clash.student} on ${clash.date} at ${clash.time}.'),
          ]),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (code.isNotEmpty) CodeChip(code),
              const SizedBox(height: 8),
              Text(booking.course, style: Pp.t(24, w: FontWeight.w700, h: 1.2)),
              const SizedBox(height: 8),
              InfoRow('Date', booking.dateLine),
              InfoRow('Slot', booking.slot),
              InfoRow('Length', booking.length),
            ],
          ),
        ),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Note from student', style: Pp.t(13, c: Pp.muted)),
              Text(booking.note.isEmpty ? 'No note.' : booking.note),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Decline this request?" bottom sheet.
Future<void> showDeclineSheet(BuildContext context, MBooking b, {bool popScreen = false}) {
  int sel = 0;
  final nav = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  return showPpSheet<void>(context, (ctx) {
    return StatefulBuilder(
      builder: (ctx, setS) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Decline this request?'),
          sheetPara('The student is told why, and can pick another slot.'),
          PpRadioList(
            items: const [
              "I'm busy at that time",
              'Not available this week',
              "I can't help with this topic",
            ],
            selected: sel,
            onSelect: (i) => setS(() => sel = i),
          ),
          fullW(PrimaryBtn('Decline request', color: Pp.red, onTap: () {
            MentorStore.I.decline(b);
            Navigator.pop(ctx);
            if (popScreen && nav.canPop()) nav.pop();
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(const SnackBar(content: Text('Request declined.')));
          })),
          const SizedBox(height: 10),
          fullW(OutBtn('Back', height: 52, onTap: () => Navigator.pop(ctx))),
        ],
      ),
    );
  });
}
