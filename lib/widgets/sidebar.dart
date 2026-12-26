import 'package:flutter/material.dart';

import '../settings/app_settings.dart';
import '../theme.dart';

const navItems = <(IconData, String)>[
  (Icons.home_rounded, 'Home'),
  (Icons.history_rounded, 'History'),
  (Icons.mail_outline_rounded, 'Mail'),
  (Icons.chat_bubble_outline_rounded, 'Chat'),
];

class NavBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback? onTap;

  const NavBtn({
    super.key,
    required this.icon,
    required this.tooltip,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: selected
                ? LinearGradient(colors: [SC.cyan.op(.25), SC.purple.op(.25)])
                : null,
            border: Border.all(color: selected ? SC.cyan.op(.5) : Colors.transparent),
            boxShadow: selected ? [BoxShadow(color: SC.cyan.op(.25), blurRadius: 18)] : null,
          ),
          child: Icon(icon, color: selected ? SC.cyan : SC.muted, size: 24),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar();

  @override
  Widget build(BuildContext context) {
    final n = settings.userName.trim();
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: SC.gradient),
      alignment: Alignment.center,
      child: Text(n.isEmpty ? 'S' : n[0].toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }
}

class SarthiSidebar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const SarthiSidebar({super.key, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      decoration: BoxDecoration(
        color: SC.bgDeep.op(.85),
        border: Border(right: BorderSide(color: Colors.white.op(.06))),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 22),
            ShaderMask(
              shaderCallback: (r) => SC.gradient.createShader(r),
              child: const Text('SARTHI',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.5,
                      color: Colors.white)),
            ),
            const SizedBox(height: 36),
            for (var i = 0; i < navItems.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: NavBtn(
                  icon: navItems[i].$1,
                  tooltip: navItems[i].$2,
                  selected: selected == i,
                  onTap: () => onSelect(i),
                ),
              ),
            const Spacer(),
            NavBtn(
              icon: Icons.settings_outlined,
              tooltip: 'Settings',
              selected: selected == 4,
              onTap: () => onSelect(4),
            ),
            const SizedBox(height: 14),
            const _Avatar(),
            const SizedBox(height: 22),
          ],
        ),
      ),
    );
  }
}

class SarthiBottomBar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const SarthiBottomBar({super.key, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SC.bgDeep.op(.92),
        border: Border(top: BorderSide(color: Colors.white.op(.06))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < navItems.length; i++)
                NavBtn(
                  icon: navItems[i].$1,
                  tooltip: navItems[i].$2,
                  selected: selected == i,
                  onTap: () => onSelect(i),
                ),
              NavBtn(
                icon: Icons.settings_outlined,
                tooltip: 'Settings',
                selected: selected == 4,
                onTap: () => onSelect(4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
