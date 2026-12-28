import 'package:get/get.dart';

import '../mentor/mentor_shell.dart' show mentorTab;
import '../student/student_nav.dart' show studentTab;

/// Sends a tapped notification (system tray or in-app list) to the right tab.
///
/// A tap can arrive before the home shell exists (app was closed), so the
/// request waits until the matching shell registers itself.
class NotificationRouter {
  NotificationRouter._();

  static Map<String, dynamic>? _pending;
  static bool studentUp = false;
  static bool mentorUp = false;

  /// Notification id -> type used for routing.
  static String typeForId(String id) {
    if (id.contains('time-')) return 'reschedule';
    if (id.contains('review')) return 'review';
    if (id.contains('warning') || id.contains('report')) return 'admin';
    if (id.startsWith('chat:')) return 'chat';
    return 'booking';
  }

  static void open(Map<String, dynamic> data) {
    _pending = data;
    apply();
  }

  /// Called by the shells once they are on screen.
  static void apply() {
    final d = _pending;
    if (d == null) return;
    final mentor = d['role'] == 'mentor';
    if (mentor ? !mentorUp : !studentUp) return;
    _pending = null;
    Get.key.currentState?.popUntil((r) => r.isFirst);
    final type = (d['type'] as String?) ?? '';
    if (mentor) {
      mentorTab.value = switch (type) {
        'booking' || 'reschedule' => 1,
        'chat' => 2,
        'review' || 'admin' => 3,
        _ => 0,
      };
    } else {
      studentTab.value = switch (type) {
        'booking' || 'reschedule' || 'review' => 2,
        'chat' => 3,
        'admin' => 4,
        _ => 0,
      };
    }
  }
}
