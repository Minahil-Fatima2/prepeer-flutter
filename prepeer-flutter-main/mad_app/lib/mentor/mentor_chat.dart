import 'package:flutter/material.dart';

import '../ui/pp.dart';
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
          for (final t in threads) _ThreadRow(t),
          const SizedBox(height: 24),
          Center(
            child: Text('Chats open once you accept a request.',
                textAlign: TextAlign.center, style: Pp.t(14, c: Pp.muted)),
          ),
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
                    Text('${t.course} · ${t.shortSession}',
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
    setState(() {
      t.messages.add(MMessage(v, true));
      t.last = v;
      t.time = 'Now';
    });
    MentorStore.I.touchThreads();
    _c.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  Widget _bubble(MMessage m, double maxW) => Align(
        alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: maxW),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
            color: m.mine ? Pp.blue : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: m.mine ? null : Border.all(color: Pp.line),
          ),
          child: Text(m.text,
              style: Pp.t(15, c: m.mine ? Colors.white : Pp.ink, h: 1.3)),
        ),
      );

  @override
  Widget build(BuildContext context) {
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
      if (i == 1) items.add(chip);
    }
    if (t.messages.length < 2) items.add(chip);
    if (t.messages.isNotEmpty && t.messages.last.mine) {
      items.add(Align(
        alignment: Alignment.centerRight,
        child: Text('Read', style: Pp.t(12, c: Pp.muted)),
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
                              '${t.course} · ${t.readOnly ? 'Session complete' : 'Booking accepted'}',
                              style: Pp.t(13, c: Pp.muted, h: 1.2)),
                        ],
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
                    SizedBox(
                      width: 48,
                      height: 54,
                      child: Center(
                          child: Text('+', style: Pp.t(26, c: Pp.muted, h: 1))),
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
  final _shared = TextEditingController(
      text: '• Trees and BFS/DFS basics\n• Practice: level-order traversal\n• Next time: graphs');
  final _private = TextEditingController(text: 'Revise recursion before the next session.');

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
        PpField(controller: _shared, multiline: true, height: 120),
        PpCard(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('bfs-dfs-notes.pdf', style: Pp.t(15, w: FontWeight.w600)),
                  Text('Shared by you', style: Pp.t(12.5, c: Pp.muted)),
                ],
              ),
              Text('Open', style: Pp.t(15, w: FontWeight.w600, c: Pp.blue)),
            ],
          ),
        ),
        PpField(label: 'My own notes (private)', controller: _private, multiline: true, height: 80),
      ],
    );
  }
}
