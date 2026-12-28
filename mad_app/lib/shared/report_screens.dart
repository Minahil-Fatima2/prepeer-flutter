import 'package:flutter/material.dart';

import '../data/live_sync.dart';
import '../mentor/mentor_verification_service.dart';
import '../ui/pp.dart';

/// Picks and uploads screenshots for reports (tests replace these two).
class ReportProof {
  static const max = 3;

  static Future<PickedProofFile?> Function() pick =
      () => MentorVerificationService.instance.pickProofFile();

  static Future<String> Function(PickedProofFile file) upload = (file) async =>
      (await MentorVerificationService.instance.uploadProof(file, folder: 'reports')).url;
}

/// "Add screenshot" card with the chosen files.
class ScreenshotPicker extends StatelessWidget {
  final List<PickedProofFile> files;
  final VoidCallback onChanged;
  const ScreenshotPicker({super.key, required this.files, required this.onChanged});

  Future<void> _add(BuildContext context) async {
    if (files.length >= ReportProof.max) {
      ppSnack(context, 'You can attach up to ${ReportProof.max} screenshots.');
      return;
    }
    try {
      final f = await ReportProof.pick();
      if (f == null) return;
      files.add(f);
      onChanged();
    } catch (e) {
      if (context.mounted) ppSnack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PpCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Proof (screenshot)', style: Pp.t(15, w: FontWeight.w600)),
          Text('Send us proof of the misbehaviour, for example a photo of the chat.',
              style: Pp.t(12.5, c: Pp.muted)),
          for (final f in List<PickedProofFile>.of(files))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(f.bytes,
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.image_outlined, size: 40, color: Pp.muted)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${f.name} · ${f.formattedSize}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Pp.t(13)),
                  ),
                  GestureDetector(
                    onTap: () {
                      files.remove(f);
                      onChanged();
                    },
                    child: const Icon(Icons.close_rounded, size: 20, color: Pp.muted),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          OutBtn('+ Add screenshot', kind: OutKind.blue, onTap: () => _add(context)),
        ],
      ),
    );
  }
}

/// Uploads the screenshots; returns their links.
Future<List<String>> uploadAll(List<PickedProofFile> files) async =>
    [for (final f in files) await ReportProof.upload(f)];

/// Report a person (used for tutors and for students).
class ReportPersonScreen extends StatefulWidget {
  final String name;
  final String userId; // empty for sample data
  final String session;
  const ReportPersonScreen(
      {super.key, required this.name, this.userId = '', this.session = ''});

  @override
  State<ReportPersonScreen> createState() => _ReportPersonScreenState();
}

class _ReportPersonScreenState extends State<ReportPersonScreen> {
  static const _reasons = [
    'Inappropriate messages',
    "Didn't show up",
    'Fake grades or profile',
    'Spam',
    'Something else',
  ];
  int _sel = 1;
  bool _busy = false;
  final _details = TextEditingController();
  final List<PickedProofFile> _files = [];

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!LiveSync.I.active || widget.userId.isEmpty) {
      ppSnack(context, 'Report sent. Thank you.');
      Navigator.pop(context);
      return;
    }
    setState(() => _busy = true);
    try {
      final urls = await uploadAll(_files);
      LiveSync.I.submitReport(
        againstId: widget.userId,
        againstName: widget.name,
        reason: _reasons[_sel],
        details: _details.text.trim(),
        session: widget.session,
        proofUrls: urls,
      );
      if (!mounted) return;
      ppSnack(context, 'Report sent to the admin. Thank you.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ppSnack(context, 'Could not send: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      backTitle: 'Report',
      fixedBottom: PrimaryBtn(_busy ? 'Sending…' : 'Submit report',
          onTap: _busy ? null : _submit),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text('Tell us what happened with ${widget.name}. We review every report.',
              style: Pp.t(14.5, c: Pp.muted)),
        ),
        PpRadioList(
            items: _reasons, selected: _sel, onSelect: (i) => setState(() => _sel = i)),
        const SizedBox(height: 6),
        PpField(
          label: 'Details (optional)',
          controller: _details,
          multiline: true,
          height: 100,
        ),
        ScreenshotPicker(files: _files, onChanged: () => setState(() {})),
      ],
    );
  }
}

/// Reports the signed-in user sent, with a way to add proof.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  String? _busy;

  Future<void> _addProof(MyReport r) async {
    if (_busy != null) return;
    try {
      final f = await ReportProof.pick();
      if (f == null || !mounted) return;
      setState(() => _busy = r.id);
      final url = await ReportProof.upload(f);
      LiveSync.I.addProof(r.id, url);
      if (mounted) ppSnack(context, 'Proof sent to the admin.');
    } catch (e) {
      if (mounted) ppSnack(context, 'Could not send: $e');
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<MyReport>>(
      valueListenable: LiveSync.I.myReports,
      builder: (context, list, _) => PpScreen(
        backTitle: 'My reports',
        children: [
          if (list.isEmpty)
            const PpEmpty(
              top: 50,
              icon: Icons.flag_outlined,
              title: 'No reports yet',
              text: 'Reports you send to the admin are listed here.',
            ),
          for (final r in list)
            PpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: Text(r.reason, style: Pp.t(15, w: FontWeight.w600))),
                      PpChip(r.statusLabel,
                          kind: r.status == 'resolved'
                              ? ChipKind.grey
                              : (r.status == 'proofRequested'
                                  ? ChipKind.yellow
                                  : ChipKind.blue),
                          fontSize: 12),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                      '${r.against} · ${r.proofs} ${r.proofs == 1 ? 'screenshot' : 'screenshots'}',
                      style: Pp.t(13, c: Pp.muted)),
                  if (r.status == 'resolved')
                    Text('Outcome: ${r.outcome}', style: Pp.t(13, c: Pp.muted))
                  else ...[
                    if (r.status == 'proofRequested')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('The admin asked you to send proof.',
                            style: Pp.t(13.5)),
                      ),
                    if (r.proofs < ReportProof.max) ...[
                      const SizedBox(height: 10),
                      fullW(OutBtn(_busy == r.id ? 'Uploading…' : 'Add screenshot',
                          kind: OutKind.blue, onTap: () => _addProof(r))),
                    ],
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Warnings from the admin and sync problems, shown on top of Home / Dashboard.
class AccountNotice extends StatelessWidget {
  const AccountNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([LiveSync.I.problem, LiveSync.I.warning]),
      builder: (context, _) {
        final problem = LiveSync.I.problem.value;
        final warning = LiveSync.I.warning.value;
        return Column(
          children: [
            if (problem != null) PpBanner(red: true, spans: [TextSpan(text: problem)]),
            if (warning != null) ...[
              PpBanner(red: true, spans: [
                const TextSpan(
                    text: 'Warning from the PrePeer admin.',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                TextSpan(
                    text:
                        ' You were reported for: ${warning.reason}. Repeating it can get your account blocked.'),
              ]),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutBtn('I understand',
                    kind: OutKind.red, onTap: LiveSync.I.acknowledgeWarning),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Shown instead of the app when the admin blocked the account.
class BlockedAccountScreen extends StatelessWidget {
  final String reason;
  final VoidCallback onLogout;
  const BlockedAccountScreen({super.key, required this.reason, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return PpScreen(
      children: [
        PpEmpty(
          top: 120,
          icon: Icons.block_rounded,
          title: 'Account blocked',
          text:
              'The PrePeer admin blocked this account${reason.isEmpty ? '' : ' after a report: $reason'}. Contact the admin if you think this is a mistake.',
          button: 'Log out',
          onButton: onLogout,
        ),
      ],
    );
  }
}
