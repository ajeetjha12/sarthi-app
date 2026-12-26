import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

class Pickers {
  static Future<(Uint8List, String)?> photo(ImageSource source) async {
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 80);
    if (x == null) return null;
    return (await x.readAsBytes(), x.name);
  }

  static Future<(Uint8List, String)?> file() async {
    final r = await FilePicker.platform.pickFiles(withData: true);
    if (r == null || r.files.isEmpty) return null;
    final f = r.files.first;
    if (f.bytes == null) return null;
    return (f.bytes!, f.name);
  }
}
