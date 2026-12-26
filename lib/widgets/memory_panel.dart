import 'package:flutter/material.dart';

import '../api/memory_api.dart';
import '../theme.dart';

class MemoryPanel extends StatefulWidget {
  const MemoryPanel({super.key});

  @override
  State<MemoryPanel> createState() => _MemoryPanelState();
}

class _MemoryPanelState extends State<MemoryPanel> {
  List<Map<String, dynamic>> _facts = [];
  List<Map<String, dynamic>> _skills = [];
  String? _error;
  bool _loading = true;
  final _add = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _add.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await MemoryApi.all();
      if (!mounted) return;
      setState(() {
        _facts = [for (final f in (d['facts'] as List)) Map<String, dynamic>.from(f as Map)];
        _skills = [for (final s in (d['skills'] as List)) Map<String, dynamic>.from(s as Map)];
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not load memory from the backend.';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Expanded(
            child: Text('What Sarthi knows about you',
                style: TextStyle(color: SC.muted, fontSize: 13)),
          ),
          IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, color: SC.muted, size: 20)),
        ]),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Text(_error!, style: const TextStyle(color: SC.muted)),
        if (!_loading && _error == null && _facts.isEmpty && _skills.isEmpty)
          const Text('Nothing yet. Keep chatting and Sarthi will learn on her own.',
              style: TextStyle(color: SC.muted, fontSize: 13)),
        for (final f in _facts)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              f['kind'] == 'lesson' ? Icons.school_outlined : Icons.lightbulb_outline_rounded,
              color: SC.cyan,
              size: 20,
            ),
            title: Text(f['text'].toString(), style: const TextStyle(fontSize: 13)),
            trailing: IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: () async {
                await MemoryApi.deleteFact(f['id'].toString());
                _load();
              },
            ),
          ),
        if (_skills.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Learned skills',
              style: TextStyle(color: SC.cyan, fontWeight: FontWeight.w600, fontSize: 13)),
        ],
        for (final s in _skills)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.auto_fix_high_rounded, color: SC.purple, size: 20),
            title: Text(s['name'].toString(), style: const TextStyle(fontSize: 13)),
            subtitle: Text(s['instructions'].toString(),
                maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            trailing: IconButton(
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: () async {
                await MemoryApi.deleteSkill(s['name'].toString());
                _load();
              },
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _add,
          decoration: const InputDecoration(
            labelText: 'Teach Sarthi something',
            hintText: 'e.g. My sister is called Priya',
          ),
          onSubmitted: (v) async {
            if (v.trim().isEmpty) return;
            await MemoryApi.add(v.trim());
            _add.clear();
            _load();
          },
        ),
      ],
    );
  }
}
