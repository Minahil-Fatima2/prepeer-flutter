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
        PpCard(
          child: Row(
            children: [
              Column(
                children: [
                  Text('4.9', style: Pp.t(40, w: FontWeight.w800, h: 1.1)),
                  const SizedBox(height: 2),
                  const PpStars(5),
                  const SizedBox(height: 2),
                  Text('23 reviews', style: Pp.t(12.5, c: Pp.muted)),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    _bar('5', 86),
                    _bar('4', 12),
                    _bar('3', 2),
                    _bar('2', 0),
                    _bar('1', 0),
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
