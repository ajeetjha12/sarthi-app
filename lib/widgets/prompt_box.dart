import 'package:flutter/material.dart';

import '../theme.dart';
import 'glass.dart';

class PromptBox extends StatefulWidget {
  final ValueChanged<String> onSend;
  final VoidCallback? onMic;
  final bool listening;
  final bool soundOn;
  final VoidCallback? onToggleSound;

  const PromptBox({
    super.key,
    required this.onSend,
    this.onMic,
    this.listening = false,
    this.soundOn = true,
    this.onToggleSound,
  });

  @override
  State<PromptBox> createState() => _PromptBoxState();
}

class _PromptBoxState extends State<PromptBox> {
  final _ctrl = TextEditingController();

  void _submit() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    widget.onSend(t);
    _ctrl.clear();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(20, 14, 14, 12),
      child: Column(
        children: [
          TextField(
            controller: _ctrl,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _submit(),
            style: const TextStyle(color: SC.text, fontSize: 16),
            cursorColor: SC.cyan,
            decoration: const InputDecoration(
              hintText: 'Ask Sarthi anything...',
              hintStyle: TextStyle(color: SC.muted),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: const [
                    _Pill(icon: Icons.attach_file_rounded, label: 'Import file'),
                    _Pill(icon: Icons.tune_rounded, label: 'Tools'),
                  ],
                ),
              ),
              IconButton(
                tooltip: widget.soundOn ? 'Sarthi ko mute karo' : 'Sarthi ko unmute karo',
                onPressed: widget.onToggleSound,
                icon: Icon(
                  widget.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  color: widget.soundOn ? SC.cyan : SC.muted,
                ),
              ),
              GestureDetector(
                onTap: widget.onMic,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.listening ? SC.pink.op(.25) : Colors.transparent,
                    boxShadow: widget.listening
                        ? [BoxShadow(color: SC.pink.op(.6), blurRadius: 18)]
                        : null,
                  ),
                  child: Icon(
                    widget.listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                    color: widget.listening ? SC.pink : SC.muted,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _submit,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SC.gradient,
                    boxShadow: [
                      BoxShadow(color: SC.cyan.op(.55), blurRadius: 18),
                      BoxShadow(color: SC.purple.op(.45), blurRadius: 28),
                    ],
                  ),
                  child: const Icon(Icons.arrow_upward_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Pill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.op(.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.op(.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: SC.muted),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: SC.muted, fontSize: 13)),
        ],
      ),
    );
  }
}
