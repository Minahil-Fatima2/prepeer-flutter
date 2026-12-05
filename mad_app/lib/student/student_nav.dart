import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../ui/pp.dart';

/// Which bottom tab is open (0 Home, 1 Search, 2 Bookings, 3 Chats, 4 Profile).
final ValueNotifier<int> studentTab = ValueNotifier<int>(0);

/// Text typed in Search (Home can set it too).
final ValueNotifier<String> studentSearchQuery = ValueNotifier<String>('');

/// Active search filters. Always assign a new object so listeners update.
final ValueNotifier<SFilters> studentFilters = ValueNotifier<SFilters>(SFilters());

/// Small rounded chip used for filters, slots and length choices.
class SPill extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  final bool round;
  const SPill(this.label,
      {super.key, required this.on, required this.onTap, this.round = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: round ? 34 : null,
      height: round ? 34 : null,
      padding: round
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      alignment: round ? Alignment.center : null,
      decoration: BoxDecoration(
        color: on ? Pp.blue : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: on ? Pp.blue : Pp.line2),
      ),
      child: Text(
        label,
        style: Pp.t(13.5,
            w: FontWeight.w600, c: on ? Colors.white : Pp.ink, h: 1),
      ),
    ),
  );
}

/// Small grey section label, e.g. "COURSES".
Widget sLabel(String t) => Padding(
  padding: const EdgeInsets.only(top: 14, bottom: 8),
  child: Text(t, style: Pp.t(12, w: FontWeight.w600, c: Pp.muted, ls: .7)),
);