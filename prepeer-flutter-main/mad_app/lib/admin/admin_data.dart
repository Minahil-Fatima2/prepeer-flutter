import 'package:flutter/material.dart';

import '../auth/auth_service.dart';
import '../controllers/app_controller.dart';

enum AppStatus { pending, approved, rejected }

class MentorApplication {
  final String name;
  final String initials;
  final String roll;
  final String dept;
  final String semester;
  final String code;
  final String courseName;
  final String grade;
  final String teacher;
  final String ago;
  final String cgpa;
  final String bio;
  final String? proofUrl;
  final String? proofFileName;
  final String? proofMimeType;
  final int? proofSizeBytes;
  final bool isDemo;
  AppStatus status;
  String? reason;

  /// Firestore ids (null for demo/sample data).
  String? docId;
  String? uid;

  MentorApplication({
    required this.name,
    required this.initials,
    required this.roll,
    required this.dept,
    required this.semester,
    required this.code,
    required this.courseName,
    required this.grade,
    required this.teacher,
    required this.ago,
    this.cgpa = '',
    this.bio = '',
    this.proofUrl,
    this.proofFileName,
    this.proofMimeType,
    this.proofSizeBytes,
    this.isDemo = false,
    this.status = AppStatus.pending,
  });
}

class UserReport {
  final String reason;
  final String by;
  final String against;
  final String ago;
  final String session;
  final String past;
  final String details;
  final bool isDemo;
  bool resolved;
  String? outcome;
  UserReport({
    required this.reason,
    required this.by,
    required this.against,
    required this.ago,
    required this.session,
    required this.past,
    required this.details,
    this.isDemo = false,
    this.resolved = false,
  });
}

class AdminUserRecord {
  final String id;
  final String name;
  final String email;
  final String role;
  final String dept;
  final String semester;
  final String mentorStatus;
  final bool isDemo;

  const AdminUserRecord({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.dept = '',
    this.semester = '',
    this.mentorStatus = 'none',
    this.isDemo = false,
  });
}

/// In-memory + Firestore-synced data for the admin side.
class AdminStore {
  AdminStore._();
  static final AdminStore I = AdminStore._();

  static List<MentorApplication> _seedApplications() => [
        MentorApplication(
          name: 'Ahmad Ali',
          initials: 'AA',
          roll: 'FA24-BCS-165',
          dept: 'Computer Science',
          semester: '4',
          code: 'CS-201',
          courseName: 'Data Structures',
          grade: 'A',
          teacher: 'Dr. Khan',
          ago: '2 h ago',
          cgpa: '3.82',
          bio: 'Passed Data Structures with A; strong in trees, graphs, and recursion.',
          proofFileName: 'ahmad_transcript_demo.pdf',
          isDemo: true,
        ),
        MentorApplication(
          name: 'Hira M.',
          initials: 'HM',
          roll: 'FA23-BSE-044',
          dept: 'Software Eng.',
          semester: '6',
          code: 'MTH-262',
          courseName: 'Probability',
          grade: 'A',
          teacher: 'Ms. Hina',
          ago: '5 h ago',
          cgpa: '3.74',
          bio: 'Scored A in Probability & Statistics; helped 10+ juniors last semester.',
          proofFileName: 'hira_result_demo.png',
          isDemo: true,
        ),
        MentorApplication(
          name: 'Umar K.',
          initials: 'UK',
          roll: 'FA23-BCS-091',
          dept: 'Computer Science',
          semester: '5',
          code: 'CS-301',
          courseName: 'Operating Systems',
          grade: 'A-',
          teacher: 'Dr. Aslam',
          ago: '1 d ago',
          cgpa: '3.61',
          bio: 'Focused on scheduling, deadlocks, and memory management labs.',
          proofFileName: 'umar_os_grade_demo.pdf',
          isDemo: true,
        ),
      ];

  static List<AdminUserRecord> _seedUsers() => const [
        AdminUserRecord(
          id: 'demo-ayesha',
          name: 'Ayesha K.',
          email: 'fa22-bcs-012@students.cuisahiwal.edu.pk',
          role: 'student',
          dept: 'Computer Science',
          semester: '7',
          mentorStatus: 'approved',
          isDemo: true,
        ),
        AdminUserRecord(
          id: 'demo-bilal',
          name: 'Bilal M.',
          email: 'fa23-bse-031@students.cuisahiwal.edu.pk',
          role: 'student',
          dept: 'Software Eng.',
          semester: '6',
          mentorStatus: 'approved',
          isDemo: true,
        ),
        AdminUserRecord(
          id: 'demo-zain',
          name: 'Zain Ali',
          email: 'fa24-bcs-088@students.cuisahiwal.edu.pk',
          role: 'student',
          dept: 'Computer Science',
          semester: '4',
          mentorStatus: 'none',
          isDemo: true,
        ),
      ];

  final applications =
      ValueNotifier<List<MentorApplication>>(_seedApplications());

  final users = ValueNotifier<List<AdminUserRecord>>(_seedUsers());

  final reports = ValueNotifier<List<UserReport>>([
    UserReport(
      reason: "Didn't show up",
      by: 'Zain Ali',
      against: 'Ahmed Raza',
      ago: '3 h ago',
      session: 'Operating Systems · Fri, 20 Nov',
      past: '1 earlier',
      details: 'I waited 20 minutes and nobody joined the link.',
      isDemo: true,
    ),
    UserReport(
      reason: 'Inappropriate messages',
      by: 'Hira M.',
      against: 'Umar K.',
      ago: '1 d ago',
      session: 'Web Technologies · Sat, 7 Nov',
      past: '2 earlier',
      details: 'The messages were rude and off topic.',
      isDemo: true,
    ),
  ]);

  /// Merges real Firestore applications & users (`isDemo: false`) with
  /// protected demo records (`isDemo: true`), never deleting demo data.
  Future<void> loadFromFirebase() async {
    final realApps = await AuthService.instance.fetchApplications();
    final demoApps = applications.value.where((a) => a.isDemo).toList();
    final mergedApps = <MentorApplication>[
      ...realApps.where((a) => !a.isDemo),
      ...demoApps,
    ];
    applications.value = mergedApps;
    AppController.to.setPendingCount(
      mergedApps.where((a) => a.status == AppStatus.pending).length,
    );

    try {
      final realUsers = await AuthService.instance.fetchUsers();
      final demoUsers = users.value.where((u) => u.isDemo).toList();
      final seenIds = <String>{};
      final mergedUsers = <AdminUserRecord>[];
      for (final u in [...realUsers.where((u) => !u.isDemo), ...demoUsers]) {
        if (seenIds.add(u.id)) mergedUsers.add(u);
      }
      users.value = mergedUsers;
    } catch (_) {
      // Keep existing demo users visible even if users query fails.
    }
  }

  void touchApps() {
    applications.value = List<MentorApplication>.from(applications.value);
    AppController.to.setPendingCount(
      applications.value.where((a) => a.status == AppStatus.pending).length,
    );
  }

  void touchUsers() => users.value = List<AdminUserRecord>.from(users.value);
  void touchReports() => reports.value = List<UserReport>.from(reports.value);
}
