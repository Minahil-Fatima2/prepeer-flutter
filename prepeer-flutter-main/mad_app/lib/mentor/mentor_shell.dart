import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../ui/pp.dart';
import 'mentor_bookings.dart';
import 'mentor_chat.dart';
import 'mentor_dashboard.dart';
import 'mentor_data.dart';
import 'mentor_profile.dart';

/// Mentor mode: Dashboard, Bookings, Chats, Profile.
class MentorShell extends StatefulWidget {
  final AppUser? user;
  final int initialTab;

  /// Hide the unread dot on the Chats tab (used by the gallery).
  final bool showDot;
  const MentorShell({super.key, this.user, this.initialTab = 0, this.showDot = true});

  @override
  State<MentorShell> createState() => _MentorShellState();
}

class _MentorShellState extends State<MentorShell> {
  late int _tab = widget.initialTab;

  @override
  void initState() {
    super.initState();
    if (widget.user != null) MentorStore.I.name = widget.user!.name;
  }

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ValueListenableBuilder<List<MThread>>(
      valueListenable: store.threads,
      builder: (context, threads, _) {
        final unread = threads.any((t) => t.unread > 0);
        return Scaffold(
          backgroundColor: Pp.bg,
          body: Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    const MentorDashboardTab(),
                    const MentorBookingsTab(),
                    const MentorChatsTab(),
                    MentorProfileTab(user: widget.user),
                  ],
                ),
              ),
              PpTabBar(
                items: const ['Dashboard', 'Bookings', 'Chats', 'Profile'],
                active: _tab,
                dotOn: unread && widget.showDot ? 'Chats' : null,
                onTap: (i) => setState(() => _tab = i),
              ),
            ],
          ),
        );
      },
    );
  }
}
