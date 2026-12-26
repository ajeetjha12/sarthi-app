import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../settings/app_settings.dart';
import 'native_bridge.dart';

class ActionResult {
  final bool ok;
  final bool notFound;
  final String message;
  ActionResult(this.ok, this.message, {this.notFound = false});
}

/// Runs calls / WhatsApp / YouTube / URL actions right away, no confirmation.
class DeviceService {
  static List<Contact>? _contacts;
  static DateTime? _contactsAt;
  static final _numRe = RegExp(r'^[+\d][\d\s\-]{5,}$');

  static bool get _desktop => kIsWeb || defaultTargetPlatform == TargetPlatform.macOS;

  /// Phone: normal launch. Desktop: ask the backend (running on the Mac) to open it in the
  /// Mac's own app (e.g. the YouTube app) instead of the browser.
  static Future<bool> _open(Uri uri) async {
    if (_desktop) {
      try {
        final r = await http
            .post(
              apiUri('/mac/open'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'url': uri.toString(),
                'app': uri.host.contains('youtube') ? settings.macYoutubeApp : '',
              }),
            )
            .timeout(const Duration(seconds: 8));
        if (r.statusCode == 200) return true;
      } catch (_) {}
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<ActionResult> _macRemind(int secs, String label) async {
    try {
      final r = await http
          .post(
            apiUri('/mac/remind'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'secs': secs, 'label': label}),
          )
          .timeout(const Duration(seconds: 15));
      if (r.statusCode == 200) {
        return ActionResult(true, _t('Reminder set on your Mac.', 'Mac पर reminder लगा दिया।'));
      }
      return ActionResult(false, 'Mac reminder failed (${r.statusCode}): ${r.body}');
    } catch (e) {
      return ActionResult(false, 'Mac reminder failed: $e');
    }
  }

  /// Phone contacts (name + number) so the Mac/web app can call/WhatsApp people by name.
  static Future<List<Map<String, String>>> contactList() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return [];
    try {
      if (!await Permission.contacts.isGranted) return [];
      final cs = await FlutterContacts.getContacts(withProperties: true);
      _contacts = cs;
      _contactsAt = DateTime.now();
      return [
        for (final c in cs)
          if (c.phones.isNotEmpty) {'name': c.displayName, 'number': _digits(c.phones.first.number)}
      ];
    } catch (_) {
      return [];
    }
  }

  static String _t(String en, String hi) => settings.lang == 'en' ? en : hi;

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\u0900-\u097f ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static int _score(String name, String q) {
    final n = _norm(name);
    final w = _norm(q);
    if (n.isEmpty || w.isEmpty) return 0;
    if (n == w) return 100;
    final nw = n.split(' ');
    final qw = w.split(' ');
    if (qw.every(nw.contains)) return 80;
    if (n.startsWith(w)) return 70;
    if (nw.any((x) => qw.contains(x))) return 50;
    if (n.contains(w)) return 40;
    return 0;
  }

  static String _digits(String n) => n.replaceAll(RegExp(r'[^\d+]'), '');

  static Future<String?> resolveNumber(String target) async {
    final t = target.trim();
    if (_numRe.hasMatch(t)) return _digits(t);

    var best = 0;
    String? number;
    for (final e in settings.contacts.entries) {
      final s = _score(e.key, t);
      if (s > best) {
        best = s;
        number = _digits(e.value);
      }
    }
    if (!kIsWeb) {
      try {
        if (await FlutterContacts.requestPermission(readonly: true)) {
          final stale = _contactsAt == null ||
              DateTime.now().difference(_contactsAt!) > const Duration(minutes: 10);
          if (_contacts == null || stale) {
            _contacts = await FlutterContacts.getContacts(withProperties: true);
            _contactsAt = DateTime.now();
          }
          for (final c in _contacts!) {
            if (c.phones.isEmpty) continue;
            final s = _score(c.displayName, t);
            if (s > best) {
              best = s;
              number = _digits(c.phones.first.number);
            }
          }
        }
      } catch (_) {}
    }
    if (_desktop && best < 40) {
      try {
        final r = await http.get(apiUri('/contacts')).timeout(const Duration(seconds: 8));
        if (r.statusCode == 200) {
          for (final c in (jsonDecode(utf8.decode(r.bodyBytes)) as List)) {
            final s = _score(c['name'].toString(), t);
            if (s > best) {
              best = s;
              number = _digits(c['number'].toString());
            }
          }
        }
      } catch (_) {}
    }
    return best >= 40 ? number : null;
  }

  static ActionResult _nf(String who) => ActionResult(
        false,
        _t("I couldn't find $who in your contacts.", '$who का number contacts में नहीं मिला।'),
        notFound: true,
      );

  static Future<ActionResult> run(String action, String target, String message) async {
    try {
      switch (action) {
        case 'call':
          {
            final n = await resolveNumber(target);
            if (n == null) return _nf(target);
            var ok = false;
            if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
              ok = (await FlutterPhoneDirectCaller.callNumber(n)) ?? false;
            }
            if (!ok) ok = await launchUrl(Uri(scheme: 'tel', path: n));
            return ActionResult(
              ok,
              ok
                  ? _t('Calling $target.', 'ठीक है, $target को call लगा रही हूँ।')
                  : _t('I could not start the call.', 'Call नहीं लग पाई।'),
            );
          }
        case 'whatsapp':
          {
            final n = await resolveNumber(target);
            if (n == null) return _nf(target);
            var digits = n.replaceAll(RegExp(r'\D'), '');
            if (digits.length == 10) digits = '91$digits';
            if (_desktop) {
              try {
                final r = await http
                    .post(
                      apiUri('/mac/whatsapp'),
                      headers: {'Content-Type': 'application/json'},
                      body: jsonEncode({'phone': digits, 'text': message}),
                    )
                    .timeout(const Duration(seconds: 25));
                if (r.statusCode == 200) {
                  return ActionResult(true, _t('Message sent on WhatsApp.', 'WhatsApp पर message भेज दिया।'));
                }
              } catch (_) {}
            }
            final st = await Native.status();
            final auto = settings.autoSendWhatsapp &&
                st['accessibility'] == true &&
                message.isNotEmpty;
            if (auto) await Native.armSend();
            final q = message.isNotEmpty ? '?text=${Uri.encodeComponent(message)}' : '';
            final ok = await launchUrl(Uri.parse('https://wa.me/$digits$q'),
                mode: LaunchMode.externalApplication);
            if (!ok) return ActionResult(false, _t('Could not open WhatsApp.', 'WhatsApp नहीं खुला।'));
            return ActionResult(
              true,
              auto
                  ? _t('Sending your message to $target.', '$target को message भेज रही हूँ।')
                  : _t(
                      'WhatsApp is open with your message. Tap send, or enable Accessibility in Settings so I can send it myself.',
                      'WhatsApp खुल गया है, send दबा दो। Settings में Accessibility on करो तो मैं खुद भेज दूँगी।'),
            );
          }
        case 'play_youtube':
          {
            final r = await http
                .get(apiUri('/youtube', {'q': target}))
                .timeout(const Duration(seconds: 15));
            if (r.statusCode != 200) {
              return ActionResult(false, _t("I couldn't find that on YouTube.", 'YouTube पर नहीं मिला।'));
            }
            final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
            final ok = await _open(Uri.parse(d['url'].toString()));
            final title = d['title'].toString();
            return ActionResult(
              ok,
              ok ? _t('Playing $title.', '$title चला रही हूँ।') : _t('Could not open YouTube.', 'YouTube नहीं खुला।'),
            );
          }
        case 'open_url':
          {
            final uri = Uri.tryParse(target.contains('://') ? target : 'https://$target');
            if (uri == null) return ActionResult(false, _t('Invalid link.', 'Link सही नहीं है।'));
            final ok = await _open(uri);
            return ActionResult(ok, ok ? _t('Opening it.', 'खोल रही हूँ।') : _t('Could not open it.', 'खुल नहीं पाया।'));
          }
        case 'set_alarm':
          {
            final parts = target.split(':');
            final h = int.tryParse(parts[0]) ?? 0;
            final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
            if (_desktop) {
              final now = DateTime.now();
              var at = DateTime(now.year, now.month, now.day, h, m);
              if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
              return _macRemind(at.difference(now).inSeconds, message.isEmpty ? 'Alarm' : message);
            }
            if (!Native.ok) {
              return ActionResult(false, _t('Alarms work in the Android app.', 'Alarm सिर्फ phone app में लगते हैं।'));
            }
            final ok = await Native.setAlarm(h, m, message);
            final hh = h.toString().padLeft(2, '0');
            final mm = m.toString().padLeft(2, '0');
            return ActionResult(
                ok,
                ok
                    ? _t('Alarm set for $hh:$mm.', '$hh:$mm का alarm लगा दिया।')
                    : _t('Could not set the alarm.', 'Alarm नहीं लग पाया।'));
          }
        case 'set_timer':
          {
            final secs = int.tryParse(target) ?? 60;
            if (_desktop) return _macRemind(secs, message.isEmpty ? 'Timer' : message);
            if (!Native.ok) {
              return ActionResult(false, _t('Timers work in the Android app.', 'Timer सिर्फ phone app में चलते हैं।'));
            }
            final ok = await Native.setTimer(secs, message);
            final mins = (secs / 60).toStringAsFixed(secs % 60 == 0 ? 0 : 1);
            return ActionResult(
                ok,
                ok
                    ? _t('Timer started for $mins min.', '$mins मिनट का timer चालू कर दिया।')
                    : _t('Could not start the timer.', 'Timer नहीं चल पाया।'));
          }
        default:
          return ActionResult(false, 'Unknown action: $action');
      }
    } catch (e) {
      return ActionResult(false, 'Action failed: $e');
    }
  }
}
