import 'package:flutter/material.dart';

import '../api/history_api.dart';
import '../theme.dart';
import '../widgets/glass.dart';

class HistoryScreen extends StatefulWidget {
  final void Function(String sessionId) onOpen;
  const HistoryScreen({super.key, required this.onOpen});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<SessionInfo>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final s = await HistoryApi.sessions();
      if (mounted) setState(() => _items = s);
    } catch (e) {
      if (mounted) setState(() => _error = 'Backend se history nahi mili. Server chal raha hai?');
    }
  }

  String _when(DateTime? d) {
    if (d == null) return '';
    final m = d.minute.toString().padLeft(2, '0');
    return '${d.day}/${d.month}  ${d.hour}:$m';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: [
                    const Text('History',
                        style: TextStyle(
                            color: SC.text, fontSize: 24, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    IconButton(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh_rounded, color: SC.muted)),
                  ],
                ),
              ),
              Expanded(child: _body()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_error != null) {
      return Center(child: Text(_error!, style: const TextStyle(color: SC.muted)));
    }
    if (_items == null) return const Center(child: CircularProgressIndicator());
    if (_items!.isEmpty) {
      return const Center(
          child: Text('Abhi koi chat nahi hai.', style: TextStyle(color: SC.muted)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      itemCount: _items!.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final s = _items![i];
        return GestureDetector(
          onTap: () => widget.onOpen(s.id),
          child: Glass(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: SC.text, fontWeight: FontWeight.w600, fontSize: 15)),
                      const SizedBox(height: 3),
                      Text(s.preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: SC.muted, fontSize: 13)),
                      const SizedBox(height: 3),
                      Text(_when(s.ts),
                          style: const TextStyle(color: SC.muted, fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: SC.muted),
                  onPressed: () async {
                    await HistoryApi.delete(s.id);
                    _load();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
