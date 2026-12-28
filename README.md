<h1 align="center">PrePeer</h1>
<p align="center">A campus peer mentorship app where students book free one-to-one sessions with seniors.</p>
<p align="center"><b>Live web app:</b> <a href="https://first-project-deb73.web.app">first-project-deb73.web.app</a></p>

<h2>Problem</h2>
<p>Students who struggle with a course often don't know which senior can help, and arranging a session through informal messages is slow and unreliable.</p>

<h2>Solution</h2>
<p>PrePeer lets students find a mentor by course, request a time, chat, attend the session and leave a review, all in one app.</p>

<h2>Features</h2>

<h3>Student</h3>
<ul>
  <li>Search mentors by course and view their profiles</li>
  <li>Request, reschedule and cancel sessions, including same-day slots</li>
  <li>Chat with mentors and share images, videos and PDFs</li>
  <li>View session notes and attached files, and write private notes</li>
  <li>Write reviews and report problems</li>
</ul>

<h3>Mentor</h3>
<ul>
  <li>Apply to become a mentor and wait for admin approval</li>
  <li>Set weekly availability</li>
  <li>Accept, decline or propose a new time</li>
  <li>Add and share meeting links</li>
  <li>Share session notes with images, videos and PDFs</li>
</ul>

<h3>Admin</h3>
<ul>
  <li>Approve or reject mentor applications</li>
  <li>Handle reports and warn users</li>
</ul>

<h3>General</h3>
<ul>
  <li>Email sign-up and verification</li>
  <li>Notifications that open the related screen</li>
  <li>Chat stays open after a session ends</li>
</ul>

<h2>Tech Stack</h2>
<table>
  <tr><th>Area</th><th>Technology</th></tr>
  <tr><td>App</td><td>Flutter, Dart</td></tr>
  <tr><td>State management</td><td>GetX</td></tr>
  <tr><td>Authentication</td><td>Firebase Authentication</td></tr>
  <tr><td>Database</td><td>Cloud Firestore</td></tr>
  <tr><td>Local storage</td><td>SQLite (sqflite)</td></tr>
  <tr><td>File uploads</td><td>Cloudinary</td></tr>
  <tr><td>Notifications</td><td>Firebase Cloud Messaging, local notifications</td></tr>
  <tr><td>Hosting</td><td>Firebase Hosting</td></tr>
</table>

<h2>Getting Started</h2>
<p>You need the Flutter SDK installed. On Windows, turn on Developer Mode first.</p>
<pre><code>cd mad_app
flutter pub get
flutter run -d chrome</code></pre>
<p>Build the Android app:</p>
<pre><code>flutter build apk --release --android-skip-build-dependency-validation</code></pre>

<h2>Project Structure</h2>
<pre><code>mad_app/lib/
  admin/      admin screens
  auth/       sign-up, login, password reset
  data/       Firestore sync and app data
  mentor/     mentor screens
  student/    student screens
  services/   notifications
  shared/     widgets used by several roles
  ui/         theme and design components</code></pre>

<h2>Team</h2>
<table>
  <tr><th>Name</th><th>Roll No</th></tr>
  <tr><td>Ahmad Nawaz</td><td>FA24-BCS-165</td></tr>
  <tr><td>Minahil Fatima</td><td>FA24-BCS-177</td></tr>
</table>

<p><b>Course:</b> Mobile Application Development<br>
<b>Instructor:</b> Ali Sher Kashif</p>
