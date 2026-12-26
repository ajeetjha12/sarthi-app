import 'package:flutter/material.dart';

import '../api/memory_api.dart';
import '../chat/chat_controller.dart';
import '../theme.dart';

class ChatView extends StatefulWidget {
  final ChatController controller;
  const ChatView({super.key, required this.controller});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final _sc = ScrollController();

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final msgs = widget.controller.messages;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_sc.hasClients) _sc.jumpTo(_sc.position.maxScrollExtent);
    });
    return ListView.builder(
      controller: _sc,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      itemCount: msgs.length,
      itemBuilder: (context, i) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: msgs[i].isUser ? _UserBubble(msgs[i]) : _AssistantBubble(msgs[i]),
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  final ChatMessage m;
  const _UserBubble(this.m);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
            border: Border.all(color: SC.cyan.op(.30)),
            gradient: LinearGradient(colors: [SC.cyan.op(.20), SC.purple.op(.22)]),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final a in m.attachments)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.attach_file_rounded, size: 14, color: SC.muted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(a,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: SC.muted, fontSize: 12)),
                    ),
                  ]),
                ),
              SelectableText(m.text,
                  style: const TextStyle(color: SC.text, fontSize: 15, height: 1.45)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssistantBubble extends StatelessWidget {
  final ChatMessage m;
  const _AssistantBubble(this.m);

  @override
  Widget build(BuildContext context) {
    final thinking = m.streaming && m.text.isEmpty && m.steps.isEmpty;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          margin: const EdgeInsets.only(right: 12, top: 2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const SweepGradient(
                colors: [SC.blue, SC.purple, SC.pink, SC.cyan, SC.blue]),
            boxShadow: [BoxShadow(color: SC.purple.op(.5), blurRadius: 12)],
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in m.steps) _StepChip(s),
              if (thinking)
                const Text('Thinking…',
                    style: TextStyle(color: SC.muted, fontStyle: FontStyle.italic)),
              if (m.generating)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: SC.cyan)),
                    SizedBox(width: 10),
                    Text('Creating your image…', style: TextStyle(color: SC.muted)),
                  ]),
                ),
              if (m.image != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.memory(m.image!, fit: BoxFit.cover),
                  ),
                ),
              if (m.text.isNotEmpty)
                SelectableText(m.text,
                    style: const TextStyle(color: SC.text, fontSize: 15, height: 1.55)),
              if (!m.streaming && m.text.isNotEmpty) _FeedbackRow(m),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeedbackRow extends StatefulWidget {
  final ChatMessage m;
  const _FeedbackRow(this.m);

  @override
  State<_FeedbackRow> createState() => _FeedbackRowState();
}

class _FeedbackRowState extends State<_FeedbackRow> {
  void _snack(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _up() async {
    setState(() => widget.m.rating = 1);
    try {
      await MemoryApi.feedback(
          rating: 'up', question: widget.m.question, answer: widget.m.text);
    } catch (_) {}
    _snack('Thanks! 😊');
  }

  Future<void> _down() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('What went wrong?'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'How should I have answered? (optional)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => widget.m.rating = -1);
    try {
      await MemoryApi.feedback(
        rating: 'down',
        question: widget.m.question,
        answer: widget.m.text,
        note: c.text.trim(),
      );
    } catch (_) {}
    _snack("Got it, I'll do better.");
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.m.rating;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        IconButton(
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          onPressed: _up,
          icon: Icon(r == 1 ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
              color: r == 1 ? SC.cyan : SC.muted),
        ),
        IconButton(
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          onPressed: _down,
          icon: Icon(r == -1 ? Icons.thumb_down_alt_rounded : Icons.thumb_down_alt_outlined,
              color: r == -1 ? SC.pink : SC.muted),
        ),
      ]),
    );
  }
}

String _label(String tool) {
  switch (tool) {
    case 'web_search':
      return 'Searching the web';
    case 'fetch_url':
      return 'Reading a web page';
    case 'get_datetime':
      return 'Checking date & time';
    case 'python_exec':
      return 'Running Python';
    case 'write_file':
      return 'Writing file';
    case 'read_file':
      return 'Reading file';
    case 'list_files':
      return 'Listing files';
    case 'device_action':
      return 'Doing it on your device';
    case 'remember':
      return 'Remembering';
    case 'forget':
      return 'Forgetting';
    case 'save_skill':
      return 'Learning a new skill';
    case 'delete_skill':
      return 'Removing a skill';
    default:
      return tool;
  }
}

class _StepChip extends StatelessWidget {
  final ToolStep s;
  const _StepChip(this.s);

  @override
  Widget build(BuildContext context) {
    final detail = s.input.length > 60 ? '${s.input.substring(0, 60)}…' : s.input;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.op(.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.op(.10)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            s.done
                ? const Icon(Icons.check_circle_rounded, color: SC.cyan, size: 16)
                : const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: SC.cyan)),
            const SizedBox(width: 8),
            Flexible(
              child: Text('${_label(s.tool)} · $detail',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: SC.muted, fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}
