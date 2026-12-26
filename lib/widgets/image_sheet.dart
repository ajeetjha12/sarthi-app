import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme.dart';

class ImageRequest {
  final String prompt, style, ratio, model;
  final Uint8List? reference;
  final String? referenceName;
  ImageRequest(this.prompt, this.style, this.ratio, this.model, this.reference, this.referenceName);
}

Future<void> showImageSheet(BuildContext context, {required void Function(ImageRequest) onGenerate}) {
  final prompt = TextEditingController();
  var style = 'None';
  var ratio = '1:1';
  var model = 'flux';
  Uint8List? ref;
  String? refName;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        Widget chip(IconData icon, String label, List<String> options, void Function(String) pick) {
          return PopupMenuButton<String>(
            color: const Color(0xFF1B1B22),
            onSelected: (v) => setS(() => pick(v)),
            itemBuilder: (_) => [for (final o in options) PopupMenuItem(value: o, child: Text(o))],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF1B1B22),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, size: 16, color: SC.muted),
                const SizedBox(width: 6),
                Text(label, style: const TextStyle(color: SC.text, fontSize: 13)),
              ]),
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
            decoration: const BoxDecoration(
              color: Color(0xFF111116),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        color: const Color(0xFF1B1B22), borderRadius: BorderRadius.circular(12)),
                    child: const Column(children: [
                      _Mode('Image', true),
                      _Mode('Video (soon)', false),
                    ]),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF1B1B22)),
                      child: const Icon(Icons.close_rounded, color: SC.text, size: 20),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () async {
                    final x = await ImagePicker()
                        .pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
                    if (x == null) return;
                    final b = await x.readAsBytes();
                    setS(() {
                      ref = b;
                      refName = x.name;
                    });
                  },
                  child: CustomPaint(
                    painter: _Dashed(),
                    child: Container(
                      width: 130,
                      height: 100,
                      alignment: Alignment.center,
                      child: ref != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.memory(ref!, width: 118, height: 88, fit: BoxFit.cover))
                          : const Column(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.add_photo_alternate_outlined, color: SC.text, size: 28),
                              SizedBox(height: 6),
                              Text('Reference', style: TextStyle(color: SC.muted, fontSize: 12)),
                            ]),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  chip(Icons.auto_awesome_rounded, 'Model: $model', ['flux', 'turbo'], (v) => model = v),
                  chip(Icons.brush_rounded, 'Style: $style',
                      ['None', 'Realistic', 'Anime', '3D', 'Painting', 'Sketch'], (v) => style = v),
                  chip(Icons.crop_square_rounded, 'Ratio $ratio', ['1:1', '16:9', '9:16', '4:3'],
                      (v) => ratio = v),
                ]),
                const SizedBox(height: 14),
                TextField(
                  controller: prompt,
                  minLines: 3,
                  maxLines: 5,
                  style: const TextStyle(color: SC.text),
                  decoration: InputDecoration(
                    hintText: 'Describe the image you want',
                    hintStyle: const TextStyle(color: SC.muted),
                    filled: true,
                    fillColor: const Color(0xFF1B1B22),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB04CFF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    ),
                    onPressed: () {
                      final p = prompt.text.trim();
                      if (p.isEmpty) return;
                      Navigator.pop(ctx);
                      onGenerate(ImageRequest(p, style == 'None' ? '' : style.toLowerCase(), ratio, model, ref, refName));
                    },
                    child: const Text('Generate Now',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _Mode extends StatelessWidget {
  final String label;
  final bool on;
  const _Mode(this.label, this.on);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label, style: TextStyle(color: on ? SC.text : SC.muted, fontSize: 12)),
          const SizedBox(width: 8),
          Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 14, color: on ? const Color(0xFFB04CFF) : SC.muted),
        ]),
      );
}

class _Dashed extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(18)));
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        c.drawPath(m.extractPath(d, d + 6), p);
        d += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
