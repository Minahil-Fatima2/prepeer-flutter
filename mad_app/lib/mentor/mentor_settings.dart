import '../shared/report_screens.dart';
import 'package:flutter/material.dart';
import '../data/live_sync.dart';
import '../data/student_data.dart';
import '../student/student_settings.dart' show studentProfileTick;

import '../auth/auth_service.dart';
import '../shared/settings_shared.dart';
import '../ui/pp.dart';
import '../widgets/program_picker_field.dart';
import 'mentor_availability.dart';
import 'mentor_data.dart';
import 'mentor_profile.dart';

/// Settings (Mentor mode)
class MentorSettingsScreen extends StatelessWidget {
  final AppUser? user;
  const MentorSettingsScreen({super.key, this.user});

  void _go(BuildContext c, Widget w) =>
      Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Settings',
      children: [
        settingsGroup('ACCOUNT', [
          settingsRow('Edit profile', onTap: () => _go(context, const MentorEditProfileScreen())),
          settingsRow('Change password',
              onTap: () => _go(context, ChangePasswordScreen(user: user))),
        ], first: true),
        settingsGroup('MENTOR TOOLS', [
          settingsRow('Availability', onTap: () => _go(context, const AvailabilityScreen())),
          settingsRow('My courses', onTap: () => _go(context, const MyCoursesScreen())),
        ]),
        settingsGroup('PREFERENCES', [
          settingsRow('Open app in', value: 'Last used', onTap: () => showOpenAppInSheet(context)),
          settingsRow('Notifications',
              onTap: () => _go(context, const MentorNotificationSettings())),
        ]),
        settingsGroup('PRIVACY AND SAFETY', [
          settingsRow('Blocked users', onTap: () => _go(context, const BlockedUsersScreen())),
        ]),
        settingsGroup('ABOUT', [
          settingsRow('About PrePeer', onTap: () => _go(context, const AboutScreen())),
          settingsRow('Help and FAQ', onTap: () => _go(context, const HelpFaqScreen())),
          settingsRow('My reports', onTap: () => _go(context, const MyReportsScreen())),
          settingsRow('Terms and privacy', onTap: () => _go(context, const TermsScreen())),
        ]),
        settingsOutro(context, user: user),
      ],
    );
  }
}

/// Edit profile (Mentor)
class MentorEditProfileScreen extends StatefulWidget {
  const MentorEditProfileScreen({super.key});

  @override
  State<MentorEditProfileScreen> createState() => _MentorEditProfileScreenState();
}

class _MentorEditProfileScreenState extends State<MentorEditProfileScreen> {
  final store = MentorStore.I;
  late final _name = TextEditingController(text: store.name);
  late final _bio = TextEditingController(text: store.bio);
  late final _deptCtrl = TextEditingController(text: store.department);
  late String _sem = store.semester;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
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

  @override
  Widget build(BuildContext context) {
    const arrow = Icon(Icons.arrow_drop_down_rounded, size: 22, color: Pp.muted);
    return PpScreen(
      backTitle: 'Edit profile',
      fixedBottom: PrimaryBtn('Save changes', onTap: () {
        if (_name.text.trim().isEmpty) {
          ppSnack(context, 'Enter your name.');
          return;
        }
        final dept = _deptCtrl.text.trim();
        if (dept.isEmpty) {
          ppSnack(context, 'Select or enter your program / department.');
          return;
        }
        store.name = _name.text.trim();
        store.bio = _bio.text.trim();
        store.department = dept;
        store.semester = _sem;
        store.touchProfile();
        if (store.live) {
          final s = StudentStore.I;
          s.name = store.name;
          s.dept = store.department;
          s.semester = store.semester;
          studentProfileTick.value++;
          LiveSync.I.saveProfile();
        }
        Navigator.pop(context);
        ppSnack(context, 'Profile saved.');
      }),
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: PpAvatar(initialsOf(_name.text), size: 84, font: 30, radius: 26),
          ),
        ),
        PpField(label: 'Full name', controller: _name),
        ProgramPickerField(controller: _deptCtrl),
        PpField(
          label: 'Semester',
          text: _sem,
          suffix: arrow,
          onTap: () => _pick('Semester', const ['1', '2', '3', '4', '5', '6', '7', '8'], _sem,
              (v) => setState(() => _sem = v)),
        ),
        PpField(
          label: 'Short bio (shown to students)',
          controller: _bio,
          multiline: true,
          height: 90,
        ),
      ],
    );
  }
}

/// Notification settings (Mentor)
class MentorNotificationSettings extends StatelessWidget {
  const MentorNotificationSettings({super.key});

  static const _rows = [
    ('New requests', 'When a student asks for a session'),
    ('Time change requests', 'When a student proposes a new time'),
    ('Messages', 'New chat messages'),
    ('Session reminders', '1 hour before a session'),
    ('Reviews', 'When a student reviews you'),
  ];

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ValueListenableBuilder<List<bool>>(
      valueListenable: store.notifSettings,
      builder: (context, on, _) => PpScreen(
        backTitle: 'Notifications',
        children: [
          PpCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < _rows.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      border: i < _rows.length - 1
                          ? const Border(bottom: BorderSide(color: Pp.line))
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_rows[i].$1, style: Pp.t(15)),
                              Text(_rows[i].$2, style: Pp.t(12.5, c: Pp.muted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        PpToggle(
                          on: on[i],
                          onChanged: (v) {
                            final next = List<bool>.from(on)..[i] = v;
                            store.notifSettings.value = next;
                          },
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
