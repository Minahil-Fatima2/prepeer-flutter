import '../shared/report_screens.dart';
import 'package:flutter/material.dart';
import '../data/live_sync.dart';

import '../data/student_data.dart';
import '../auth/auth_service.dart';
import '../mentor/mentor_data.dart';
import '../mentor/mentor_profile.dart' show initialsOf;
import '../shared/settings_shared.dart';
import '../ui/pp.dart';
import '../widgets/program_picker_field.dart';

/// Bump this to refresh the Profile tab after editing the profile.
final ValueNotifier<int> studentProfileTick = ValueNotifier<int>(0);

// -------------------------------------------------------------- settings
class StudentSettingsScreen extends StatefulWidget {
  final AppUser user;
  const StudentSettingsScreen({super.key, required this.user});

  @override
  State<StudentSettingsScreen> createState() => _StudentSettingsScreenState();
}

class _StudentSettingsScreenState extends State<StudentSettingsScreen> {
  void _go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Future<void> _openIn() async {
    await showOpenAppInSheet(context);
    try {
      await AuthService.instance.setOpenIn(widget.user.id, AppPrefs.openIn);
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Widget _emailRow() => const SizedBox(
    height: 48,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('University email', style: TextStyle(fontFamily: Pp.font, fontSize: 15, color: Pp.ink)),
          PpChip('Verified',
              kind: ChipKind.green,
              fontSize: 11.5,
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final openLabel = const ['Last used', 'Student', 'Mentor'][AppPrefs.openIn];
    return PpScreen(
      backTitle: 'Settings',
      children: [
        settingsGroup('ACCOUNT', [
          settingsRow('Edit profile',
              onTap: () => _go(StudentEditProfileScreen(user: widget.user))),
          settingsRow('Change password',
              onTap: () => _go(ChangePasswordScreen(user: widget.user))),
          _emailRow(),
        ], first: true),
        settingsGroup('PREFERENCES', [
          settingsRow('Open app in', value: openLabel, onTap: _openIn),
          settingsRow('Notifications', onTap: () => _go(const StudentNotificationSettings())),
        ]),
        settingsGroup('PRIVACY AND SAFETY', [
          settingsRow('Blocked users', onTap: () => _go(const StudentBlockedScreen())),
          settingsRow('Report a problem', onTap: () => _go(const ReportProblemScreen())),
          settingsRow('My reports', onTap: () => _go(const MyReportsScreen())),
        ]),
        settingsGroup('ABOUT', [
          settingsRow('About PrePeer', onTap: () => _go(const AboutScreen())),
          settingsRow('Help and FAQ', onTap: () => _go(const HelpFaqScreen())),
          settingsRow('Terms and privacy', onTap: () => _go(const TermsScreen())),
        ]),
        settingsOutro(context, user: widget.user),
      ],
    );
  }
}

// ----------------------------------------------------------- edit profile
class StudentEditProfileScreen extends StatefulWidget {
  final AppUser user;
  const StudentEditProfileScreen({super.key, required this.user});

  @override
  State<StudentEditProfileScreen> createState() => _StudentEditProfileScreenState();
}

class _StudentEditProfileScreenState extends State<StudentEditProfileScreen> {
  late final _name = TextEditingController(text: StudentStore.I.name);
  late final _deptCtrl = TextEditingController(text: StudentStore.I.dept);
  late String _sem = StudentStore.I.semester;

  static const _sems = ['1', '2', '3', '4', '5', '6', '7', '8'];

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _deptCtrl.dispose();
    super.dispose();
  }

  void _pick(String title, List<String> items, String current, ValueChanged<String> done) {
    int sel = items.indexOf(current);
    if (sel < 0) sel = 0;
    showPpSheet<void>(context, (ctx) {
      return StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sheetTitle(title),
            PpRadioList(items: items, selected: sel, onSelect: (i) => setS(() => sel = i)),
            fullW(PrimaryBtn('Done', onTap: () {
              done(items[sel]);
              Navigator.pop(ctx);
            })),
          ],
        ),
      );
    });
  }

  Future<void> _save() async {
    final n = _name.text.trim();
    final dept = _deptCtrl.text.trim();
    if (n.length < 3) {
      ppSnack(context, 'Enter your full name.');
      return;
    }
    if (dept.isEmpty) {
      ppSnack(context, 'Select or enter your program / department.');
      return;
    }
    try {
      await AuthService.instance.updateProfile(
          userId: widget.user.id, name: n, dept: dept, semester: _sem);
    } catch (_) {}
    final s = StudentStore.I;
    s.name = n;
    s.dept = dept;
    s.semester = _sem;
    MentorStore.I.name = n;
    if (s.live) {
      MentorStore.I.department = dept;
      MentorStore.I.semester = _sem;
      MentorStore.I.touchProfile();
      LiveSync.I.saveProfile();
    }
    studentProfileTick.value++;
    if (!mounted) return;
    ppSnack(context, 'Profile saved.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const arrow = Icon(Icons.arrow_drop_down_rounded, size: 22, color: Pp.muted);
    return PpScreen(
      backTitle: 'Edit profile',
      fixedBottom: PrimaryBtn('Save changes', onTap: _save),
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: PpAvatar(initialsOf(_name.text), size: 84, font: 30, radius: 26),
          ),
        ),
        PpField(label: 'Full name', controller: _name),
        PpField(
            label: 'University email',
            text: widget.user.email,
            readOnly: true,
            bottom: 4),
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 12),
          child: Text("Your email can't be changed.", style: Pp.t(12.5, c: Pp.muted)),
        ),
        ProgramPickerField(controller: _deptCtrl),
        PpField(
          label: 'Semester',
          text: _sem,
          readOnly: true,
          suffix: arrow,
          onTap: () => _pick('Semester', _sems, _sem, (v) => setState(() => _sem = v)),
        ),
      ],
    );
  }
}

// ---------------------------------------------------- notification settings
class StudentNotificationSettings extends StatelessWidget {
  const StudentNotificationSettings({super.key});

  static const _rows = [
    ('Booking updates', 'When a tutor accepts or declines'),
    ('Messages', 'New chat messages'),
    ('Session reminders', '1 hour before a session'),
    ('Tips and news', 'Occasional product updates'),
  ];

  @override
  Widget build(BuildContext context) {
    final store = StudentStore.I;
    return PpScreen(
      backTitle: 'Notifications',
      children: [
        ValueListenableBuilder<List<bool>>(
          valueListenable: store.notifSettings,
          builder: (context, on, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PpCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < _rows.length; i++)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          border: i == 0
                              ? null
                              : const Border(top: BorderSide(color: Pp.line)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_rows[i].$1, style: Pp.t(15, w: FontWeight.w600)),
                                  Text(_rows[i].$2, style: Pp.t(12.5, c: Pp.muted)),
                                ],
                              ),
                            ),
                            PpToggle(
                              on: on[i],
                              onChanged: (v) {
                                final next = List<bool>.from(on);
                                next[i] = v;
                                store.notifSettings.value = next;
                              },
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
                child: Text('In Mentor mode this also covers new requests and reviews.',
                    style: Pp.t(13, c: Pp.muted)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------- blocked users
class StudentBlockedScreen extends StatelessWidget {
  const StudentBlockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Blocked users',
      children: [
        ValueListenableBuilder<List<String>>(
          valueListenable: StudentStore.I.blocked,
          builder: (context, names, _) {
            if (names.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(top: 30),
                child: Center(
                    child: Text('You have not blocked anyone.',
                        style: Pp.t(15, c: Pp.muted))),
              );
            }
            return Column(
              children: [
                for (final n in names)
                  PpCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        PpAvatar(initialsOf(n), size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n, style: Pp.t(14.5, w: FontWeight.w600)),
                              Text('Blocked', style: Pp.t(12.5, c: Pp.muted)),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 92,
                          child: OutBtn('Unblock',
                              kind: OutKind.blue,
                              height: 38,
                              fontSize: 13.5,
                              onTap: () => StudentStore.I.unblock(n)),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  'Blocked people cannot message you or book you, and you will not see them in search.',
                  textAlign: TextAlign.center,
                  style: Pp.t(13, c: Pp.muted),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}