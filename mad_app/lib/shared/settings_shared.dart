import '../mentor/mentor_verification_service.dart' show PickedProofFile;
import 'report_screens.dart';

import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../data/live_sync.dart';

import '../auth/auth_service.dart';
import '../main.dart' show PrePeerFlow;
import '../ui/pp.dart';

/// Settings screens that are the same in Student and Mentor mode.
class AppPrefs {
  AppPrefs._();
  static int openIn = 0; // 0 last used, 1 student, 2 mentor
}

// ---------------------------------------------------------------- rows
Widget settingsGroup(String title, List<Widget> rows, {bool first = false}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(4, first ? 0 : 12, 4, 6),
          child: Text(
            title,
            style: Pp.t(12, w: FontWeight.w600, c: Pp.muted, ls: .7),
          ),
        ),
        PpCard(
          bottom: 0,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                Container(
                  decoration: BoxDecoration(
                    border: i < rows.length - 1
                        ? const Border(bottom: BorderSide(color: Pp.line))
                        : null,
                  ),
                  child: rows[i],
                ),
            ],
          ),
        ),
      ],
    );

Widget settingsRow(String label, {String? value, VoidCallback? onTap}) =>
    GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: Pp.t(15)),
              Text(
                value == null ? '›' : '$value ›',
                style: Pp.t(14, c: Pp.muted),
              ),
            ],
          ),
        ),
      ),
    );

/// Log out and Delete account links at the bottom of Settings.
Widget settingsOutro(BuildContext context, {AppUser? user}) => SizedBox(
  width: double.infinity,
  child: Column(
    children: [
      const SizedBox(height: 18),
      GestureDetector(
        onTap: () => showLogoutSheet(context),
        child: Text(
          'Log out',
          style: Pp.t(15, w: FontWeight.w600, c: Pp.red),
        ),
      ),
      const SizedBox(height: 22),
      OutBtn(
        'Delete my account',
        kind: OutKind.red,
        onTap: () => showDeleteAccountSheet(context, user: user),
      ),
      const SizedBox(height: 6),
      Text(
        'Removes your profile, bookings and chats for good.',
        textAlign: TextAlign.center,
        style: Pp.t(12.5, c: Pp.muted),
      ),
    ],
  ),
);

// ----------------------------------------------------------- navigation
void goToStart(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const PrePeerFlow()),
    (_) => false,
  );
}

Future<void> showLogoutSheet(BuildContext context) {
  return showPpSheet<void>(context, (ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sheetTitle('Log out?'),
        sheetPara("You'll need your email and password to log back in."),
        fullW(
          PrimaryBtn(
            'Log out',
            onTap: () async {
              Navigator.pop(ctx);
              try {
                await AuthService.instance.clearSession();
              } catch (_) {}
              if (context.mounted) goToStart(context);
            },
          ),
        ),
        const SizedBox(height: 10),
        fullW(OutBtn('Cancel', height: 52, onTap: () => Navigator.pop(ctx))),
      ],
    );
  });
}

Future<void> showDeleteAccountSheet(BuildContext context, {AppUser? user}) {
  final password = TextEditingController();
  return showPpSheet<void>(context, (ctx) {
    var busy = false;
    return StatefulBuilder(
      builder: (ctx, setS) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Delete your account?'),
          sheetPara(
            "This removes your profile, bookings and chats in both modes. Open sessions are cancelled. This can't be undone.",
          ),
          if (user != null && !user.isDemo)
            PpField(
              label: 'Type your password to confirm',
              controller: password,
              obscure: true,
            ),
          fullW(
            PrimaryBtn(
              busy ? 'Deleting…' : 'Delete account',
              color: Pp.red,
              onTap: busy
                  ? null
                  : () async {
                      if (user == null) {
                        Navigator.pop(ctx);
                        ppSnack(context, 'Demo mode: nothing was deleted.');
                        return;
                      }
                      if (user.isDemo) {
                        Navigator.pop(ctx);
                        ppSnack(
                          context,
                          'Demo accounts are protected and cannot be deleted.',
                        );
                        return;
                      }
                      if (password.text.isEmpty) {
                        ppSnack(context, 'Type your password first.');
                        return;
                      }
                      setS(() => busy = true);
                      try {
                        await AuthService.instance.deleteUser(
                          user.id,
                          password: password.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) goToStart(context);
                      } catch (e) {
                        setS(() => busy = false);
                        if (context.mounted) ppSnack(context, '$e');
                      }
                    },
            ),
          ),
          const SizedBox(height: 10),
          fullW(OutBtn('Cancel', height: 52, onTap: () => Navigator.pop(ctx))),
        ],
      ),
    );
  }).whenComplete(password.dispose);
}

Future<void> showOpenAppInSheet(BuildContext context) {
  int sel = AppPrefs.openIn;
  return showPpSheet<void>(context, (ctx) {
    return StatefulBuilder(
      builder: (ctx, setS) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Open app in'),
          sheetPara('Choose which mode PrePeer opens in after you log in.'),
          PpRadioList(
            items: const ['Last used mode', 'Student mode', 'Mentor mode'],
            selected: sel,
            onSelect: (i) => setS(() => sel = i),
          ),
          const SizedBox(height: 6),
          fullW(
            PrimaryBtn(
              'Done',
              onTap: () {
                AppPrefs.openIn = sel;
                Navigator.pop(ctx);
              },
            ),
          ),
        ],
      ),
    );
  });
}

// ------------------------------------------------------ change password
class ChangePasswordScreen extends StatefulWidget {
  final AppUser? user;
  const ChangePasswordScreen({super.key, this.user});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _cur = TextEditingController();
  final _new = TextEditingController();
  final _conf = TextEditingController();
  bool _s1 = false, _s2 = false, _s3 = false;
  bool _busy = false;

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _conf.dispose();
    super.dispose();
  }

  Widget _show(bool v, VoidCallback t) => GestureDetector(
    onTap: t,
    child: Text(v ? 'hide' : 'show', style: Pp.t(15, c: Pp.muted)),
  );

  Future<void> _save() async {
    if (_busy) return;
    if (_cur.text.isEmpty) {
      ppSnack(context, 'Enter your current password.');
      return;
    }
    if (_new.text.length < 8) {
      ppSnack(context, 'Use at least 8 characters.');
      return;
    }
    if (_new.text != _conf.text) {
      ppSnack(context, 'Passwords do not match.');
      return;
    }
    _busy = true;
    try {
      final u = widget.user;
      if (u != null) {
        final ok = await AuthService.instance.changePassword(
          userId: u.id,
          current: _cur.text,
          next: _new.text,
        );
        if (!mounted) return;
        if (!ok) {
          ppSnack(context, 'Your current password is wrong.');
          return;
        }
      }
      if (!mounted) return;
      Navigator.pop(context);
      ppSnack(context, 'Password updated.');
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Change password',
      fixedBottom: PrimaryBtn('Update password', onTap: _save),
      children: [
        PpField(
          label: 'Current password',
          controller: _cur,
          obscure: !_s1,
          suffix: _show(_s1, () => setState(() => _s1 = !_s1)),
        ),
        PpField(
          label: 'New password',
          controller: _new,
          obscure: !_s2,
          bottom: 6,
          suffix: _show(_s2, () => setState(() => _s2 = !_s2)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
          child: Text(
            'Use at least 8 characters.',
            style: Pp.t(12.5, c: Pp.muted),
          ),
        ),
        PpField(
          label: 'Confirm new password',
          controller: _conf,
          obscure: !_s3,
          suffix: _show(_s3, () => setState(() => _s3 = !_s3)),
        ),
      ],
    );
  }
}

// -------------------------------------------------------- blocked users
class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  late final List<(String, String, String)> _users = StudentStore.I.live
      ? [
          for (final n in StudentStore.I.blocked.value)
            (LiveSync.initials(n), n, 'Blocked'),
        ]
      : [
          ('HR', 'Hamza R.', 'Blocked 3 Nov'),
          ('UK', 'Umar K.', 'Blocked 28 Oct'),
        ];

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Blocked users',
      children: [
        if (_users.isEmpty)
          const PpEmpty(
            top: 40,
            icon: Icons.block_rounded,
            title: 'Nobody blocked',
            text: 'People you block are listed here.',
          ),
        for (final u in _users)
          PpCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                PpAvatar(u.$1),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.$2, style: Pp.t(15, w: FontWeight.w600)),
                      Text(u.$3, style: Pp.t(13, c: Pp.muted)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() {
                    _users.remove(u);
                    if (StudentStore.I.live) StudentStore.I.unblock(u.$2);
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: Pp.blue, width: 1.5),
                    ),
                    child: Text(
                      'Unblock',
                      style: Pp.t(14, w: FontWeight.w600, c: Pp.blue, h: 1.2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            "Blocked people can't message you or book you,\nand you won't see them in search.",
            textAlign: TextAlign.center,
            style: Pp.t(13.5, c: Pp.muted, h: 1.5),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------ report a problem
class ReportProblemScreen extends StatefulWidget {
  const ReportProblemScreen({super.key});

  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  int _sel = 0;
  bool _busy = false;
  final List<PickedProofFile> _files = [];
  static const _kinds = [
    "Something isn't working",
    'A booking problem',
    'Suggest an idea',
  ];

  Future<void> _send() async {
    if (_busy) return;
    if (_c.text.trim().isEmpty) {
      ppSnack(context, 'Tell us what happened first.');
      return;
    }
    setState(() => _busy = true);
    try {
      if (LiveSync.I.active) {
        LiveSync.I.submitReport(
          againstId: '',
          againstName: '',
          reason: _kinds[_sel],
          details: _c.text.trim(),
          proofUrls: await uploadAll(_files),
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      ppSnack(context, 'Thanks! We got your report.');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ppSnack(context, 'Could not send: $e');
      }
    }
  }

  late final _c = TextEditingController(
    text: StudentStore.I.live ? '' : 'The Join button did not open the link.',
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Report a problem',
      fixedBottom: PrimaryBtn(
        _busy ? 'Sending…' : 'Send',
        onTap: _busy ? null : _send,
      ),
      children: [
        PpRadioList(
          items: _kinds,
          selected: _sel,
          onSelect: (i) => setState(() => _sel = i),
        ),
        PpField(
          label: 'What happened?',
          controller: _c,
          multiline: true,
          height: 110,
        ),
        ScreenshotPicker(files: _files, onChanged: () => setState(() {})),
      ],
    );
  }
}

// ------------------------------------------------------------ help & FAQ
class HelpFaqScreen extends StatelessWidget {
  const HelpFaqScreen({super.key});

  static const _faq = [
    (
      'How do I book a session?',
      'Open Search, pick a tutor, choose a slot and a date, then send your request.',
    ),
    (
      'What does Verified mean?',
      'The tutor\'s university email is verified and an admin checked their grade against a transcript.',
    ),
    (
      'How do I become a mentor?',
      'Go to Profile, switch to Mentor mode, add a course you passed and upload your transcript.',
    ),
    (
      'How do I cancel or reschedule?',
      'Open the booking and choose Reschedule or Cancel session. Cancelling less than 2 hours before is marked as late.',
    ),
    (
      'Can I use both modes?',
      'Yes. One account works as Student and Mentor. Switch any time from Profile.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Help and FAQ',
      children: [
        Container(
          height: 54,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Pp.line),
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, size: 20, color: Pp.muted),
              const SizedBox(width: 10),
              Text('Search help', style: Pp.t(15, c: Pp.muted)),
            ],
          ),
        ),
        PpCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < _faq.length; i++)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(
                        _faq[i].$1,
                        style: Pp.t(17, w: FontWeight.w700),
                      ),
                      content: Text(
                        _faq[i].$2,
                        style: Pp.t(14.5, c: Pp.muted, h: 1.5),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      border: i < _faq.length - 1
                          ? const Border(bottom: BorderSide(color: Pp.line))
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(_faq[i].$1, style: Pp.t(14.5))),
                        Text('›', style: Pp.t(15, c: Pp.muted)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Still stuck?', style: Pp.t(15, w: FontWeight.w600)),
              Text(
                "Email support@prepeer.app and we'll reply within a day.",
                style: Pp.t(13.5, c: Pp.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------ terms & privacy
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Terms and privacy',
      children: [
        PpCard(
          child: Text.rich(
            TextSpan(
              style: Pp.t(13.5, h: 1.55),
              children: [
                TextSpan(
                  text: 'Terms of use\n',
                  style: Pp.t(15, w: FontWeight.w600, h: 1.55),
                ),
                const TextSpan(
                  text: 'PrePeer connects students with seniors from the same university. Sessions are free and happen between the people involved. Be respectful, show up on time, and only share accurate grades.\n\n',
                ),
                TextSpan(
                  text: 'Privacy\n',
                  style: Pp.t(15, w: FontWeight.w600, h: 1.55),
                ),
                const TextSpan(
                  text: 'We store your name, university email, courses and chats to run the app. We never sell your data. You can delete your account any time in Settings.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ about
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'About PrePeer',
      children: [
        PpCard(
          child: Column(
            children: [
              const SizedBox(height: 6),
              Text(
                'PrePeer',
                style: Pp.t(22, w: FontWeight.w800, c: Pp.navy),
              ),
              const SizedBox(height: 4),
              Text(
                'Campus peer mentorship. Find a senior who has already taken your course.',
                textAlign: TextAlign.center,
                style: Pp.t(13.5, c: Pp.muted, h: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PpCard(
          child: Column(
            children: [
              Text(
                'DEVELOPED BY',
                style: Pp.t(
                  12,
                  w: FontWeight.w700,
                  c: Pp.muted,
                ).copyWith(letterSpacing: 1),
              ),
              const SizedBox(height: 14),
              const _Developer(
                photo: 'assets/images/developer_ahmad.jpg',
                name: 'Ahmad Nawaz',
                roll: 'FA24-BCS-165',
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Divider(height: 1, color: Pp.line),
              ),
              const _Developer(
                photo: 'assets/images/developer.jpg',
                name: 'Minahil Fatima',
                roll: 'FA24-BCS-177',
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}

class _Developer extends StatelessWidget {
  final String photo;
  final String name;
  final String roll;
  const _Developer({required this.photo, required this.name, required this.roll});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Container(
            width: 132,
            height: 132,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Pp.navy, width: 3),
            ),
            child: ClipOval(
              child: Image.asset(
                photo,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.person_rounded, size: 64, color: Pp.navy),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(name, style: Pp.t(20, w: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(roll, style: Pp.t(14, w: FontWeight.w600, c: Pp.navy)),
        ],
      );
}
