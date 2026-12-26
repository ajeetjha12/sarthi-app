import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../chat/chat_controller.dart';
import '../device/device_service.dart';
import '../device/fast_intents.dart';
import '../device/native_bridge.dart';
import '../device/phone_sync.dart';
import '../device/pickers.dart';
import '../settings/app_settings.dart';
import '../theme.dart';
import '../voice/voice_controller.dart';
import '../widgets/chat_view.dart';
import '../widgets/image_sheet.dart';
import '../widgets/particle_orb.dart';
import '../widgets/prompt_bar.dart';
import 'history_screen.dart';
import 'mail_screen.dart';
import 'settings_screen.dart';
import 'voice_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _chat = ChatController();
  late final VoiceController _voice;
  Timer? _syncTimer;
  final _key = GlobalKey<ScaffoldState>();
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _voice = VoiceController(
      onText: (t) => _chat.send(t, voice: true),
      isBusy: () => _chat.busy,
    );
    _chat.speaker = _voice.out;
    _chat.onAction = _handleAction;
    _chat.onVoiceReplyDone = _voice.followUp;
    _chat.fastIntent = _fastIntent;
    _chat.beforeSend = (t) async {
      if (PhoneSync.looksRelevant(t)) await PhoneSync.sync(force: true);
    };
    _syncTimer = Timer.periodic(const Duration(minutes: 5), (_) => PhoneSync.sync());
    PhoneSync.sync();
    _bootVoice();
  }

  /// Starts "Hey Sarthi" listening automatically (background service on Android).
  Future<void> _bootVoice() async {
    if (Native.ok && settings.backgroundListening) {
      await Permission.microphone.request();
      await Permission.notification.request();
      Native.open('startListenService');
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _voice.dispose();
    _chat.dispose();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _handleAction(Map<String, dynamic> ev) async {
    final action = (ev['action'] ?? '').toString();
    final target = (ev['target'] ?? '').toString();
    final message = (ev['message'] ?? '').toString();
    if (action == 'generate_image') {
      final parts = message.split('|');
      _chat.generateImage(
        prompt: target,
        style: parts.isNotEmpty ? parts[0] : '',
        ratio: parts.length > 1 && parts[1].isNotEmpty ? parts[1] : '1:1',
        addUser: false,
      );
      return;
    }
    final r = await DeviceService.run(action, target, message);
    if (!r.ok) _snack(r.message);
  }

  Future<String?> _fastIntent(String text) async {
    final i = FastIntents.parse(text);
    if (i == null) return null;
    if (i.action == 'generate_image') {
      Future.delayed(const Duration(milliseconds: 60), () => _chat.generateImage(prompt: i.target, addUser: false));
      return settings.lang == 'en' ? 'Creating your image…' : 'आपकी image बना रही हूँ…';
    }
    final r = await DeviceService.run(i.action, i.target, i.message);
    if (r.notFound) return null;
    return r.message;
  }

  Future<void> _attach((Uint8List, String)? f) async {
    if (f == null) return;
    final err = await _chat.attachFile(f.$1, f.$2);
    if (err != null) _snack(err);
  }

  void _createImage() => showImageSheet(
        context,
        onGenerate: (r) => _chat.generateImage(
          prompt: r.prompt,
          style: r.style,
          ratio: r.ratio,
          model: r.model,
          reference: r.reference,
          referenceName: r.referenceName,
        ),
      );

  void _openVoice() => Navigator.of(context).push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => VoiceScreen(voice: _voice, chat: _chat),
      ));

  void _plus() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14141A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Photo library'),
            onTap: () {
              Navigator.pop(c);
              Pickers.photo(ImageSource.gallery).then(_attach);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Camera'),
            onTap: () {
              Navigator.pop(c);
              Pickers.photo(ImageSource.camera).then(_attach);
            },
          ),
          ListTile(
            leading: const Icon(Icons.insert_drive_file_outlined),
            title: const Text('File (PDF, text...)'),
            onTap: () {
              Navigator.pop(c);
              Pickers.file().then(_attach);
            },
          ),
          ListTile(
            leading: const Icon(Icons.auto_awesome_rounded),
            title: const Text('Create image'),
            onTap: () {
              Navigator.pop(c);
              _createImage();
            },
          ),
        ]),
      ),
    );
  }

  void _page(String title, Widget Function(BuildContext) body) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => Scaffold(
        backgroundColor: const Color(0xFF05050A),
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, title: Text(title)),
        body: body(ctx),
      ),
    ));
  }

  Widget _drawer() => Drawer(
        backgroundColor: const Color(0xFF0B0B10),
        child: SafeArea(
          child: ListView(children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Text('SARTHI',
                  style: TextStyle(
                      color: SC.text, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 3)),
            ),
            ListTile(
              leading: const Icon(Icons.add_rounded),
              title: const Text('New chat'),
              onTap: () {
                Navigator.pop(context);
                _chat.reset();
              },
            ),
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: const Text('History'),
              onTap: () {
                Navigator.pop(context);
                _page('History', (ctx) => HistoryScreen(onOpen: (id) async {
                      await _chat.openSession(id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    }));
              },
            ),
            ListTile(
              leading: const Icon(Icons.mail_outline_rounded),
              title: const Text('Mail'),
              onTap: () {
                Navigator.pop(context);
                _page('Mail', (ctx) => MailScreen(onPrompt: (p) {
                      Navigator.pop(ctx);
                      _chat.send(p);
                    }));
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                _page('Settings', (ctx) => SettingsScreen(onTestVoice: _voice.out.test));
              },
            ),
          ]),
        ),
      );

  Widget _roundBtn(IconData i, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF15151B),
            border: Border.all(color: Colors.white.op(.08)),
          ),
          child: Icon(i, color: SC.text, size: 22),
        ),
      );

  Widget _pill() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF15151B),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.op(.08)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          ShaderMask(
            shaderCallback: (r) => const LinearGradient(
              colors: [Color(0xFFFF4DA6), Color(0xFFB04CFF)],
            ).createShader(r),
            child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Sarthi',
                  style: TextStyle(color: SC.text, fontWeight: FontWeight.w700, fontSize: 14)),
              Text('AI Assistant', style: TextStyle(color: SC.muted, fontSize: 10)),
            ],
          ),
        ]),
      );

  static const _chips = <(IconData, String, String)>[
    (Icons.auto_awesome_rounded, 'Create Image', '__image__'),
    (Icons.alarm_rounded, 'Alarm', 'Set an alarm for '),
    (Icons.notifications_active_outlined, 'Reminder', 'Remind me in 10 minutes to '),
    (Icons.play_circle_outline_rounded, 'Play Music', 'Play '),
    (Icons.language_rounded, 'Read Webpage', 'Read this webpage and summarise it: '),
    (Icons.translate_rounded, 'Translate', 'Translate to Hindi: '),
    (Icons.notes_rounded, 'Summarise', 'Summarise: '),
    (Icons.chat_outlined, 'WhatsApp', 'Send a WhatsApp message to '),
  ];

  Widget _chipRow() => SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final c in _chips)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () {
                    if (c.$3 == '__image__') {
                      _createImage();
                    } else {
                      _input.text = c.$3;
                      _input.selection = TextSelection.collapsed(offset: _input.text.length);
                      _focus.requestFocus();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF15151B),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.white.op(.08)),
                    ),
                    child: Row(children: [
                      Icon(c.$1, size: 18, color: SC.text),
                      const SizedBox(width: 8),
                      Text(c.$2, style: const TextStyle(color: SC.text, fontSize: 13)),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _landing(double energy) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(onTap: _openVoice, child: ParticleOrb(size: 260, energy: energy)),
          const SizedBox(height: 6),
          const Text("Hi, I'm Sarthi!", style: TextStyle(color: SC.muted, fontSize: 14)),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'How can I help you today?',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700, height: 1.15),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _key,
      backgroundColor: const Color(0xFF050507),
      drawer: _drawer(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ListenableBuilder(
              listenable: Listenable.merge([_chat, _voice, settings]),
              builder: (context, _) {
                final energy = _voice.speaking ? 0.8 : (_voice.listening ? 0.5 : (_chat.busy ? 0.4 : 0.1));
                final empty = _chat.messages.isEmpty;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(children: [
                        _roundBtn(Icons.menu_rounded, () => _key.currentState?.openDrawer()),
                        Expanded(child: Center(child: _pill())),
                        _roundBtn(settings.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                            _voice.toggleSound),
                      ]),
                    ),
                    Expanded(child: empty ? _landing(energy) : ChatView(controller: _chat)),
                    if (_voice.wakeActive || _voice.inSession)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          _voice.inSession ? 'Listening… say "out" to end' : 'Say "Sarthi" to wake me',
                          style: const TextStyle(color: SC.muted, fontSize: 12),
                        ),
                      ),
                    if (empty) _chipRow(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                      child: PromptBar(
                        controller: _input,
                        focus: _focus,
                        onSend: _chat.send,
                        onMic: _openVoice,
                        onPlus: _plus,
                        onCamera: () => Pickers.photo(ImageSource.camera).then(_attach),
                        attachments: _chat.pending.map((a) => a.name).toList(),
                        uploading: _chat.uploading,
                        onRemove: _chat.removePending,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
