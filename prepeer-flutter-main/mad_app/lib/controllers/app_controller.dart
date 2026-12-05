import 'package:get/get.dart';

import '../auth/auth_service.dart';

/// Reactive GetX controller for session, mentor approval status, and admin counts.
class AppController extends GetxController {
  /// Safe accessor that auto-registers in widget tests if not yet bound.
  static AppController get to =>
      Get.isRegistered<AppController>()
          ? Get.find<AppController>()
          : Get.put(AppController(), permanent: true);

  final currentUser = Rxn<AppUser>();
  final mentorStatus = 'none'.obs;
  final isLoading = false.obs;
  final pendingApplicationsCount = 0.obs;

  void setUser(AppUser? user) {
    currentUser.value = user;
    mentorStatus.value = user?.mentorStatus ?? 'none';
  }

  void updateMentorStatus(String status) {
    mentorStatus.value = status;
    final u = currentUser.value;
    if (u != null) {
      currentUser.value = AppUser(
        id: u.id,
        name: u.name,
        email: u.email,
        role: u.role,
        isVerified: u.isVerified,
        dept: u.dept,
        semester: u.semester,
        roll: u.roll,
        lastMode: u.lastMode,
        mentorStatus: status,
        openIn: u.openIn,
        rejectReason: u.rejectReason,
        cgpa: u.cgpa,
        bio: u.bio,
        isDemo: u.isDemo,
      );
    }
  }

  void setPendingCount(int count) {
    pendingApplicationsCount.value = count;
  }

  void clear() {
    currentUser.value = null;
    mentorStatus.value = 'none';
    pendingApplicationsCount.value = 0;
  }
}
