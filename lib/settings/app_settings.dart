import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  String lang = 'hinglish'; // en | hi | hinglish
  bool soundOn = true; // master mute
  bool speakTyped = false; // typed sawaalon ka jawab bhi bole
  bool conversationMode = true; // jawab ke baad apne aap sunna
  bool learning = true; // learn from conversations
  bool confirmActions = false; // ask before calls/messages
  bool sharePhoneData = false; // sync usage/messages/calls to backend
  bool autoSendWhatsapp = true;
  String accessToken = '';
  String macYoutubeApp = 'YouTube';
  bool backgroundListening = false;
  String voiceGender = 'female'; // female | male
  double speechRate = 0.5;
  bool wakeWord = true;
  String userName = 'Developer';
  String backendHost = '';
  Map<String, String> contacts = {};

  SharedPreferences? _p;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    lang = _p!.getString('lang') ?? 'hinglish';
    soundOn = _p!.getBool('soundOn') ?? true;
    speakTyped = _p!.getBool('speakTyped') ?? false;
    conversationMode = _p!.getBool('conversationMode') ?? true;
    learning = _p!.getBool('learning') ?? true;
    confirmActions = _p!.getBool('confirmActionsV2') ?? false;
    sharePhoneData = _p!.getBool('sharePhoneData') ?? false;
    autoSendWhatsapp = _p!.getBool('autoSendWhatsapp') ?? true;
    accessToken = (_p!.getString('accessToken') ?? '').isNotEmpty
        ? _p!.getString('accessToken')!
        : const String.fromEnvironment('SARTHI_TOKEN');
    macYoutubeApp = _p!.getString('macYoutubeApp') ?? 'YouTube';
    backgroundListening = _p!.getBool('backgroundListeningV2') ??
        (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);
    voiceGender = _p!.getString('voiceGender') ?? 'female';
    speechRate = _p!.getDouble('speechRate') ?? 0.5;
    wakeWord = _p!.getBool('wakeWordV2') ?? true;
    userName = _p!.getString('userName') ?? 'Developer';
    backendHost = _p!.getString('backendHost') ?? '';
    final raw = _p!.getString('contacts');
    if (raw != null) {
      try {
        contacts = Map<String, String>.from(jsonDecode(raw) as Map);
      } catch (_) {}
    }
  }

  void update(void Function() change) {
    change();
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    final p = _p;
    if (p == null) return;
    await p.setString('lang', lang);
    await p.setBool('soundOn', soundOn);
    await p.setBool('speakTyped', speakTyped);
    await p.setBool('conversationMode', conversationMode);
    await p.setBool('learning', learning);
    await p.setBool('confirmActionsV2', confirmActions);
    await p.setBool('sharePhoneData', sharePhoneData);
    await p.setBool('autoSendWhatsapp', autoSendWhatsapp);
    await p.setString('accessToken', accessToken);
    await p.setString('macYoutubeApp', macYoutubeApp);
    await p.setBool('backgroundListeningV2', backgroundListening);
    await p.setString('voiceGender', voiceGender);
    await p.setDouble('speechRate', speechRate);
    await p.setBool('wakeWordV2', wakeWord);
    await p.setString('userName', userName);
    await p.setString('backendHost', backendHost);
    await p.setString('contacts', jsonEncode(contacts));
  }

  String get sttLocale => lang == 'en' ? 'en_IN' : 'hi_IN';
}

final settings = AppSettings();
