import 'package:flutter/material.dart';

import '../theme.dart';

class PromptBar extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onSend;
  final VoidCallback onMic;
  final VoidCallback onPlus;
  final VoidCallback onCamera;
  final List<String> attachments;
  final int uploading;
  final ValueChanged<int> onRemove;

  const PromptBar({
    super.key,
    required this.controller,
    required this.focus,
    required this.onSend,
    required this.onMic,
    required this.onPlus,
    required this.onCamera,
    required this.onRemove,
    this.attachments = const [],
    this.uploading = 0,
  });

  @override
  State<PromptBar> createState() => _PromptBarState();
}

class _PromptBarState extends State<PromptBar> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_r);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_r);
    super.dispose();
  }

  void _r() => setState(() {});

  void _submit() {
    var t = widget.controller.text.trim();
    if (t.isEmpty && widget.attachments.isNotEmpty) t = 'Please look at the attached file.';
    if (t.isEmpty) return;
    widget.onSend(t);
    widget.controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final hasText = widget.controller.text.trim().isNotEmpty || widget.attachments.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.attachments.isNotEmpty || widget.uploading > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < widget.attachments.length; i++)
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.only(left: 12, right: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B1B22),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(children: [
                        const Icon(Icons.attach_file_rounded, size: 14, color: SC.muted),
                        const SizedBox(width: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(widget.attachments[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: SC.text, fontSize: 12)),
                        ),
                        IconButton(
                          iconSize: 16,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => widget.onRemove(i),
                          icon: const Icon(Icons.close_rounded, color: SC.muted),
                        ),
                      ]),
                    ),
                  if (widget.uploading > 0)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: SC.cyan)),
                    ),
                ],
              ),
            ),
          ),
        Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF15151B),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.op(.08)),
          ),
          child: Row(children: [
            _circle(Icons.add_rounded, widget.onPlus, const Color(0xFF24242C)),
            const SizedBox(width: 6),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: widget.focus,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _submit(),
                style: const TextStyle(color: SC.text, fontSize: 16),
                cursorColor: const Color(0xFFB04CFF),
                decoration: const InputDecoration(
                  hintText: 'Message...',
                  hintStyle: TextStyle(color: SC.muted),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            IconButton(
              onPressed: widget.onCamera,
              icon: const Icon(Icons.photo_camera_outlined, color: SC.muted),
            ),
            GestureDetector(
              onTap: hasText ? _submit : widget.onMic,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFB04CFF), Color(0xFFFF4DA6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [BoxShadow(color: const Color(0xFFB04CFF).op(.5), blurRadius: 16)],
                ),
                child: Icon(hasText ? Icons.arrow_upward_rounded : Icons.mic_rounded,
                    color: Colors.white),
              ),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _circle(IconData i, VoidCallback f, Color bg) => GestureDetector(
        onTap: f,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
          child: Icon(i, color: SC.text),
        ),
      );
}
