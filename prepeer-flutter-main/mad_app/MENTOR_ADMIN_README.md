# PrePeer: Mentor and Admin screens

All Mentor and Admin screens from `PrePeer_Complete_Flow.pdf` (pages 20 to 29), written in Flutter.
Your existing login, sign up, verify email and sqflite code is unchanged, except for the small
additions listed at the bottom.

## How to run

```bash
flutter pub get
flutter run                              # normal app (log in with a Mentor account)
flutter run -t lib/main_gallery.dart     # list of EVERY mentor + admin screen
```

* **Mentor:** sign up as a Mentor (or switch the tab on the login screen), verify, log in.
  You land on the Mentor dashboard (Dashboard, Bookings, Chats, Profile).
* **Admin:** on the login screen tap **"Staff? Admin log in"** (bottom). Log in with an admin
  account created in Firebase (see `FIREBASE_SETUP.md`). See `PROJECT_FLOW.md` for the full flow of the Student,
  Mentor and Admin sides.
* **Every screen in one list:** the gallery has 45 entries in PDF order, including the
  bottom sheets (Decline request, Mark as completed, Cancel session, Switch mode, Add a slot,
  Reject reason, and so on).

## Where the code is

| Folder | What is inside |
|---|---|
| `lib/ui/pp.dart` | Design kit: colors, Inter text styles, cards, chips, buttons, tab bar, sheets, fields |
| `lib/mentor/mentor_onboarding.dart` | Add course, Approval pending, Approved, Not approved |
| `lib/mentor/mentor_dashboard.dart` | Tutor dashboard, Dashboard (new mentor) |
| `lib/mentor/mentor_requests.dart` | Request details, Time clash, Decline request sheet |
| `lib/mentor/mentor_bookings.dart` | Bookings (Upcoming, Pending, Past), Booking details, Meeting link, Mark as completed, Time change request, Cancel session |
| `lib/mentor/mentor_chat.dart` | Chats, Chat, Session notes |
| `lib/mentor/mentor_reviews.dart` | My reviews |
| `lib/mentor/mentor_profile.dart` | My profile, Switch to Student mode, My courses, Edit course, Notifications |
| `lib/mentor/mentor_availability.dart` | Availability, Add a slot |
| `lib/mentor/mentor_settings.dart` | Settings, Edit profile, Notification settings |
| `lib/shared/settings_shared.dart` | Change password, Open app in, Blocked users, Report a problem, Help and FAQ, Terms and privacy, Delete account, Log out |
| `lib/admin/` | Mentor approvals, Review application, Reject reason, Reports, Report details, Users |
| `lib/gallery/gallery.dart` | The screen gallery |
| `lib/mentor/mentor_data.dart`, `lib/admin/admin_data.dart` | Sample data in memory (not sqflite yet) |
| `assets/fonts/` | Inter, the font used in the PDF |

## How it was checked

* `flutter analyze`: no issues.
* Every screen was rendered with the Inter font at 390 and 360 px wide and compared side by side
  with the PDF. No layout overflow.
* `flutter test`: tapping through the Mentor flow (accept, decline, time change, add link,
  mark completed, chat, availability) and the Admin flow (approve, reject, report) passes.
  Run `flutter test test/render_test.dart` to regenerate the screen images into `out/`.

## Decisions where the PDF was silent (please read)

1. **Blue chips.** "Time change asked" and "Time change" are drawn as blue chips. In the PDF
   they appear as plain text because of a styling slip in the PDF itself.
2. **Notifications screen** (the list) has no entry point in the PDF's mentor flow (there is no
   bell on the dashboard). It is in the gallery; hook it to a bell when you decide where it goes.
3. **Users tab** (Admin) is in the PDF's tab bar but has no screen. It shows a simple placeholder.
4. **Session notes** is a student screen in the PDF. The "Session notes" button on Past mentor
   bookings opens a mentor version of the same layout (notes shared with the student, a file, and
   private notes).
5. **Mark as completed.** Booking details shows "Add meeting link" until a link exists, then
   "Mark as completed" (the PDF screens do not say when the session ends).
6. **Reschedule** (mentor) uses the phone's date and time pickers. **Suggest another time**
   (time change request) asks for a typed suggestion. Neither has its own screen in the PDF.
7. **Delete course** asks for a confirmation dialog first.
8. Accounts now use Firebase (see `FIREBASE_SETUP.md`); sqflite is kept but not used for accounts. Everything else uses sample
   data in memory, so it resets when the app restarts. Approving or rejecting "Ahmad Ali" in the
   Admin screens updates the mentor's approval state during the same run.

## Small changes to existing files

* `lib/screens/dashboard_screen.dart`: a `mentor` account opens `MentorShell`, an `admin` account
  opens `AdminShell`. Students still see your original dashboard.
* `lib/database/db_helper.dart`: added `changePassword` and `deleteUser`.
* `pubspec.yaml`: added the Inter font.
