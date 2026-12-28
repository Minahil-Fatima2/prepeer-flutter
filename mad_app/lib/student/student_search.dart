import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../ui/pp.dart';
import 'student_course_tutor.dart';
import 'student_nav.dart';

/// Student Search tab ("Find a tutor"), with results and the empty state.
class StudentSearchTab extends StatefulWidget {
  const StudentSearchTab({super.key});

  @override
  State<StudentSearchTab> createState() => _StudentSearchTabState();
}

class _StudentSearchTabState extends State<StudentSearchTab> {
  late final TextEditingController _c =
  TextEditingController(text: studentSearchQuery.value);

  @override
  void initState() {
    super.initState();
    studentSearchQuery.addListener(_sync);
  }

  @override
  void dispose() {
    studentSearchQuery.removeListener(_sync);
    _c.dispose();
    super.dispose();
  }

  void _sync() {
    if (_c.text != studentSearchQuery.value) _c.text = studentSearchQuery.value;
  }

  void _update(void Function(SFilters f) fn) {
    final f = studentFilters.value.copy();
    fn(f);
    studentFilters.value = f;
  }

  void _clearAll() {
    studentFilters.value = SFilters();
    studentSearchQuery.value = '';
  }

  Widget _searchField(String q) => Container(
    height: 52,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(
          color: q.isEmpty ? Pp.line : Pp.blue, width: q.isEmpty ? 1 : 1.5),
    ),
    child: Row(
      children: [
        const Icon(Icons.search_rounded, size: 20, color: Pp.muted),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: _c,
            onChanged: (v) => studentSearchQuery.value = v,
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
        if (q.isNotEmpty)
          GestureDetector(
            onTap: () {
              _c.clear();
              studentSearchQuery.value = '';
            },
            child: const Icon(Icons.close_rounded, size: 20, color: Pp.muted),
          ),
      ],
    ),
  );

  Widget _chips(SFilters f) {
    final more = f.dept != null || f.semester != null || f.day != null || f.tonight;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          SPill('Rating: 4+',
              on: f.minRating >= 4,
              onTap: () => _update((x) => x.minRating = x.minRating >= 4 ? 0 : 4)),
          SPill('Verified only',
              on: f.verifiedOnly,
              onTap: () => _update((x) => x.verifiedOnly = !x.verifiedOnly)),
          SPill('Sort: Top rated',
              on: false,
              onTap: () => ppSnack(context, 'Results are sorted by top rated.')),
          SPill('Filters ▾', on: more, onTap: () => showFiltersSheet(context)),
        ],
      ),
    );
  }

  Widget _card(SOffer o) {
    final t = o.tutor, c = o.course;
    return PpCard(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => CourseDetailScreen(offer: o))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              PpChip(t.dept.isEmpty ? 'Course' : t.dept,
                  kind: ChipKind.blue, fontSize: 12),
              Text(t.stars, style: Pp.t(15, w: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          Text(c.name, style: Pp.t(19, w: FontWeight.w700, h: 1.2)),
          const SizedBox(height: 2),
          Text('${c.teacher} · Semester ${c.semester}',
              style: Pp.t(13.5, c: Pp.muted)),
          const SizedBox(height: 10),
          Row(
            children: [
              PpAvatar(t.initials, size: 34),
              const SizedBox(width: 10),
              Expanded(child: Text(t.name, style: Pp.t(14.5, w: FontWeight.w600))),
              PpChip(t.verified ? 'Verified' : 'Unverified',
                  kind: t.verified ? ChipKind.green : ChipKind.grey, fontSize: 12),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: StudentStore.I.catalog,
      builder: (context, _, _) => _results(),
    );
  }

  Widget _results() {
    return ValueListenableBuilder<String>(
      valueListenable: studentSearchQuery,
      builder: (context, q, _) => ValueListenableBuilder<SFilters>(
        valueListenable: studentFilters,
        builder: (context, f, _) => ValueListenableBuilder<List<String>>(
          valueListenable: StudentStore.I.blocked,
          builder: (context, blocked, _) {
            final offers = StudentStore.I.search(q, f);
            return PpScreen(
              title: 'Find a tutor',
              children: [
                _searchField(q),
                _chips(f),
                if (StudentStore.I.live && StudentStore.I.tutors.isEmpty)
                  const PpEmpty(
                    top: 50,
                    icon: Icons.school_outlined,
                    title: 'No mentors yet',
                    text: 'Mentors appear here once the admin approves them. Please check back soon.',
                  )
                else if (offers.isEmpty)
                  PpEmpty(
                    top: 50,
                    icon: Icons.search_rounded,
                    title: 'No tutors found',
                    text: 'Try a different course or teacher, or remove some filters.',
                    button: 'Clear filters',
                    onButton: _clearAll,
                  )
                else
                  ...offers.map(_card),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Filters bottom sheet.
Future<void> showFiltersSheet(BuildContext context) {
  final f = studentFilters.value.copy();
  return showPpSheet<void>(context, (ctx) {
    return StatefulBuilder(builder: (ctx, setS) {
      final n = StudentStore.I.search(studentSearchQuery.value, f).length;

      Widget toggleRow(String label, bool on, ValueChanged<bool> set) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Pp.t(15)),
            PpToggle(on: on, onChanged: (v) => setS(() => set(v))),
          ],
        ),
      );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Filters', style: Pp.t(23, w: FontWeight.w700)),
              GestureDetector(
                onTap: () => setS(() {
                  f.dept = null;
                  f.semester = null;
                  f.minRating = 0;
                  f.day = null;
                  f.tonight = false;
                  f.verifiedOnly = false;
                }),
                child: Text('Reset', style: Pp.t(14.5, w: FontWeight.w600, c: Pp.blue)),
              ),
            ],
          ),
          sLabel('Department'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in StudentStore.departments)
                SPill(d,
                    on: f.dept == d,
                    onTap: () => setS(() => f.dept = f.dept == d ? null : d)),
            ],
          ),
          sLabel('Semester'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 1; i <= 8; i++)
                SPill('$i',
                    round: true,
                    on: f.semester == i,
                    onTap: () => setS(() => f.semester = f.semester == i ? null : i)),
            ],
          ),
          sLabel('Minimum rating'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SPill('Any', on: f.minRating == 0, onTap: () => setS(() => f.minRating = 0)),
              SPill('4+', on: f.minRating == 4, onTap: () => setS(() => f.minRating = 4)),
              SPill('4.5+', on: f.minRating == 4.5, onTap: () => setS(() => f.minRating = 4.5)),
            ],
          ),
          sLabel('Available on'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
                SPill(d,
                    on: f.day == d,
                    onTap: () => setS(() => f.day = f.day == d ? null : d)),
            ],
          ),
          toggleRow('Available tonight', f.tonight, (v) => f.tonight = v),
          toggleRow('Verified tutors only', f.verifiedOnly, (v) => f.verifiedOnly = v),
          const SizedBox(height: 18),
          fullW(PrimaryBtn(
            n == 0 ? 'No tutors match' : 'Show $n ${n == 1 ? 'tutor' : 'tutors'}',
            onTap: () {
              studentFilters.value = f;
              Navigator.pop(ctx);
            },
          )),
        ],
      );
    });
  });
}