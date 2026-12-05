# PrePeer: project flow and how to open every screen

## 1. Start of the app (everyone)

```
Splash (2.5 s)  ->  Onboarding  ->  "Continue with University Email"  ->  Sign up
                                  \-> "Already have an account? Log in"  ->  Log in
```

* **Sign up** has "Start as: Student / Mentor", then step 2:
  * Student: department, semester, roll number, accept terms.
  * Mentor: first course, grade, transcript proof, accept terms.
* **Verify email**: open the link in the email Firebase sends, then tap "I've verified my email". A mentor sign-up then waits for approval
  ("Waiting for approval" screen). A student goes straight into the app.
* **Log in** (email + password) opens the app. If you are already logged in, the app skips the login
  screen after the splash.
* **Forgot password** on the login screen: Forgot password -> Check your email -> Set new password
  -> Password updated -> Log in.

The account decides what you see after login:

| Account | Opens |
|---|---|
| Normal account (student, or student who is also a mentor) | Student mode, or Mentor mode if approved and it was your last mode |
| Admin account | The Admin panel |

## 2. Student point of view

**How to get there:** Sign up as Student (or log in with a student account). Student email must end
with `@students.cuisahiwal.edu.pk`.

Bottom bar: **Home, Search, Bookings, Chats, Profile**.

| Where | What you can open |
|---|---|
| **Home** | Bell icon: Notifications. Popular courses and top tutors: Course detail, Tutor profile (Verified or Unverified), then "Request a session" and Request sent |
| **Search** | Search box and filters, "No tutors found" state |
| **Bookings** | Upcoming / Pending / Past. Tap a booking: Booking details (Join, Message, Reschedule, Cancel session), "Did the session happen?", Session notes, Write a review |
| **Chats** | Chat list (and empty state), open a chat, chat menu: Report or Block |
| **Profile** | Settings (top right), mode switch, "Become a mentor" |
| Profile > **Settings** | Edit profile, Change password, Notification settings, Open app in, Blocked users, Report a problem, Help and FAQ, Terms and privacy, Delete account, Log out |

## 3. Mentor point of view

**How to get there:** every account can become a mentor.

1. Either sign up as **Mentor** (step 2 asks for a course and transcript), or, as a student, go to
   **Profile > Mentor mode** and follow "Become a mentor" (add a course, upload transcript).
2. The app shows **Waiting for approval** until an admin approves you.
3. After approval the **Student mode | Mentor mode** switch on Profile works. Switching asks for
   confirmation.

Bottom bar in Mentor mode: **Dashboard, Bookings, Chats, Profile**.

| Where | What you can open |
|---|---|
| **Dashboard** | Incoming requests: Request details, Accept, Decline (with reason), Time clash warning. "New mentor" dashboard until availability is set. "+ Add course" |
| **Bookings** | Upcoming / Pending / Past. Booking details: Add meeting link, Mark as completed, Reschedule, Cancel session. Pending: Time change request. Past: View review, Session notes |
| **Chats** | Chat list and Chat |
| **Profile** | My reviews, My courses (Edit course), Availability (Add a slot), Edit profile, Blocked users, Log out, Settings (top right), switch to Student mode |
| Profile > **Settings** | Edit profile, Change password, Availability, My courses, Open app in, Notification settings, Blocked users, Help and FAQ, Terms and privacy, Log out, Delete account |

## 4. Admin point of view

**How to get there (new):**

1. On the **Log in** screen, tap **"Staff? Admin log in"** at the very bottom (under "Create an account").
2. The grey **Admin log in** screen opens.
3. Log in with an admin account. Create it once in the Firebase console
   (see `FIREBASE_SETUP.md`, step 4).
4. Use "Not staff? Student and mentor log in" at the bottom to go back.

Admins cannot sign up in the app. An admin is a Firebase account whose Firestore profile has
`role` = `admin`.

Bottom bar: **Approvals, Reports, Users**.

| Where | What you can open |
|---|---|
| **Approvals** | Pending / Approved / Rejected. "Review" a mentor application: transcript, Approve, or Reject (choose a reason) |
| **Reports** | Open / Resolved. "Review" a report: Warn user, Suspend, Dismiss report |
| **Users** | Placeholder (no design yet) and **Log out** |

Note: Approvals come from Firestore when a real admin is logged in, and approving or rejecting
updates the mentor's status in Firebase. Reports are still sample data. The gallery shows sample
applications.

## 5. See any screen quickly (for review or marking)

```bash
flutter run -t lib/main_gallery.dart
```

The gallery lists every Student, Mentor and Admin screen, including bottom sheets. Tap one to open it
(no login needed).

## 6. Quick test route

1. Run `flutter run`. Sign up as Student with a `@students.cuisahiwal.edu.pk` email, verify, and explore the Student tabs.
2. Profile > switch to Mentor mode > add a course > "Waiting for approval".
3. Log out. On the login screen tap **Staff? Admin log in** and log in as admin.
4. Approvals > Review > Approve or Reject (real applications from Firestore). Reports > Review > Dismiss. Users > Log out.
