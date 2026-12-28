import '../shared/chat_attachment.dart';
import '../shared/report_screens.dart';
import 'package:flutter/material.dart';

import '../ui/pp.dart';
import 'mentor_availability.dart';
import 'mentor_data.dart';

void openChatFor(BuildContext context, MBooking b) {
  final t = MentorStore.I.threadFor(b);
  Navigator.push(context, MaterialPageRoute(builder: (_) => MentorChatScreen(thread: t)));
}

/// 12 · Chats tab
class MentorChatsTab extends StatelessWidget {
  const MentorChatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MentorStore.I;
    return ValueListenableBuilder<List<MThread>>(
      valueListenable: store.threads,
      builder: (context, threads, _) => PpScreen(
        title: 'Chats',
        children: [
          if (threads.isEmpty)
            PpEmpty(
              top: 70,
              icon: Icons.mail_outline_rounded,
              title: 'No chats yet',
              text: 'Chats open once you accept a request.',
              button: 'Check my availability',
              onButton: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const AvailabilityScreen())),
            )
          else ...[
            for (final t in threads) _ThreadRow(t),
            const SizedBox(height: 24),
            Center(
              child: Text('Chats open once you accept a request.',
                  textAlign: TextAlign.center, style: Pp.t(14, c: Pp.muted)),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThreadRow extends StatelessWidget {
  final MThread t;
  const _ThreadRow(this.t);

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          t.unread = 0;
          MentorStore.I.touchThreads();
          await Navigator.push(
              context, MaterialPageRoute(builder: (_) => MentorChatScreen(thread: t)));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Pp.line)),
          ),
          child: Row(
            children: [
              PpAvatar(t.initials),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name, style: Pp.t(15, w: FontWeight.w600)),
                    Text(t.last,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Pp.t(13, c: Pp.muted)),
                    const SizedBox(height: 2),
                    Text(t.shortSession.isEmpty ? t.course : '${t.course} · ${t.shortSession}',
                        style: Pp.t(12, c: t.unread > 0 ? Pp.blue : Pp.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(t.time, style: Pp.t(12, c: Pp.muted)),
                  if (t.unread > 0) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                      decoration: BoxDecoration(
                        color: Pp.blue,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text('${t.unread}',
                          style: Pp.t(12, w: FontWeight.w600, c: Colors.white)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
}

/// 13 · Chat
class MentorChatScreen extends StatefulWidget {
  final MThread thread;
  const MentorChatScreen({super.key, required this.thread});

  @override
  State<MentorChatScreen> createState() => _MentorChatScreenState();
}

class _MentorChatScreenState extends State<MentorChatScreen> {
  final _c = TextEditingController();
  final _scroll = ScrollController();
  bool _uploading = false;

  MThread get t => widget.thread;

  @override
  void dispose() {
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final v = _c.text.trim();
    if (v.isEmpty) return;
    MentorStore.I.send(t, v);
    setState(() {});
    _c.clear();
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _pickAndSendAttachment() async {
    if (_uploading || t.readOnly) return;
    setState(() => _uploading = true);
    try {
      final attachment = await ChatAttachmentService.instance.pickAndUpload(context);
      if (!mounted || attachment == null) return;
      final caption = _c.text.trim();
      MentorStore.I.send(t, caption, attachment: attachment);
      if (caption.isNotEmpty) _c.clear();
      setState(() {});
      _scrollToEnd();
    } catch (e) {
      if (mounted) ppSnack(context, '$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _bubble(MMessage m, double maxW) => Align(
        alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxW),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: m.hasAttachment && m.text.isEmpty && m.attachmentType == 'image'
              ? const EdgeInsets.all(6)
              : const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
            color: m.mine ? Pp.blue : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: m.mine ? null : Border.all(color: Pp.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (m.hasAttachment)
                ChatAttachmentContent(
                  url: m.attachmentUrl!,
                  type: m.attachmentType ?? 'pdf',
                  name: m.attachmentName ?? '',
                  sizeBytes: m.attachmentSize ?? 0,
                  mine: m.mine,
                ),
              if (m.hasAttachment && m.text.isNotEmpty) const SizedBox(height: 8),
              if (m.text.isNotEmpty)
                Text(m.text,
                    style: Pp.t(15, c: m.mine ? Colors.white : Pp.ink, h: 1.3)),
            ],
          ),
        ),
      );

  int _count = 0;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<MThread>>(
        valueListenable: MentorStore.I.threads,
        builder: (context, _, _) {
          _follow();
          return _chat(context);
        },
      );

  /// Marks new messages as read and scrolls to them.
  void _follow() {
    final grew = t.messages.length != _count;
    _count = t.messages.length;
    if (!grew && t.unread == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (t.unread > 0) {
        t.unread = 0;
        MentorStore.I.touchThreads();
      }
      if (grew && _scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Widget _chat(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final maxW = (MediaQuery.of(context).size.width - 44) * 0.78;
    final items = <Widget>[];
    final chip = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: PpChip('Session: ${t.session}', kind: ChipKind.grey),
      ),
    );
    for (var i = 0; i < t.messages.length; i++) {
      items.add(_bubble(t.messages[i], maxW));
      if (i == 1 && t.session.isNotEmpty) items.add(chip);
    }
    if (t.messages.length < 2 && t.session.isNotEmpty) items.add(chip);
    if (t.messages.isNotEmpty && t.messages.last.mine) {
      items.add(Align(
        alignment: Alignment.centerRight,
        child: Text(!MentorStore.I.live ? 'Read' : (t.seenByOther ? 'Seen' : 'Sent'),
            style: Pp.t(12, c: Pp.muted)),
      ));
    }
    final bottom = MediaQuery.of(context).padding.bottom;
    return DefaultTextStyle(
      style: Pp.t(15),
      child: Scaffold(
        backgroundColor: Pp.bg,
        body: Column(
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(24, top + 10, 24, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Pp.line)),
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.maybePop(context),
                child: Row(
                  children: [
                    Text('‹', style: Pp.t(30, h: 1)),
                    const SizedBox(width: 12),
                    PpAvatar(t.initials, size: 42, font: 15),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.name, style: Pp.t(17, w: FontWeight.w600, h: 1.2)),
                          Text(
                              '${t.course} · ${t.sessionDone ? 'Session complete' : 'Booking accepted'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Pp.t(13, c: Pp.muted, h: 1.2)),
                        ],
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ReportPersonScreen(
                                  name: t.name,
                                  userId: t.otherId,
                                  session: '${t.course} · ${t.shortSession}'))),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10, top: 8, bottom: 8),
                        child: Text('Report',
                            style: Pp.t(13.5, w: FontWeight.w600, c: Pp.red)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
                children: items,
              ),
            ),
            if (t.readOnly)
              Padding(
                padding: EdgeInsets.fromLTRB(24, 12, 24, 20 + bottom),
                child: Text('Session complete · chat is read-only',
                    textAlign: TextAlign.center, style: Pp.t(15, c: Pp.muted)),
              )
            else
              Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 24, 20 + bottom),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _uploading ? null : _pickAndSendAttachment,
                      child: SizedBox(
                        width: 48,
                        height: 54,
                        child: Center(
                          child: _uploading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Pp.blue),
                                )
                              : Text('+', style: Pp.t(26, c: Pp.muted, h: 1)),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 54,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(27),
                          border: Border.all(color: Pp.line),
                        ),
                        child: TextField(
                          controller: _c,
                          onSubmitted: (_) => _send(),
                          style: Pp.t(15, h: 1.3),
                          cursorColor: Pp.blue,
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            hintText: 'Message…',
                            hintStyle: Pp.t(15, c: Pp.muted, h: 1.3),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: _send,
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                            color: Pp.blue, shape: BoxShape.circle),
                        child: const Icon(Icons.send_rounded, size: 22, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Session notes (opened from Past bookings).
class MentorSessionNotes extends StatefulWidget {
  final MBooking booking;
  const MentorSessionNotes({super.key, required this.booking});

  @override
  State<MentorSessionNotes> createState() => _MentorSessionNotesState();
}

class _MentorSessionNotesState extends State<MentorSessionNotes> {
  late final _shared = TextEditingController(
      text: MentorStore.I.live
          ? widget.booking.sharedNotes.join('\n')
          : '• Trees and BFS/DFS basics\n• Practice: level-order traversal\n• Next time: graphs');
  late final _private = TextEditingController(
      text: MentorStore.I.live
          ? widget.booking.privateNotes
          : 'Revise recursion before the next session.');
  late final List<String> _files = List<String>.of(widget.booking.noteFiles);
  bool _uploading = false;

  Future<void> _attach() async {
    if (_uploading) return;
    setState(() => _uploading = true);
    try {
      final a = await ChatAttachmentService.instance.pickAndUpload(context);
      if (a != null && mounted) setState(() => _files.add(encodeNoteFile(a)));
    } catch (e) {
      if (mounted) ppSnack(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  void dispose() {
    _shared.dispose();
    _private.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    return PpScreen(
      backTitle: 'Session notes',
      fixedBottom: PrimaryBtn('Save notes', onTap: () {
        b.sharedNotes = [
          for (final line in _shared.text.split('\n'))
            if (line.trim().isNotEmpty) line.replaceFirst(RegExp(r'^\s*•\s*'), '').trim()
        ];
        b.privateNotes = _private.text.trim();
        b.noteFiles = List<String>.of(_files);
        MentorStore.I.touchBookings();
        Navigator.pop(context);
        ppSnack(context, 'Notes saved.');
      }),
      children: [
        PpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(b.course, style: Pp.t(15, w: FontWeight.w600)),
              Text('${b.student} · ${b.date}', style: Pp.t(13, c: Pp.muted)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
          child: Text('SHARED WITH THE STUDENT',
              style: Pp.t(13, w: FontWeight.w600, c: Pp.muted)),
        ),
        PpField(
            controller: _shared,
            multiline: true,
            height: 120,
            hint: 'Topics covered, practice, next steps'),
        NoteFileList(
          files: _files,
          onRemove: (i) => setState(() => _files.removeAt(i)),
        ),
        fullW(OutBtn(
          _uploading ? 'Uploading…' : 'Attach image, video or PDF',
          kind: OutKind.blue,
          onTap: _uploading ? null : _attach,
        )),
        const SizedBox(height: 12),
        PpField(label: 'My own notes (private)', controller: _private, multiline: true, height: 80),
      ],
    );
  }
}
