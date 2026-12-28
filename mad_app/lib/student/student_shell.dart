import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../auth/auth_service.dart';
import '../services/notification_router.dart';
import '../ui/pp.dart';
import 'student_bookings.dart';
import 'student_chat.dart';
import 'student_home.dart';
import 'student_nav.dart';
import 'student_profile.dart';
import 'student_search.dart';

/// Student mode: Home, Search, Bookings, Chats, Profile.
class StudentShell extends StatefulWidget {
  final AppUser user;
  const StudentShell({super.key, required this.user});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  @override
  void initState() {
    super.initState();
    studentTab.value = 0;
    NotificationRouter.studentUp = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => NotificationRouter.apply());
  }

  @override
  void dispose() {
    NotificationRouter.studentUp = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<SThread>>(
      valueListenable: StudentStore.I.threads,
      builder: (context, threads, _) {
        final unread = threads.any((t) => t.unread > 0);
        return Scaffold(
          backgroundColor: Pp.bg,
          body: ValueListenableBuilder<int>(
            valueListenable: studentTab,
            builder: (context, tab, _) => Column(
              children: [
                Expanded(
                  child: IndexedStack(
                    index: tab,
                    children: [
                      const StudentHomeTab(),
                      const StudentSearchTab(),
                      const StudentBookingsTab(),
                      const StudentChatsTab(),
                      StudentProfileTab(user: widget.user),
                    ],
                  ),
                ),
                PpTabBar(
                  items: const ['Home', 'Search', 'Bookings', 'Chats', 'Profile'],
                  active: tab,
                  dotOn: unread ? 'Chats' : null,
                  onTap: (i) => studentTab.value = i,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}