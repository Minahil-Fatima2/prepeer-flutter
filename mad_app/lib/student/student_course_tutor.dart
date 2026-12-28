import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../ui/pp.dart';
import 'student_booking_flow.dart';
import 'student_nav.dart';
import 'student_chat.dart';

/// Course detail: one course taught by one tutor.
class CourseDetailScreen extends StatelessWidget {
  final SOffer offer;
  const CourseDetailScreen({super.key, required this.offer});

  void _book(BuildContext context, [SSlot? slot]) => Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => BookingRequestScreen(offer: offer, initialSlot: slot)),
  );

  Widget _slot(BuildContext context, SSlot s) => PpCard(
    bottom: 8,
    color: s.booked ? Pp.info : Colors.white,
    onTap: s.booked ? null : () => _book(context, s),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        SizedBox(
          width: 48,
          child: Text(s.day,
              style: Pp.t(14.5, w: FontWeight.w700, c: s.booked ? Pp.muted : Pp.blue)),
        ),
        Expanded(
          child: Text(s.short,
              style: Pp.t(14.5, c: s.booked ? Pp.muted : Pp.ink)),
        ),
        if (s.booked) const PpChip('Booked', fontSize: 12),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final t = offer.tutor, c = offer.course;
    return PpScreen(
      backTitle: 'Course detail',
      fixedBottom: PrimaryBtn('Request a session', onTap: () => _book(context)),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.name, style: Pp.t(26, w: FontWeight.w700, h: 1.2)),
              const SizedBox(height: 4),
              Text('Teacher: ${c.teacher} · Semester taken: ${c.semester}',
                  style: Pp.t(13.5, c: Pp.muted)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  PpChip('Grade: ${c.grade}', kind: ChipKind.yellow, fontSize: 12.5),
                  if (t.gender.isNotEmpty)
                    PpChip('Tutor gender: ${t.gender}', fontSize: 12.5),
                ],
              ),
            ],
          ),
        ),
        PpCard(
          bottom: 6,
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => TutorProfileScreen(tutor: t))),
          child: Row(
            children: [
              PpAvatar(t.initials, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name, style: Pp.t(16, w: FontWeight.w700)),
                    Text('${t.stars} · ${t.reviews} reviews',
                        style: Pp.t(13, c: Pp.muted)),
                    const SizedBox(height: 2),
                    Text(t.bio,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Pp.t(13.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => TutorProfileScreen(tutor: t))),
            child: Text('View full profile ›',
                style: Pp.t(13.5, w: FontWeight.w600, c: Pp.blue)),
          ),
        ),
        t2('Availability', top: 12, bottom: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text('Weekly recurring. Pick a slot and a date to book.',
              style: Pp.t(13.5, c: Pp.muted)),
        ),
        if (t.slots.isEmpty)
          Text('No weekly times yet. Tap "Request a session" to suggest one.',
              style: Pp.t(14, c: Pp.muted)),
        for (final s in t.slots) _slot(context, s),
      ],
    );
  }
}

/// Tutor profile. Shows the "Grades not checked yet" warning when unverified.
class TutorProfileScreen extends StatelessWidget {
  final STutor tutor;
  const TutorProfileScreen({super.key, required this.tutor});

  @override
  Widget build(BuildContext context) {
    final t = tutor;
    return PpScreen(
      backTitle: 'Tutor profile',
      fixedBottom: PrimaryBtn(
        'Request a session',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  BookingRequestScreen(offer: SOffer(t, t.courses.first))),
        ),
      ),
      children: [
        Center(child: PpAvatar(t.initials, size: 76, radius: 22)),
        const SizedBox(height: 12),
        Center(child: Text(t.name, style: Pp.t(26, w: FontWeight.w700))),
        const SizedBox(height: 2),
        Center(
            child: Text('${t.dept} · Semester ${t.semester}',
                style: Pp.t(14, c: Pp.muted))),
        const SizedBox(height: 10),
        Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              PpChip(t.verified ? 'Verified' : 'Unverified',
                  kind: t.verified ? ChipKind.green : ChipKind.grey, fontSize: 12.5),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: t.stars,
                      style: Pp.t(14, w: FontWeight.w700)),
                  TextSpan(
                      text: t.verified
                          ? ' · ${t.reviews} reviews · ${t.sessions} sessions'
                          : ' · ${t.reviews} reviews',
                      style: Pp.t(14, c: Pp.muted)),
                ]),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (!t.verified)
          PpBanner(spans: const [
            TextSpan(
                text: 'Grades not checked yet.',
                style: TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(
                text:
                ' This tutor has not been approved by PrePeer. You can still send a request.'),
          ]),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ReportUserScreen(tutor: t))),
                child: Text('Report', style: Pp.t(13.5, w: FontWeight.w600, c: Pp.red)),
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: () => showBlockSheet(context, t),
                child: Text('Block', style: Pp.t(13.5, w: FontWeight.w600, c: Pp.red)),
              ),
            ],
          ),
        ),
        PpCard(child: Text(t.bio, style: Pp.t(14.5))),
        sLabel('COURSES'),
        for (final c in t.courses)
          PpCard(
            bottom: 8,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(offer: SOffer(t, c))),
            ),
            child: Row(
              children: [
                Expanded(
                    child: Text(c.name, style: Pp.t(14.5, w: FontWeight.w600))),
                const SizedBox(width: 8),
                PpChip('Grade ${c.grade}',
                    kind: t.verified ? ChipKind.green : ChipKind.grey,
                    fontSize: 12),
              ],
            ),
          ),
        if (t.reviewList.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Reviews', style: Pp.t(19, w: FontWeight.w600, h: 1.2)),
                GestureDetector(
                  onTap: () => ppSnack(context, 'Showing the latest reviews.'),
                  child: Text('See all ${t.reviews} ›',
                      style: Pp.t(13.5, w: FontWeight.w600, c: Pp.blue)),
                ),
              ],
            ),
          ),
          for (final r in t.reviewList)
            PpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PpAvatar(r.initials, size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(r.name, style: Pp.t(14.5, w: FontWeight.w600))),
                      Text(r.date, style: Pp.t(12.5, c: Pp.muted)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  PpStars(r.stars, size: 15),
                  const SizedBox(height: 4),
                  Text(r.text, style: Pp.t(14)),
                ],
              ),
            ),
        ],
      ],
    );
  }
}