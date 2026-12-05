# PrePeer: Firebase setup

PrePeer now uses Firebase project **first-project-deb73** (the same one as your "Firebase app").

| Part | Firebase service |
|---|---|
| Sign up, log in, log out | Firebase Authentication (Email/Password) |
| Verification email | Firebase Authentication (real email with a link) |
| Forgot password | Firebase Authentication (real email with a reset link) |
| Profile, role, mode, mentor status | Cloud Firestore `users/{uid}` |
| Mentor applications for the admin | Cloud Firestore `mentorApplications` |

sqflite is still in the project (`lib/database/db_helper.dart`) but no longer stores accounts.
All account code is in `lib/auth/auth_service.dart`.

## One-time steps in the Firebase console

Open <https://console.firebase.google.com> and choose **first-project-deb73**.

1. **Authentication > Sign-in method > Email/Password**: make sure it is **Enabled**.
2. **Firestore Database > Create database** (if you have not yet). Pick a location near you
   (for example `asia-south1`). Start in **production mode**.
3. **Firestore Database > Rules**: replace everything with the contents of `firestore.rules`
   (in this project folder) and press **Publish**.
4. **Create the admin account** (admins cannot sign up in the app):
   1. **Authentication > Users > Add user**: email `admin@prepeer.app` (or any email) and a password.
      Copy the **User UID** shown in the list.
   2. **Firestore Database > Data > Start collection** `users` (or open it if it exists).
      Add a document whose **Document ID is that UID**, with these fields:
      * `role` (string) = `admin`
      * `name` (string) = `PrePeer Admin`
      * `email` (string) = the admin email
   3. In the app: login screen > **Staff? Admin log in** > use that email and password.

   Do step 4.2 before the admin logs in for the first time. Otherwise the app creates a normal
   student profile for that account.

## Run

```bash
flutter pub get
flutter run
```

Android needs internet. The Android config file is already in place:
`android/app/google-services.json` and `lib/firebase_options.dart` (copied from your Firebase app).

## How the flows work now

* **Sign up** creates the Firebase account, saves the profile to Firestore and sends a
  verification email. Open the link in that email, then tap **I've verified my email** in the app.
  Check the spam folder if the email does not arrive.
* **Mentor sign up** (or Profile > Mentor mode > add a course) also sends a mentor application.
  The mentor waits for approval.
* **Admin > Approvals** shows the real applications from Firestore. **Approve** or **Reject**
  updates the application and the mentor's `mentorStatus`. The mentor sees the result the next
  time they log in or open the app.
* **Forgot password** sends Firebase's reset email. The new password is chosen on the page the
  link opens; then log in again.
* **Change password** (Settings) asks for the current password and updates it in Firebase.
* **Delete account** removes the Firestore profile and the Firebase account. If Firebase asks
  for a recent login, log out, log in again, and try once more.

## Still sample data

Tutors, courses, bookings, chats, reviews and admin reports are still sample data inside the
app. Moving them to Firestore is the next step.

## Common errors

| Message | Fix |
|---|---|
| "You are not allowed to do this. Check the Firestore rules." | Publish `firestore.rules` (step 3). |
| "Could not load applications" in Admin | The account's Firestore profile needs `role` = `admin` (step 4.2). |
| Wrong email or password on Admin log in | The account is not an admin, or the password is wrong. |
| No verification email | Check spam, or tap "Resend" on the Verify screen after the timer. |
