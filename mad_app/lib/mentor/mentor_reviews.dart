import 'package:flutter/material.dart';

import '../ui/pp.dart';
import 'mentor_data.dart';

/// My reviews
class MyReviewsScreen extends StatelessWidget {
  const MyReviewsScreen({super.key});

  Widget _bar(String label, int pct) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            SizedBox(width: 18, child: Text(label, style: Pp.t(13, c: Pp.muted, h: 1))),
            Expanded(
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                    color: const Color(0xFFE9ECF3), borderRadius: BorderRadius.circular(4)),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: pct / 100,
                  child: Container(
                    height: 8,
                    decoration: BoxDecoration(
                        color: Pp.amber, borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'My reviews',
      children: [
        if (MentorStore.I.reviewCount == 0)
          const PpEmpty(
            top: 60,
            icon: Icons.star_outline_rounded,
            title: 'No reviews yet',
            text: 'Students can review you after a completed session.',
          )
        else PpCard(
          child: Row(
            children: [
              Column(
                children: [
                  Text(MentorStore.I.ratingText, style: Pp.t(40, w: FontWeight.w800, h: 1.1)),
                  const SizedBox(height: 2),
                  PpStars(double.parse(MentorStore.I.ratingText).round()),
                  const SizedBox(height: 2),
                  Text('${MentorStore.I.reviewCount} reviews', style: Pp.t(12.5, c: Pp.muted)),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    for (var n = 5; n >= 1; n--) _bar('$n', MentorStore.I.starPercent(n)),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final r in MentorStore.I.reviews)
          PpCard(
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        PpAvatar(r.initials, size: 34, font: 13, radius: 11),
                        const SizedBox(width: 8),
                        Text(r.name, style: Pp.t(15, w: FontWeight.w600)),
                      ],
                    ),
                    Text(r.date, style: Pp.t(12, c: Pp.muted)),
                  ],
                ),
                const SizedBox(height: 6),
                PpStars(r.stars),
                const SizedBox(height: 2),
                Text(r.text, style: Pp.t(14)),
              ],
            ),
          ),
      ],
    );
  }
}
