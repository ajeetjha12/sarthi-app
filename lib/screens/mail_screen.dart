import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../widgets/glass.dart';

class MailScreen extends StatelessWidget {
  final void Function(String prompt) onPrompt;
  const MailScreen({super.key, required this.onPrompt});

  static const _prompts = <(IconData, String, String)>[
    (Icons.edit_note_rounded, 'Draft an email', 'Help me draft a professional email. Ask me who it is for and what it is about.'),
    (Icons.reply_rounded, 'Write a reply', 'I will paste an email I received. Write a polite reply to it. Ask me to paste it first.'),
    (Icons.work_outline_rounded, 'Job application', 'Write a short, strong job application email for me. Ask me for the role and company.'),
    (Icons.event_available_rounded, 'Meeting request', 'Write a short email requesting a meeting. Ask me who, when and why.'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Mail',
                  style: TextStyle(color: SC.text, fontSize: 24, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text(
                'Sarthi emails likhne mein madad karta hai. Draft ready hone par apne mail app mein khol sakte ho.',
                style: TextStyle(color: SC.muted, height: 1.4),
              ),
              const SizedBox(height: 18),
              for (final p in _prompts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () => onPrompt(p.$3),
                    child: Glass(
                      radius: 18,
                      child: Row(children: [
                        Icon(p.$1, color: SC.cyan),
                        const SizedBox(width: 14),
                        Text(p.$2,
                            style: const TextStyle(
                                color: SC.text, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => launchUrl(Uri.parse('mailto:')),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Open my mail app'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
