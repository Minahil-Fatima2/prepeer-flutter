import '../shared/chat_attachment.dart';
import '../shared/report_screens.dart';
import 'package:flutter/material.dart';

import '../data/student_data.dart';
import '../ui/pp.dart';
import 'student_course_tutor.dart';
import 'student_nav.dart';

/// Opens the chat with a tutor (creates it if it does not exist yet).
void openChatWith(BuildContext context, STutor tutor, [SBooking? b]) {
  final store = StudentStore.I;
  SThread thread;
  final existing = store.threadForTutor(tutor.id);
  if (existing != null) {
    thread = existing;
  } else {
    thread = SThread(
      tutorId: tutor.id,
      name: tutor.name,
      initials: tutor.initials,
      course: b?.course.name ?? tutor.courses.first.name,
      session: b == null ? '' : '${b.date} · ${b.time}',
      shortSession: b?.date ?? '',
      last: '',
      time: 'Now',
      messages: [],
    );
    store.threads.value = [thread, ...store.threads.value];
  }
  thread.unread = 0;
  store.touchThreads();
  Navigator.push(context,
      MaterialPageRoute(builder: (_) => StudentChatScreen(thread: thread)));
}

// ------------------------------------------------------------------- tab
class StudentChatsTab extends StatelessWidget {
  final bool showEmpty;
  const StudentChatsTab({super.key, this.showEmpty = false});

  Widget _row(BuildContext context, SThread t) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () {
      t.unread = 0;
      StudentStore.I.touchThreads();
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => StudentChatScreen(thread: t)));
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
                Text(t.last.isEmpty ? 'Say hello' : t.last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Pp.t(13, c: Pp.muted)),
                const SizedBox(height: 2),
                Text(
                    t.shortSession.isEmpty
                        ? t.course
                        : '${t.course} · ${t.shortSession}',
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
                      color: Pp.blue, borderRadius: BorderRadius.circular(11)),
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

  @override
  Widget build(BuildContext context) {
    final store = StudentStore.I;
    return ValueListenableBuilder<List<SThread>>(
      valueListenable: store.threads,
      builder: (context, all, _) => ValueListenableBuilder<List<String>>(
        valueListenable: store.blocked,
        builder: (context, blocked, _) {
          final threads =
              all.where((t) => !blocked.contains(t.name)).toList();
          final isEmpty = showEmpty || threads.isEmpty;
          return PpScreen(
            title: 'Chats',
            children: [
              if (isEmpty)
                PpEmpty(
                  top: 70,
                  icon: Icons.mail_outline_rounded,
                  title: 'No chats yet',
                  text: 'Chats open once a tutor accepts your request.',
                  button: 'Find a tutor',
                  onButton: () => studentTab.value = 1,
                )
              else ...[
                for (final t in threads) _row(context, t),
                const SizedBox(height: 24),
                Center(
                  child: Text('Chats open once a tutor accepts your request.',
                      textAlign: TextAlign.center, style: Pp.t(14, c: Pp.muted)),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

// ------------------------------------------------------------------ chat
class StudentChatScreen extends StatefulWidget {
  final SThread thread;
  const StudentChatScreen({super.key, required this.thread});

  @override
  State<StudentChatScreen> createState() => _StudentChatScreenState();
}

class _StudentChatScreenState extends State<StudentChatScreen> {
  final _c = TextEditingController();
  final _scroll = ScrollController();
  bool _uploading = false;

  SThread get t => widget.thread;

  @override
  void dispose() {
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final v = _c.text.trim();
    if (v.isEmpty) return;
    StudentStore.I.send(t, v);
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
      StudentStore.I.send(t, caption, attachment: attachment);
      if (caption.isNotEmpty) _c.clear();
      setState(() {});
      _scrollToEnd();
    } catch (e) {
      if (mounted) ppSnack(context, '$e'.replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _bubble(SMsg m, double maxW) => Align(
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
  Widget build(BuildContext context) => ValueListenableBuilder<List<SThread>>(
    valueListenable: StudentStore.I.threads,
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
        StudentStore.I.touchThreads();
      }
      if (grew && _scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Widget _chat(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;
    final maxW = (MediaQuery.of(context).size.width - 44) * 0.78;
    final items = <Widget>[];
    final chip = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(child: PpChip('Session: ${t.session}')),
    );
    for (var i = 0; i < t.messages.length; i++) {
      items.add(_bubble(t.messages[i], maxW));
      if (i == 1 && t.session.isNotEmpty) items.add(chip);
    }
    if (t.messages.length < 2 && t.session.isNotEmpty) items.add(chip);
    if (t.messages.isNotEmpty && t.messages.last.mine) {
      items.add(Align(
        alignment: Alignment.centerRight,
        child: Text(!StudentStore.I.live ? 'Read' : (t.seenByOther ? 'Seen' : 'Sent'),
            style: Pp.t(12, c: Pp.muted)),
      ));
    }
    return DefaultTextStyle(
      style: Pp.t(15),
      child: Scaffold(
        backgroundColor: Pp.bg,
        body: Column(
          children: [
            Container(
              padding: EdgeInsets.fromLTRB(24, top + 10, 16, 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Pp.line)),
              ),
              child: Row(
                children: [
                  Expanded(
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
                                Text(t.name,
                                    style: Pp.t(17, w: FontWeight.w600, h: 1.2)),
                                Text(
                                    '${t.course} · ${t.sessionDone ? 'Session complete' : 'Booking accepted'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Pp.t(13, c: Pp.muted, h: 1.2)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => showChatMenuSheet(
                      context,
                      t,
                      onShareAttachment: t.readOnly ? null : _pickAndSendAttachment,
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.more_horiz_rounded, size: 26, color: Pp.ink),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                  child: Text('Say hello to ${t.name}.',
                      style: Pp.t(14, c: Pp.muted)))
                  : ListView(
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
                        child: const Icon(Icons.send_rounded,
                            size: 22, color: Colors.white),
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

// ------------------------------------------------------------- chat menu
Future<void> showChatMenuSheet(
  BuildContext context,
  SThread t, {
  VoidCallback? onShareAttachment,
}) {
  final tutor = StudentStore.I.tutorById(t.tutorId);

  Widget row(String label, VoidCallback onTap, {Color c = Pp.ink}) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Pp.line)),
      ),
      child: Text(label, style: Pp.t(15.5, c: c)),
    ),
  );

  return showPpSheet<void>(context, (ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row('View profile', () {
          Navigator.pop(ctx);
          if (tutor != null) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => TutorProfileScreen(tutor: tutor)));
          }
        }),
        row('Share a file or note', () {
          Navigator.pop(ctx);
          if (onShareAttachment != null) {
            onShareAttachment();
          } else {
            ppSnack(context, 'Chat is read-only.');
          }
        }),
        row(t.muted ? 'Unmute chat' : 'Mute chat', () {
          t.muted = !t.muted;
          StudentStore.I.touchThreads();
          Navigator.pop(ctx);
          ppSnack(context, t.muted ? 'Chat muted.' : 'Chat unmuted.');
        }),
        row('Report', () {
          Navigator.pop(ctx);
          if (tutor != null) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => ReportUserScreen(tutor: tutor)));
          }
        }, c: Pp.red),
        row('Block', () {
          Navigator.pop(ctx);
          if (tutor != null) showBlockSheet(context, tutor);
        }, c: Pp.red),
        const SizedBox(height: 14),
        fullW(OutBtn('Cancel', height: 52, onTap: () => Navigator.pop(ctx))),
      ],
    );
  });
}

// ---------------------------------------------------------------- report
class ReportUserScreen extends StatelessWidget {
  final STutor tutor;
  const ReportUserScreen({super.key, required this.tutor});

  @override
  Widget build(BuildContext context) {
    final mine = StudentStore.I.bookings.value.where((b) => b.tutor.id == tutor.id);
    return ReportPersonScreen(
      name: tutor.name,
      userId: tutor.isDemo ? '' : tutor.id,
      session: mine.isEmpty ? '' : '${mine.first.course.name} · ${mine.first.date}',
    );
  }
}

// ----------------------------------------------------------------- block
Future<void> showBlockSheet(BuildContext context, STutor tutor) {
  return showPpSheet<void>(context, (ctx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sheetTitle('Block ${tutor.name}?'),
        sheetPara(
            "They won't be able to message you or book you, and you won't see them in search. Your upcoming session with them will be cancelled. You can unblock them any time in Settings."),
        fullW(PrimaryBtn('Block', color: Pp.red, onTap: () {
          StudentStore.I.block(tutor);
          ppSnack(context, '${tutor.name} blocked.');
          Navigator.pop(ctx);
          Navigator.of(context).popUntil((r) => r.isFirst);
        })),
        const SizedBox(height: 10),
        fullW(OutBtn('Cancel', height: 52, onTap: () => Navigator.pop(ctx))),
      ],
    );
  });
}