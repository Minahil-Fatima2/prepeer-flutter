import 'package:flutter/material.dart';

import '../ui/pp.dart';
import 'mentor_data.dart';

String fmtTime(TimeOfDay t) {
  final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  final mm = t.minute.toString().padLeft(2, '0');
  return '$h12:$mm ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}

TimeOfDay? parseTime(String s) {
  final m = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$').firstMatch(s.trim());
  if (m == null) return null;
  var h = int.parse(m.group(1)!) % 12;
  if (m.group(3) == 'PM') h += 12;
  return TimeOfDay(hour: h, minute: int.parse(m.group(2)!));
}

/// Availability
class AvailabilityScreen extends StatelessWidget {
  const AvailabilityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ValueListenableBuilder<List<MSlot>>(
      valueListenable: store.slots,
      builder: (context, slots, _) => PpScreen(
        backTitle: 'Availability',
        fixedBottom: PrimaryBtn('Save', onTap: () {
          Navigator.pop(context);
          ppSnack(context, 'Availability saved.');
        }),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              'Weekly recurring. Students pick a slot and a date to book.',
              style: Pp.t(15, c: Pp.muted),
            ),
          ),
          PpCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                if (slots.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text('No slots yet. Add one below.', style: Pp.t(15, c: Pp.muted)),
                  ),
                for (var i = 0; i < slots.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: i < slots.length - 1
                          ? const Border(bottom: BorderSide(color: Pp.line))
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(
                            width: 44,
                            child: Text(slots[i].day, style: Pp.t(15, w: FontWeight.w600))),
                        Text('${slots[i].from} – ${slots[i].to}'),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            final next = List<MSlot>.from(slots)..removeAt(i);
                            store.slots.value = next;
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: const Icon(Icons.close_rounded, size: 18, color: Pp.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          PpCard(
            color: Pp.info,
            bottom: 12,
            child: Text(
                store.live
                    ? 'Changes are saved right away. You get a warning if two sessions clash.'
                    : 'Booked slots are hidden from students automatically.',
                style: Pp.t(13.5)),
          ),
          OutBtn('+ Add slot', kind: OutKind.blue, onTap: () => showAddSlotSheet(context)),
        ],
      ),
    );
  }
}

/// "Add a slot" bottom sheet.
Future<void> showAddSlotSheet(BuildContext context) {
  String day = 'Thu';
  String from = '5:00 PM';
  String to = '7:00 PM';
  bool repeat = true;
  return showPpSheet<void>(context, (ctx) {
    return StatefulBuilder(
      builder: (ctx, setS) {
        Future<void> pick(bool isFrom) async {
          final init = parseTime(isFrom ? from : to) ?? const TimeOfDay(hour: 17, minute: 0);
          final t = await showTimePicker(context: ctx, initialTime: init);
          if (t != null) setS(() => isFrom ? from = fmtTime(t) : to = fmtTime(t));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sheetTitle('Add a slot'),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('Day', style: Pp.t(13, c: Pp.muted)),
            ),
            Wrap(
              children: [
                for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
                  GestureDetector(
                    onTap: () => setS(() => day = d),
                    child: Container(
                      margin: const EdgeInsets.only(right: 6, bottom: 8),
                      child: _DayChip(d, d == day),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                    child: PpField(
                        label: 'From', text: from, onTap: () => pick(true), bottom: 0)),
                const SizedBox(width: 10),
                Expanded(
                    child:
                        PpField(label: 'To', text: to, onTap: () => pick(false), bottom: 0)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Repeat every week'),
                  PpToggle(on: repeat, onChanged: (v) => setS(() => repeat = v)),
                ],
              ),
            ),
            fullW(PrimaryBtn('Add slot', onTap: () {
              final store = MentorStore.I;
              store.slots.value = [...store.slots.value, MSlot(day, from, to)];
              Navigator.pop(ctx);
            })),
          ],
        );
      },
    );
  });
}

/// Day chip: white with a border, or solid blue when selected.
class _DayChip extends StatelessWidget {
  final String label;
  final bool selected;
  const _DayChip(this.label, this.selected);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? Pp.blue : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: selected ? null : Border.all(color: Pp.line2),
        ),
        child: Text(label,
            style: Pp.t(13, w: FontWeight.w600, c: selected ? Colors.white : Pp.ink)),
      );
}
