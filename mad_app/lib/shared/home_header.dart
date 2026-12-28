import 'package:flutter/material.dart';

import '../ui/pp.dart';
import '../widgets/auth_logo.dart';

/// The name to greet a user with (never an email address).
String greetingName(String name) {
  final n = name.trim();
  if (n.isEmpty) return 'there';
  return n.contains('@') ? n.split('@').first : n;
}

/// Blue top area of the Student Home and the Mentor Dashboard, in the style of
/// the Log in screen: logo, "Welcome back", the user's name and a subtitle.
class HomeHeader extends StatelessWidget {
  final String name;
  final String subtitle;
  final Widget? trailing;
  const HomeHeader({super.key, required this.name, required this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, top + 18, 24, 24),
      decoration: const BoxDecoration(
        color: Pp.navy,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: CustomPaint(size: const Size(32, 32), painter: AuthLogoPainter()),
                ),
              ),
              const Spacer(),
              ?trailing,
            ],
          ),
          const SizedBox(height: 16),
          Text('Welcome back', style: Pp.t(14, c: const Color(0xFFD3DDFB))),
          const SizedBox(height: 2),
          Text(greetingName(name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Pp.t(28, w: FontWeight.w700, c: Colors.white, h: 1.2)),
          const SizedBox(height: 4),
          Text(subtitle, style: Pp.t(14, c: const Color(0xFFD3DDFB))),
        ],
      ),
    );
  }
}

/// White bell button with an amber dot for unread notifications.
class HomeBell extends StatelessWidget {
  final bool unread;
  final VoidCallback onTap;
  const HomeBell({super.key, required this.unread, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Pp.line),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(Icons.notifications_none_rounded, size: 24, color: Pp.ink),
              if (unread)
                Positioned(
                  top: 11,
                  right: 12,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration:
                        const BoxDecoration(color: Pp.amber, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
        ),
      );
}
