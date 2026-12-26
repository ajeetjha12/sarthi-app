import 'package:flutter/material.dart';

import '../theme.dart';
import 'glass.dart';

class QuickCards extends StatelessWidget {
  final ValueChanged<String> onTap;
  const QuickCards({super.key, required this.onTap});

  static const _items = <(IconData, String, String, String)>[
    (Icons.auto_awesome_rounded, 'Surprise me!', 'Tell me something fascinating',
        'Surprise me with an interesting fact about technology.'),
    (Icons.image_outlined, 'Create image', 'Describe it, I will draw it',
        'Create an image of a futuristic city at night.'),
    (Icons.notes_rounded, 'Summarise', 'Condense any text or file',
        'Summarise the latest AI news in 5 bullet points.'),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cards = [
        for (final it in _items)
          _Card(icon: it.$1, title: it.$2, subtitle: it.$3, onTap: () => onTap(it.$4)),
      ];
      if (c.maxWidth > 560) {
        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i < cards.length - 1) const SizedBox(width: 14),
            ],
          ],
        );
      }
      return Column(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            SizedBox(width: double.infinity, child: cards[i]),
            if (i < cards.length - 1) const SizedBox(height: 12),
          ],
        ],
      );
    });
  }
}

class _Card extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _Card({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Glass(
          radius: 20,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                      colors: [SC.cyan.op(.30), SC.purple.op(.30)]),
                ),
                child: Icon(icon, color: SC.cyan, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: SC.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: SC.muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
