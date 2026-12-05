import 'package:flutter/material.dart';

import '../admin/admin_data.dart';
import '../admin/admin_screens.dart';
import '../auth/check_email_screen.dart';
import '../auth/forgot_password_screen.dart';
import '../auth/link_expired_screen.dart';
import '../auth/password_updated_screen.dart';
import '../auth/set_password_screen.dart';
import '../auth/signup_mentor_course.dart';
import '../auth/signup_student_details.dart';
import '../data/student_data.dart';
import '../auth/auth_service.dart';
import '../global/session_expired.dart';
import '../global/state_screens.dart';
import '../main.dart';
import '../mentor/mentor_availability.dart';
import '../mentor/mentor_bookings.dart';
import '../mentor/mentor_chat.dart';
import '../mentor/mentor_dashboard.dart';
import '../mentor/mentor_data.dart';
import '../mentor/mentor_onboarding.dart';
import '../mentor/mentor_profile.dart';
import '../mentor/mentor_requests.dart';
import '../mentor/mentor_reviews.dart';
import '../mentor/mentor_settings.dart';
import '../mentor/mentor_shell.dart';
import '../screens/login_screen.dart';
import '../screens/signup_screen.dart';
import '../screens/verify_email_screen.dart';
import '../shared/settings_shared.dart';
import '../student/student_booking_flow.dart';
import '../student/student_bookings.dart';
import '../student/student_chat.dart';
import '../student/student_course_tutor.dart';
import '../student/student_home.dart';
import '../student/student_nav.dart';
import '../student/student_profile.dart';
import '../student/student_search.dart';
import '../student/student_session_day.dart';
import '../student/student_settings.dart';
import '../ui/pp.dart';

/// Runs [onReady] once, right after the first frame (to open sheets).
class _AutoRun extends StatefulWidget {
  final Widget child;
  final void Function(BuildContext) onReady;
  const _AutoRun({required this.child, required this.onReady});

  @override
  State<_AutoRun> createState() => _AutoRunState();
}

class _AutoRunState extends State<_AutoRun> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReady(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class GalleryItem {
  final String title;
  final Widget Function() build;
  const GalleryItem(this.title, this.build);
}

MBooking _mb(String id) =>
    MentorStore.I.bookings.value.firstWhere((b) => b.id == id);
SBooking _sb(String id) =>
    StudentStore.I.bookings.value.firstWhere((b) => b.id == id);
STutor _stutor(String id) =>
    StudentStore.I.tutors.firstWhere((t) => t.id == id);

Widget _tabbed(Widget body, String active, List<String> tabs,
        {bool dot = true}) =>
    Scaffold(
      backgroundColor: Pp.bg,
      body: Column(
        children: [
          Expanded(child: body),
          PpTabBar(
              items: tabs,
              active: tabs.indexOf(active),
              onTap: (_) {},
              dotOn: dot ? 'Chats' : null),
        ],
      ),
    );

const _st = ['Home', 'Search', 'Bookings', 'Chats', 'Profile'];
const _mt = ['Dashboard', 'Bookings', 'Chats', 'Profile'];
const _at = ['Approvals', 'Reports', 'Users'];

const _demoStudent = AppUser(
  id: '1',
  name: 'Ahmad Ali',
  email: 'fa24-bcs-165@students.cuisahiwal.edu.pk',
  role: 'student',
  isVerified: true,
  dept: 'Computer Science',
  semester: '4',
);

/// Every screen across Student, Mentor, Admin, Auth and Global states
/// in the order of the PrePeer complete app flow PDF.
List<GalleryItem> galleryItems() => [
      // =================================================================
      // Account setup and global states (PDF pages 6 to 9)
      // =================================================================
      GalleryItem(
          '1 · Splash',
          () => SplashScreen(
                onTap: () {},
              )),
      GalleryItem(
          '2 · Onboarding',
          () => OnboardingScreen(
                onContinueTap: () {},
                onLoginTap: () {},
              )),
      GalleryItem('3 · Sign up (Start as)', () => const SignUpScreen()),
      GalleryItem(
          'Student · Sign up step 2 (Student)',
          () => const SignupStudentDetailsScreen(
                name: 'Ahmad Ali',
                email: 'fa24-bcs-165@students.cuisahiwal.edu.pk',
                password: 'password123',
              )),
      GalleryItem(
          'Mentor · Sign up step 2 (Mentor)',
          () => const SignupMentorCourseScreen(
                name: 'Ahmad Ali',
                email: 'fa22-bcs-014@students.cuisahiwal.edu.pk',
                password: 'password123',
              )),
      GalleryItem(
          '5 · Verify email',
          () => const VerifyEmailScreen(
                email: 'fa22-bcs-014@students.cuisahiwal.edu.pk',
              )),
      GalleryItem('Link expired', () => const LinkExpiredScreen()),
      GalleryItem('4 · Log in', () => const LoginScreen()),
      GalleryItem(
          'Log in (error)', () => const LoginScreen(showInitialError: true)),
      GalleryItem(
          '6 · Forgot password',
          () => const ForgotPasswordScreen(
                initialEmail: 'fa24-bcs-165@students.cuisahiwal.edu.pk',
              )),
      GalleryItem(
          'Check your email',
          () => const CheckEmailScreen(
                email: 'fa24-bcs-165@students.cuisahiwal.edu.pk',
              )),
      GalleryItem(
          'Set new password',
          () => const SetPasswordScreen(
                email: 'fa24-bcs-165@students.cuisahiwal.edu.pk',
              )),
      GalleryItem('Password updated', () => const PasswordUpdatedScreen()),
      GalleryItem('No internet', () => const NoInternetScreen()),
      GalleryItem(
          'Something went wrong', () => const SomethingWentWrongScreen()),
      GalleryItem('Session expired', () => const SessionExpiredScreen()),

      // =================================================================
      // Student mode (PDF pages 10 to 16)
      // =================================================================
      GalleryItem('Student · 7 Home',
          () => _tabbed(const StudentHomeTab(), 'Home', _st)),
      GalleryItem(
          'Student · Notifications', () => const NotificationsScreen()),
      GalleryItem('Student · 8 Search results',
          () => _tabbed(const StudentSearchTab(), 'Search', _st)),
      GalleryItem(
          'Student · Filters',
          () => _AutoRun(
                child: _tabbed(const StudentSearchTab(), 'Search', _st),
                onReady: (c) => showFiltersSheet(c),
              )),
      GalleryItem('Student · Search (no results)', () {
        studentSearchQuery.value = 'quantum physics';
        return _tabbed(const StudentSearchTab(), 'Search', _st);
      }),
      GalleryItem(
          'Student · 9 Course detail',
          () => CourseDetailScreen(
              offer: StudentStore.I.search('CS-201').first)),
      GalleryItem('Student · Tutor profile',
          () => TutorProfileScreen(tutor: _stutor('t1'))),
      GalleryItem('Student · Tutor profile (unverified)',
          () => TutorProfileScreen(tutor: _stutor('t3'))),
      GalleryItem(
          'Student · 10 Booking request',
          () => BookingRequestScreen(
              offer: StudentStore.I.search('CS-201').first)),
      GalleryItem('Student · Request sent',
          () => RequestSentScreen(booking: _sb('sb1'))),
      GalleryItem('Student · 11 Bookings (Upcoming)',
          () => _tabbed(const StudentBookingsTab(initial: 0), 'Bookings', _st)),
      GalleryItem('Student · Bookings (Pending)',
          () => _tabbed(const StudentBookingsTab(initial: 1), 'Bookings', _st)),
      GalleryItem('Student · Bookings (Past)',
          () => _tabbed(const StudentBookingsTab(initial: 2), 'Bookings', _st)),
      GalleryItem('Student · Booking details',
          () => BookingDetailsScreen(booking: _sb('sb1'))),
      GalleryItem('Student · Reschedule request',
          () => RescheduleScreen(booking: _sb('sb1'))),
      GalleryItem(
          'Student · Cancel session',
          () => _AutoRun(
                child: BookingDetailsScreen(booking: _sb('sb1')),
                onReady: (c) => showCancelSheet(c, _sb('sb1')),
              )),
      GalleryItem('Student · Did the session happen?',
          () => SessionHappenedScreen(booking: _sb('sb1'))),
      GalleryItem('Student · Session notes',
          () => SessionNotesScreen(booking: _sb('sb5'))),
      GalleryItem('Student · 12 Chats',
          () => _tabbed(const StudentChatsTab(), 'Chats', _st)),
      GalleryItem('Student · Chats (empty)',
          () => _tabbed(const StudentChatsTab(showEmpty: true), 'Chats', _st)),
      GalleryItem(
          'Student · 13 Chat',
          () =>
              StudentChatScreen(thread: StudentStore.I.threads.value.first)),
      GalleryItem(
          'Student · Chat menu',
          () => _AutoRun(
                child: StudentChatScreen(
                    thread: StudentStore.I.threads.value.first),
                onReady: (c) => showChatMenuSheet(
                    c, StudentStore.I.threads.value.first),
              )),
      GalleryItem('Student · Report user',
          () => ReportUserScreen(tutor: _stutor('t1'))),
      GalleryItem(
          'Student · Block user',
          () => _AutoRun(
                child: TutorProfileScreen(tutor: _stutor('t1')),
                onReady: (c) => showBlockSheet(c, _stutor('t1')),
              )),
      GalleryItem('Student · 14 Write a review',
          () => WriteReviewScreen(booking: _sb('sb5'))),
      GalleryItem(
          'Student · Student profile',
          () => _tabbed(
              const StudentProfileTab(user: _demoStudent), 'Profile', _st)),
      GalleryItem(
          'Student · Switch to Mentor mode',
          () => _AutoRun(
                child: _tabbed(
                    const StudentProfileTab(user: _demoStudent),
                    'Profile',
                    _st),
                onReady: (c) => showSwitchToMentorSheet(c),
              )),
      GalleryItem(
          'Student · Become a mentor', () => const BecomeMentorScreen()),

      // =================================================================
      // Student settings (PDF pages 17 to 19)
      // =================================================================
      GalleryItem('Student settings · Settings',
          () => const StudentSettingsScreen(user: _demoStudent)),
      GalleryItem('Student settings · Edit profile',
          () => const StudentEditProfileScreen(user: _demoStudent)),
      GalleryItem('Student settings · Change password',
          () => const ChangePasswordScreen(user: _demoStudent)),
      GalleryItem('Student settings · Notification settings',
          () => const StudentNotificationSettings()),
      GalleryItem(
          'Student settings · Open app in',
          () => _AutoRun(
                child: const StudentSettingsScreen(user: _demoStudent),
                onReady: (c) => showOpenAppInSheet(c),
              )),
      GalleryItem('Student settings · Blocked users',
          () => const StudentBlockedScreen()),
      GalleryItem('Student settings · Report a problem',
          () => const ReportProblemScreen()),
      GalleryItem(
          'Student settings · Help and FAQ', () => const HelpFaqScreen()),
      GalleryItem(
          'Student settings · Terms and privacy', () => const TermsScreen()),
      GalleryItem(
          'Student settings · Delete account',
          () => _AutoRun(
                child: const StudentSettingsScreen(user: _demoStudent),
                onReady: (c) => showDeleteAccountSheet(c, user: _demoStudent),
              )),
      GalleryItem(
          'Student settings · Log out',
          () => _AutoRun(
                child: const StudentSettingsScreen(user: _demoStudent),
                onReady: (c) => showLogoutSheet(c),
              )),

      // =================================================================
      // Mentor mode (PDF pages 20 to 26)
      // =================================================================
      GalleryItem('Mentor · Add course', () => const AddCourseScreen()),
      GalleryItem(
          'Mentor · Approval pending', () => const ApprovalPendingScreen()),
      GalleryItem('Mentor · Approved', () => const ApprovedScreen()),
      GalleryItem('Mentor · Not approved', () => const NotApprovedScreen()),
      GalleryItem('Mentor · 16 Tutor dashboard',
          () => _tabbed(const MentorDashboard(), 'Dashboard', _mt)),
      GalleryItem('Mentor · Dashboard (new mentor)',
          () => _tabbed(const MentorDashboardNew(), 'Dashboard', _mt)),
      GalleryItem('Mentor · Request details',
          () => RequestDetailsScreen(booking: _mb('b1'))),
      GalleryItem(
          'Mentor · Request (time clash)',
          () => RequestDetailsScreen(
                booking: _mb('b1'),
                clashWith: MBooking(
                  id: 'clash',
                  course: 'Operating Systems',
                  student: 'Zain Ali',
                  initials: 'ZA',
                  date: 'Mon, 16 Nov',
                  time: '4:00 PM',
                  status: BStatus.accepted,
                ),
              )),
      GalleryItem(
          'Mentor · Decline request',
          () => _AutoRun(
                child: RequestDetailsScreen(booking: _mb('b1')),
                onReady: (c) => showDeclineSheet(c, _mb('b1')),
              )),
      GalleryItem('Mentor · 11 Bookings (Upcoming)',
          () => _tabbed(const MentorBookingsTab(initial: 0), 'Bookings', _mt)),
      GalleryItem('Mentor · Bookings (Pending)',
          () => _tabbed(const MentorBookingsTab(initial: 1), 'Bookings', _mt)),
      GalleryItem('Mentor · Bookings (Past)',
          () => _tabbed(const MentorBookingsTab(initial: 2), 'Bookings', _mt)),
      GalleryItem('Mentor · Booking details', () {
        _mb('b2').ended = false;
        return MentorBookingDetails(booking: _mb('b2'));
      }),
      GalleryItem('Mentor · Meeting link',
          () => MeetingLinkScreen(booking: _mb('b2'))),
      GalleryItem(
          'Mentor · Mark as completed',
          () => MentorBookingDetails(
              booking: _mb('b2'), openCompletedSheet: true)),
      GalleryItem('Mentor · Time change request',
          () => TimeChangeScreen(booking: _mb('b2'))),
      GalleryItem('Mentor · Cancel session', () {
        _mb('b2').ended = false;
        return MentorBookingDetails(booking: _mb('b2'), openCancelSheet: true);
      }),
      GalleryItem('Mentor · 12 Chats',
          () => _tabbed(const MentorChatsTab(), 'Chats', _mt, dot: false)),
      GalleryItem('Mentor · 13 Chat',
          () => MentorChatScreen(thread: MentorStore.I.threads.value.first)),
      GalleryItem('Mentor · My reviews', () => const MyReviewsScreen()),
      GalleryItem('Mentor · 15 My profile',
          () => const MentorShell(initialTab: 3, showDot: false)),
      GalleryItem(
          'Mentor · Switch to Student mode',
          () => _AutoRun(
                child: const MentorShell(initialTab: 3, showDot: false),
                onReady: (c) => showSwitchToStudentSheet(c),
              )),
      GalleryItem('Mentor · My courses', () => const MyCoursesScreen()),
      GalleryItem('Mentor · Edit course',
          () => EditCourseScreen(course: MentorStore.I.courses.value[1])),
      GalleryItem('Mentor · Availability', () => const AvailabilityScreen()),
      GalleryItem(
          'Mentor · Add a slot',
          () => _AutoRun(
                child: const AvailabilityScreen(),
                onReady: (c) => showAddSlotSheet(c),
              )),
      GalleryItem(
          'Mentor · Notifications', () => const MentorNotificationsScreen()),
      GalleryItem('Mentor · Session notes (Past)',
          () => MentorSessionNotes(booking: _mb('b4'))),

      // =================================================================
      // Mentor settings (PDF page 27)
      // =================================================================
      GalleryItem(
          'Mentor settings · Settings', () => const MentorSettingsScreen()),
      GalleryItem('Mentor settings · Edit profile',
          () => const MentorEditProfileScreen()),
      GalleryItem('Mentor settings · Notification settings',
          () => const MentorNotificationSettings()),

      // =================================================================
      // Admin (PDF pages 28 and 29)
      // =================================================================
      GalleryItem('Admin · Mentor approvals',
          () => _tabbed(const AdminApprovalsTab(), 'Approvals', _at)),
      GalleryItem(
          'Admin · Review application',
          () => ReviewApplicationScreen(
              app: AdminStore.I.applications.value.first)),
      GalleryItem(
          'Admin · Reject reason',
          () => _AutoRun(
                child: ReviewApplicationScreen(
                    app: AdminStore.I.applications.value.first),
                onReady: (c) =>
                    showRejectSheet(c, AdminStore.I.applications.value.first),
              )),
      GalleryItem('Admin · Reports',
          () => _tabbed(const AdminReportsTab(), 'Reports', _at)),
      GalleryItem('Admin · Report details',
          () => ReportDetailsScreen(report: AdminStore.I.reports.value.first)),
      GalleryItem('Admin · Users (placeholder)',
          () => _tabbed(const AdminUsersTab(), 'Users', _at)),
    ];

/// A list of every screen in the app. Run with:
///   flutter run -t lib/main_gallery.dart
class GalleryScreen extends StatelessWidget {
  const GalleryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = galleryItems();
    return Scaffold(
      appBar: AppBar(
        title: Text('PrePeer Gallery (${items.length} screens)',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Pp.navy,
        foregroundColor: Colors.white,
      ),
      body: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (_, i) => ListTile(
          dense: true,
          leading: Container(
            width: 32,
            alignment: Alignment.center,
            child: Text('${i + 1}',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: Pp.muted)),
          ),
          title: Text(items[i].title,
              style:
                  const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500)),
          trailing: const Icon(Icons.chevron_right, size: 20, color: Pp.muted),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => items[i].build())),
        ),
      ),
    );
  }
}
