/// Instant command recognition (no AI round-trip) for the most common requests.
/// Anything not matched here goes to the AI as usual.
class QuickIntent {
  final String action;
  final String target;
  final String message;
  const QuickIntent(this.action, this.target, [this.message = '']);
}

class FastIntents {
  static final _deva = RegExp(r'[\u0900-\u097F]');
  static const _blocked = {
    'me', 'back', 'later', 'him', 'her', 'them', 'you', 'us', 'someone',
    'somebody', 'anyone', 'a taxi', 'an uber', 'a cab',
  };

  static const _apps = <String, String>{
    'youtube': 'https://www.youtube.com',
    'यूट्यूब': 'https://www.youtube.com',
    'युटुब': 'https://www.youtube.com',
    'यू ट्यूब': 'https://www.youtube.com',
    'whatsapp': 'whatsapp://send',
    'व्हाट्सएप': 'whatsapp://send',
    'व्हाट्सऐप': 'whatsapp://send',
    'वाट्सएप': 'whatsapp://send',
    'वॉट्सऐप': 'whatsapp://send',
    'व्हाट्सअप': 'whatsapp://send',
    'instagram': 'https://www.instagram.com',
    'इंस्टाग्राम': 'https://www.instagram.com',
    'google maps': 'https://maps.google.com',
    'maps': 'https://maps.google.com',
    'गूगल मैप': 'https://maps.google.com',
    'spotify': 'https://open.spotify.com',
    'स्पॉटिफाई': 'https://open.spotify.com',
    'gmail': 'https://mail.google.com',
    'जीमेल': 'https://mail.google.com',
  };

  static String? _appUrl(String w) {
    for (final e in _apps.entries) {
      if (w.contains(e.key)) return e.value;
    }
    return null;
  }

  static final _unitRe = r'(sec(?:ond)?s?|min(?:ute)?s?|hours?|hrs?|hr)';

  static int? _unitSecs(String u) {
    u = u.toLowerCase();
    if (u.startsWith('sec')) return 1;
    if (u.startsWith('min')) return 60;
    if (u.startsWith('h')) return 3600;
    return null;
  }

  static QuickIntent? _imageIntent(String low) {
    final rs = [
      RegExp(r'^(?:create|generate|make|draw|paint|design)\s+(?:me\s+)?(?:an?\s+)?(?:image|picture|photo|pic|illustration|wallpaper|logo|drawing)\s*(?:of|for|about)?\s*(.+)$'),
      RegExp(r'^(.+?)\s+(?:ki|ka|ke)\s+(?:image|photo|picture|pic|tasveer|इमेज|फोटो|तस्वीर|चित्र)\s+(?:bana(?:o|do|\s+do)?|generate\s+kar(?:o|do)?|create\s+kar(?:o|do)?|बनाओ|बना\s+दो)$'),
      RegExp(r'^(?:image|photo|picture|pic)\s+(?:bana(?:o|\s+do)?)\s+(.+)$'),
      RegExp(r'^(.+?)\s+(?:की|का|के)\s+(?:इमेज|फोटो|तस्वीर|चित्र)\s+(?:बनाओ|बना\s+दो|बनाइए)$'),
    ];
    for (final r in rs) {
      final m = r.firstMatch(low);
      if (m != null) {
        final s = m.group(1)!.trim();
        if (s.length >= 2) return QuickIntent('generate_image', s);
      }
    }
    return null;
  }

  static QuickIntent? _timeIntent(String low) {
    // timer: "10 minute timer", "timer for 5 minutes", "10 minute ka timer"
    final t1 = RegExp(r'(\d+(?:\.\d+)?)\s*' + _unitRe + r'\s*(?:ka\s+|ke\s+liye\s+)?timer').firstMatch(low) ??
        RegExp(r'timer\s+(?:for\s+)?(\d+(?:\.\d+)?)\s*' + _unitRe).firstMatch(low);
    if (t1 != null) {
      final s = (double.parse(t1.group(1)!) * _unitSecs(t1.group(2)!)!).round();
      if (s > 0) return QuickIntent('set_timer', '$s', 'Timer');
    }
    // reminders: "remind me in 10 minutes to call mom" / "remind me to call mom in 10 minutes"
    final r1 = RegExp(r'remind\s+me\s+in\s+(\d+(?:\.\d+)?)\s*' + _unitRe + r'\s+(?:to\s+)?(.+)$').firstMatch(low);
    if (r1 != null) {
      final s = (double.parse(r1.group(1)!) * _unitSecs(r1.group(2)!)!).round();
      return QuickIntent('set_timer', '$s', r1.group(3)!.trim());
    }
    final r2 = RegExp(r'remind\s+me\s+to\s+(.+?)\s+in\s+(\d+(?:\.\d+)?)\s*' + _unitRe + r'$').firstMatch(low);
    if (r2 != null) {
      final s = (double.parse(r2.group(2)!) * _unitSecs(r2.group(3)!)!).round();
      return QuickIntent('set_timer', '$s', r2.group(1)!.trim());
    }
    final r3 = RegExp(r'(\d+(?:\.\d+)?)\s*' + _unitRe + r'\s+(?:baad|mein|me)\s+(?:mujhe\s+)?(.+?)\s+(?:yaad\s+dila(?:na|\s+do|\s+dena)?|remind\s+kar(?:na|o|\s+do)?)$').firstMatch(low);
    if (r3 != null) {
      final s = (double.parse(r3.group(1)!) * _unitSecs(r3.group(2)!)!).round();
      return QuickIntent('set_timer', '$s', r3.group(3)!.trim());
    }
    // alarms
    final isAlarm = RegExp(r'\balarm\b|wake\s+me\s+up').hasMatch(low) &&
        RegExp(r'\b(set|laga|lagao|lagana|laga\s+do|kar\s+do|karo|wake)\b').hasMatch(low);
    if (isAlarm) {
      final rel = RegExp(r'(?:in|baad)\s*(\d+(?:\.\d+)?)\s*' + _unitRe).firstMatch(low) ??
          RegExp(r'(\d+(?:\.\d+)?)\s*' + _unitRe + r'\s*(?:baad|mein|me)').firstMatch(low);
      if (rel != null) {
        final s = (double.parse(rel.group(1)!) * _unitSecs(rel.group(2)!)!).round();
        return QuickIntent('set_timer', '$s', 'Alarm');
      }
      final t = RegExp(r'(\d{1,2})(?::(\d{2}))?\s*(a\.?m\.?|p\.?m\.?)?').firstMatch(low);
      if (t == null) return null;
      var h = int.parse(t.group(1)!);
      final mi = int.tryParse(t.group(2) ?? '0') ?? 0;
      final ap = (t.group(3) ?? '').replaceAll('.', '');
      final pmWord = RegExp(r'\b(shaam|evening|raat|night|dopahar|afternoon)\b').hasMatch(low);
      if (ap == 'pm' && h < 12) {
        h += 12;
      } else if (ap == 'am' && h == 12) {
        h = 0;
      } else if (ap.isEmpty && pmWord && h < 12) {
        h += 12;
      }
      if (h > 23 || mi > 59) return null;
      return QuickIntent('set_alarm', '${h.toString().padLeft(2, '0')}:${mi.toString().padLeft(2, '0')}', '');
    }
    return null;
  }

  static String? _name(String w) {
    var n = w.replaceAll(RegExp(r'\s+(?:please|plz|now|abhi|jaldi)$'), '').trim();
    n = n.replaceFirst(RegExp(r'^(?:my|mere|meri|mera)\s+'), '').trim();
    if (n.isEmpty || n.length > 30 || n.split(' ').length > 3 || _blocked.contains(n)) {
      return null;
    }
    return n;
  }

  static QuickIntent? parse(String raw) {
    var t = raw.trim().replaceAll(RegExp(r'[.!?।]+$'), '').trim();
    t = t.replaceFirst(
        RegExp(r'^(?:hey |ok |okay )?(?:sarthi|saarthi)[,\s]+', caseSensitive: false), '');
    t = t.replaceFirst(RegExp(r'^(?:please|plz|pls)[,\s]+', caseSensitive: false), '').trim();
    final low = t.toLowerCase();
    final imgI = _imageIntent(low);
    if (imgI != null) return imgI;
    final timeI = _timeIntent(low);
    if (timeI != null) return timeI;

    final openM = RegExp(r'^(?:open|launch|start|ओपन|खोलो|खोल\s+दो|चालू\s+करो)\s+(.+)$').firstMatch(low) ??
        RegExp(r'^(.+?)\s+(?:open\s+(?:karo|kar\s+do)|kholo|khol\s+do|ओपन\s+(?:करो|कर\s+दो)|खोलो|खोल\s+दो)$')
            .firstMatch(low);
    final openWhat = openM?.group(1)?.trim();
    if (openWhat != null) {
      final url = _appUrl(openWhat);
      if (url != null) return QuickIntent('open_url', url);
    }
    if (low.isEmpty || _deva.hasMatch(low)) return null; // Devanagari -> let the AI handle it

    final callEn = RegExp(r'^(?:call|phone|dial)\s+(.+)$').firstMatch(low);
    final callHi = RegExp(
            r'^(.+?)\s+ko\s+(?:call|phone|fone?)(?:\s+(?:kar|karo|kardo|kar\s+do|laga|lagao|lagado|laga\s+do|milao|mila\s+do))?$')
        .firstMatch(low);
    final who = (callEn ?? callHi)?.group(1);
    if (who != null) {
      final w = _name(who);
      if (w != null) return QuickIntent('call', w);
    }

    final yt1 = RegExp(
            r'^(?:play|chalao|chala\s+do|bajao|baja\s+do)\s+(.+?)(?:\s+(?:on|pe|par)\s+(?:youtube|yt))?$')
        .firstMatch(low);
    final yt2 = RegExp(
            r'^(?:youtube|yt)\s+(?:pe|par|on)\s+(.+?)(?:\s+(?:play(?:\s+kar(?:o|do)?)?|chalao|chala\s+do|bajao|baja\s+do|laga\s+do|lagao))?$')
        .firstMatch(low);
    final yt3 = RegExp(
            r'^(.+?)\s+(?:play\s+kar(?:o|do)?|chalao|chala\s+do|bajao|baja\s+do|laga\s+do|lagao)(?:\s+(?:on|pe|par)\s+(?:youtube|yt))?$')
        .firstMatch(low);
    final song = (yt1 ?? yt2 ?? yt3)?.group(1)?.trim();
    if (song != null && song.length >= 2 && song.length <= 80 && !song.contains(' call')) {
      return QuickIntent('play_youtube', song);
    }
    return null;
  }
}
