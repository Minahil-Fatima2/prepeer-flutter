import 'admin_service.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/auth_service.dart';
import '../mentor/mentor_data.dart';
import '../shared/settings_shared.dart';
import '../ui/pp.dart';
import 'admin_data.dart';

/// Admin mode: Approvals, Reports, Users.
class AdminShell extends StatefulWidget {
  final int initialTab;
  const AdminShell({super.key, this.initialTab = 0});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late int _tab = widget.initialTab;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    if (!AuthService.instance.isSignedIn) return;
    AdminStore.I.loadFromFirebase().catchError((Object e) {
      if (mounted) {
        ppSnack(context, 'Could not load. Publish the latest firestore.rules. ($e)');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pp.bg,
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: const [
                AdminApprovalsTab(),
                AdminReportsTab(),
                AdminUsersTab(),
              ],
            ),
          ),
          PpTabBar(
            items: const ['Approvals', 'Reports', 'Users'],
            active: _tab,
            onTap: (i) {
              setState(() => _tab = i);
              _reload();
            },
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------- approvals
class AdminApprovalsTab extends StatefulWidget {
  final int initial;
  const AdminApprovalsTab({super.key, this.initial = 0});

  @override
  State<AdminApprovalsTab> createState() => _AdminApprovalsTabState();
}

class _AdminApprovalsTabState extends State<AdminApprovalsTab> {
  late int _seg = widget.initial;
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing || !AuthService.instance.isSignedIn) return;
    setState(() => _refreshing = true);
    try {
      await AdminStore.I.loadFromFirebase();
    } catch (e) {
      if (mounted) ppSnack(context, 'Could not refresh: $e');
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.I;
    return ValueListenableBuilder<List<MentorApplication>>(
      valueListenable: store.applications,
      builder: (context, apps, _) {
        final want = [AppStatus.pending, AppStatus.approved, AppStatus.rejected][_seg];
        final list = apps.where((a) => a.status == want).toList();
        return PpScreen(
          title: 'Mentor approvals',
          titleTrailing: IconButton(
            tooltip: 'Refresh applications',
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, color: Pp.ink),
            onPressed: _refreshing ? null : _refresh,
          ),
          children: [
            PpSeg(
              items: const ['Pending', 'Approved', 'Rejected'],
              selected: _seg,
              onChanged: (i) => setState(() => _seg = i),
            ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text('Nothing here yet', style: Pp.t(15, c: Pp.muted)),
                ),
              ),
            for (final a in list)
              PpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(a.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: Pp.t(16, w: FontWeight.w600)),
                              ),
                              if (a.isDemo) ...[
                                const SizedBox(width: 6),
                                const PpChip('DEMO',
                                    kind: ChipKind.yellow, fontSize: 10.5),
                              ],
                            ],
                          ),
                        ),
                        Text(a.ago, style: Pp.t(12, c: Pp.muted)),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 2, bottom: 8),
                      child: Text(
                          '${a.dept} · Semester ${a.semester}${a.cgpa.isNotEmpty ? ' · CGPA ${a.cgpa}' : ''}',
                          style: Pp.t(13, c: Pp.muted)),
                    ),
                    PpChip('${a.courseName} · Grade ${a.grade}',
                        kind: ChipKind.blue, fontSize: 12),
                    if (a.status == AppStatus.pending) ...[
                      const SizedBox(height: 12),
                      fullW(OutBtn('Review',
                          kind: OutKind.blue,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => ReviewApplicationScreen(app: a))))),
                    ] else if (a.status == AppStatus.rejected && a.reason != null) ...[
                      const SizedBox(height: 8),
                      Text('Reason: ${a.reason}', style: Pp.t(13, c: Pp.muted)),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Review application
class ReviewApplicationScreen extends StatelessWidget {
  final MentorApplication app;
  const ReviewApplicationScreen({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Application',
      fixedBottom: btnRow([
        OutBtn('Approve', kind: OutKind.success, height: 56, fontSize: 16, onTap: () async {
          final messenger = ScaffoldMessenger.of(context);
          final nav = Navigator.of(context);
          try {
            await AuthService.instance.decideApplication(app, approved: true);
            app.status = AppStatus.approved;
            AdminStore.I.touchApps();
            if (app.name == MentorStore.I.name) {
              MentorStore.I.approval.value = Approval.approved;
            }
            if (nav.canPop()) nav.pop();
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                  content: Text('${app.name} approved. The mentor is notified.')));
          } catch (e) {
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text('Could not save: $e')));
          }
        }),
        OutBtn('Reject',
            kind: OutKind.red,
            height: 56,
            fontSize: 16,
            onTap: () => showRejectSheet(context, app)),
      ]),
      children: [
        PpCard(
          child: Row(
            children: [
              PpAvatar(app.initials),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.name, style: Pp.t(17, w: FontWeight.w600)),
                    Text('${app.roll} · ${app.dept} · Semester ${app.semester}',
                        style: Pp.t(13, c: Pp.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(app.courseName, style: Pp.t(15, w: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                  'Claimed grade: ${app.grade} · Teacher: ${app.teacher}${app.cgpa.isNotEmpty ? ' · CGPA: ${app.cgpa}' : ''}',
                  style: Pp.t(13, c: Pp.muted)),
              if (app.bio.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Expertise & bio', style: Pp.t(12, w: FontWeight.w600, c: Pp.muted)),
                const SizedBox(height: 2),
                Text(app.bio, style: Pp.t(13.5)),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Transcript / Result proof', style: Pp.t(13, c: Pp.muted)),
              if (app.isDemo)
                const PpChip('DEMO SAMPLE', kind: ChipKind.yellow, fontSize: 10.5),
            ],
          ),
        ),
        _ProofPreviewCard(app: app),
      ],
    );
  }
}

/// Reject reason (bottom sheet)
Future<void> showRejectSheet(BuildContext context, MentorApplication app) {
  int sel = 0;
  final nav = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  const reasons = [
    'Transcript image unreadable',
    "Grade doesn't match transcript",
    'Course not on transcript',
    'Other',
  ];
  const banner = [
    'the transcript image was unreadable',
    "the grade doesn't match the transcript",
    'the course is not on the transcript',
    'of another reason',
  ];
  return showPpSheet<void>(context, (ctx) {
    return StatefulBuilder(
      builder: (ctx, setS) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sheetTitle('Reject this application?'),
          sheetPara('The student sees the reason and can submit again.'),
          PpRadioList(items: reasons, selected: sel, onSelect: (i) => setS(() => sel = i)),
          fullW(PrimaryBtn('Reject', color: Pp.red, onTap: () async {
            try {
              await AuthService.instance.decideApplication(app,
                  approved: false, reason: reasons[sel], bannerReason: banner[sel]);
              app.status = AppStatus.rejected;
              app.reason = reasons[sel];
              AdminStore.I.touchApps();
              if (app.name == MentorStore.I.name) {
                MentorStore.I.approval.value = Approval.rejected;
                MentorStore.I.rejectReason = banner[sel];
              }
              if (ctx.mounted) Navigator.pop(ctx);
              if (nav.canPop()) nav.pop();
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text('${app.name} was rejected.')));
            } catch (e) {
              messenger
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text('Could not save: $e')));
            }
          })),
          const SizedBox(height: 10),
          fullW(OutBtn('Cancel', height: 52, onTap: () => Navigator.pop(ctx))),
        ],
      ),
    );
  });
}

// ------------------------------------------------------------- reports
class AdminReportsTab extends StatefulWidget {
  final int initial;
  const AdminReportsTab({super.key, this.initial = 0});

  @override
  State<AdminReportsTab> createState() => _AdminReportsTabState();
}

class _AdminReportsTabState extends State<AdminReportsTab> {
  late int _seg = widget.initial;

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.I;
    return ValueListenableBuilder<List<UserReport>>(
      valueListenable: store.reports,
      builder: (context, all, _) {
        final list = all.where((r) => r.resolved == (_seg == 1)).toList();
        return PpScreen(
          title: 'Reports',
          children: [
            PpSeg(
              items: const ['Open', 'Resolved'],
              selected: _seg,
              onChanged: (i) => setState(() => _seg = i),
            ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text(_seg == 0 ? 'No open reports' : 'Nothing resolved yet',
                      style: Pp.t(15, c: Pp.muted)),
                ),
              ),
            for (final r in list)
              PpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(r.reason, style: Pp.t(15, w: FontWeight.w600)),
                        Text(r.ago, style: Pp.t(12, c: Pp.muted)),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 2, bottom: 10),
                      child: Text(
                          'Reported by ${r.by} · Against ${r.against}'
                          '${r.proofUrls.isEmpty ? '' : ' · ${r.proofUrls.length} screenshot${r.proofUrls.length == 1 ? '' : 's'}'}'
                          '${r.proofRequested ? ' · Waiting for proof' : ''}',
                          style: Pp.t(13, c: Pp.muted)),
                    ),
                    if (r.resolved)
                      Text('Outcome: ${r.outcome}', style: Pp.t(13, c: Pp.muted))
                    else
                      fullW(OutBtn('Review',
                          kind: OutKind.blue,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => ReportDetailsScreen(report: r))))),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Report details: proof, then warn, block, ask for proof or dismiss.
class ReportDetailsScreen extends StatefulWidget {
  final UserReport report;
  const ReportDetailsScreen({super.key, required this.report});

  @override
  State<ReportDetailsScreen> createState() => _ReportDetailsScreenState();
}

class _ReportDetailsScreenState extends State<ReportDetailsScreen> {
  UserReport get r => widget.report;
  bool _busy = false;

  /// Saves to Firestore (real reports) and then updates the list.
  Future<void> _act(Future<void> Function(AdminService admin) save, VoidCallback local,
      String message) async {
    if (_busy) return;
    _busy = true;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    try {
      if (r.id.isNotEmpty) await save(AdminService());
      local();
      AdminStore.I.touchReports();
      if (nav.canPop()) nav.pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Could not save: $e')));
    } finally {
      _busy = false;
    }
  }

  void _resolve(Future<void> Function(AdminService) save, String outcome, String message) =>
      _act(save, () {
        r.resolved = true;
        r.outcome = outcome;
      }, message);

  Future<void> _confirmBlock() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Block ${r.against}?', style: Pp.t(18, w: FontWeight.w700)),
        content: Text(
            'They can no longer use PrePeer and their open sessions are cancelled. You can unblock them in Users.',
            style: Pp.t(14.5, c: Pp.muted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Block')),
        ],
      ),
    );
    if (ok == true && mounted) {
      _resolve((a) => a.block(r), 'Blocked', '${r.against} was blocked.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = r.id.isEmpty || r.againstId.isNotEmpty;
    return PpScreen(
      backTitle: 'Report',
      fixedBottom: r.resolved
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (person)
                  btnRow([
                    OutBtn('Warn user',
                        kind: OutKind.blue,
                        onTap: () => _resolve(
                            (a) => a.warn(r), 'Warning sent', '${r.against} was warned.')),
                    OutBtn('Block user', kind: OutKind.red, onTap: _confirmBlock),
                  ])
                else
                  fullW(OutBtn('Mark as solved',
                      kind: OutKind.blue,
                      onTap: () => _resolve(
                          (a) => a.dismiss(r), 'Dismissed', 'Report closed.'))),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    GestureDetector(
                      onTap: () => _act((a) => a.requestProof(r),
                          () => r.proofRequested = true, 'Asked ${r.by} to send proof.'),
                      child: Text('Ask for proof',
                          style: Pp.t(15, w: FontWeight.w600, c: Pp.blue)),
                    ),
                    GestureDetector(
                      onTap: () => _resolve(
                          (a) => a.dismiss(r), 'Dismissed', 'Report dismissed.'),
                      child: Text('Dismiss report',
                          style: Pp.t(15, w: FontWeight.w600, c: Pp.muted)),
                    ),
                  ],
                ),
              ],
            ),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.reason, style: Pp.t(16, w: FontWeight.w600)),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 10),
                child: Text('Reported by ${r.by} · ${r.ago}', style: Pp.t(13, c: Pp.muted)),
              ),
              InfoRow('Against', r.against),
              InfoRow('Session', r.session),
              InfoRow('Past reports', r.past),
            ],
          ),
        ),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Details', style: Pp.t(13, c: Pp.muted)),
              Text(r.details, style: Pp.t(14)),
            ],
          ),
        ),
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Proof', style: Pp.t(13, c: Pp.muted)),
              if (r.proofUrls.isEmpty)
                Text(
                    r.proofRequested
                        ? 'You asked for proof. Waiting for ${r.by}.'
                        : 'No screenshot attached.',
                    style: Pp.t(14)),
              for (final url in r.proofUrls)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: GestureDetector(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => _ProofViewer(url: url))),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        url,
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          height: 80,
                          alignment: Alignment.center,
                          color: const Color(0xFFFEF2F2),
                          child: Text('Could not load the screenshot.',
                              style: Pp.t(13, c: Pp.red)),
                        ),
                      ),
                    ),
                  ),
                ),
              if (r.proofUrls.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Tap a picture to view it full screen.',
                      style: Pp.t(12.5, c: Pp.muted)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProofViewer extends StatelessWidget {
  final String url;
  const _ProofViewer({required this.url});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Proof')),
        body: Center(
          child: InteractiveViewer(
            maxScale: 5,
            child: Image.network(url,
                errorBuilder: (_, _, _) => const Text('Could not load the screenshot.',
                    style: TextStyle(color: Colors.white))),
          ),
        ),
      );
}

// --------------------------------------------------------------- users
class AdminUsersTab extends StatelessWidget {
  const AdminUsersTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<AdminUserRecord>>(
      valueListenable: AdminStore.I.users,
      builder: (context, list, _) {
        return PpScreen(
          title: 'Users',
          children: [
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 30, bottom: 10),
                child: Center(child: Text('No users yet', style: Pp.t(15, c: Pp.muted))),
              ),
            for (final u in list)
              PpCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(u.name.isEmpty ? u.email : u.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: Pp.t(15.5, w: FontWeight.w600)),
                              ),
                              if (u.isDemo) ...[
                                const SizedBox(width: 6),
                                const PpChip('DEMO',
                                    kind: ChipKind.yellow, fontSize: 10.5),
                              ],
                              if (u.role == 'admin') ...[
                                const SizedBox(width: 6),
                                const PpChip('ADMIN',
                                    kind: ChipKind.blue, fontSize: 10.5),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(u.email, style: Pp.t(12.5, c: Pp.muted)),
                          const SizedBox(height: 4),
                          Text(
                            '${u.dept.isEmpty ? 'General' : u.dept}'
                            '${u.semester.isNotEmpty ? ' · Sem ${u.semester}' : ''}'
                            ' · Mentor: ${u.mentorStatus}',
                            style: Pp.t(12.5, c: Pp.muted),
                          ),
                          if (u.mentorStatus == 'pending')
                            Text('Approve in Approvals so students can see them.',
                                style: Pp.t(12.5, c: Pp.blue)),
                          if (u.warnings > 0 || u.banned)
                            Text(
                                u.banned
                                    ? 'Blocked'
                                    : '${u.warnings} warning${u.warnings == 1 ? '' : 's'}',
                                style: Pp.t(12.5, w: FontWeight.w600, c: Pp.red)),
                        ],
                      ),
                    ),
                    if (u.banned)
                      TextButton(
                        onPressed: () async {
                          try {
                            await AdminService().unblockUser(u.id);
                            await AdminStore.I.loadFromFirebase();
                            if (context.mounted) ppSnack(context, '${u.name} unblocked.');
                          } catch (e) {
                            if (context.mounted) ppSnack(context, 'Could not save: $e');
                          }
                        },
                        child: const Text('Unblock'),
                      ),
                    if (u.isDemo || u.role == 'admin')
                      IconButton(
                        tooltip: u.isDemo
                            ? 'Demo record protected'
                            : 'Admin account protected',
                        icon: const Icon(Icons.lock_outline,
                            size: 20, color: Pp.muted),
                        onPressed: () => ppSnack(
                          context,
                          u.isDemo
                              ? 'Demo records are protected and cannot be deleted.'
                              : 'The admin account cannot be deleted.',
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            fullW(OutBtn('Log out',
                kind: OutKind.red, onTap: () => showLogoutSheet(context))),
          ],
        );
      },
    );
  }
}

class _ProofPreviewCard extends StatelessWidget {
  final MentorApplication app;
  const _ProofPreviewCard({required this.app});

  static const _bars = [90, 70, 80, 60, 85, 55, 75, 65];

  bool get _isImage {
    final mime = (app.proofMimeType ?? '').toLowerCase();
    final name = (app.proofFileName ?? '').toLowerCase();
    return mime.startsWith('image/') ||
        name.endsWith('.png') ||
        name.endsWith('.jpg') ||
        name.endsWith('.jpeg');
  }

  Future<void> _openProof(BuildContext context) async {
    final url = app.proofUrl;
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) ppSnack(context, 'Could not open proof link.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRealUrl = app.proofUrl != null && app.proofUrl!.isNotEmpty;
    if (hasRealUrl) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Pp.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _isImage
                      ? Icons.image_outlined
                      : Icons.picture_as_pdf_outlined,
                  color: Pp.blue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    app.proofFileName ?? 'Uploaded proof',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Pp.t(14, w: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (_isImage || app.proofUrl!.contains('cloudinary.com')) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  app.proofUrl!,
                  height: 210,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: 210,
                      width: double.infinity,
                      color: const Color(0xFFF3F4F6),
                      alignment: Alignment.center,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(strokeWidth: 2.5),
                          SizedBox(height: 10),
                          Text('Loading transcript image...'),
                        ],
                      ),
                    );
                  },
                  errorBuilder: (_, _, _) => Container(
                    height: 120,
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.broken_image_outlined,
                            color: Pp.red, size: 28),
                        const SizedBox(height: 6),
                        Text('Could not load transcript image.',
                            style: Pp.t(13, c: Pp.red)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            fullW(OutBtn('Open full proof',
                kind: OutKind.blue, onTap: () => _openProof(context))),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: 230,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Pp.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (app.proofFileName != null && app.proofFileName!.isNotEmpty) ...[
            Text(app.proofFileName!, style: Pp.t(12.5, w: FontWeight.w600, c: Pp.muted)),
            const SizedBox(height: 10),
          ],
          for (final w in _bars.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FractionallySizedBox(
                widthFactor: w / 100,
                child: Container(
                  height: 9,
                  decoration: BoxDecoration(
                      color: const Color(0xFFE9ECF3),
                      borderRadius: BorderRadius.circular(5)),
                ),
              ),
            ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
                color: const Color(0xFFFDEFC4),
                borderRadius: BorderRadius.circular(8)),
            child: Text('${app.code}   ${app.grade}',
                style: Pp.t(13, w: FontWeight.w600, c: const Color(0xFF9A5A00))),
          ),
        ],
      ),
    );
  }
}
