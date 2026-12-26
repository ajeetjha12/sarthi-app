import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../api/history_api.dart';
import '../device/native_bridge.dart';
import '../device/phone_sync.dart';
import '../settings/app_settings.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import '../widgets/memory_panel.dart';

class SettingsScreen extends StatefulWidget {
  final Future<String> Function() onTestVoice;
  const SettingsScreen({super.key, required this.onTestVoice});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with WidgetsBindingObserver {
  late final TextEditingController _name = TextEditingController(text: settings.userName);
  late final TextEditingController _host = TextEditingController(text: settings.backendHost);
  late final TextEditingController _token = TextEditingController(text: settings.accessToken);
  late final TextEditingController _macApp = TextEditingController(text: settings.macYoutubeApp);
  Map<String, bool> _status = {'usage': false, 'notifications': false, 'accessibility': false};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _name.dispose();
    _host.dispose();
    _token.dispose();
    _macApp.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final s = await Native.status();
    if (mounted) setState(() => _status = s);
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Widget _section(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Glass(
          radius: 20,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: SC.cyan, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 1)),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        ),
      );

  Widget _sw(String title, String? sub, bool v, ValueChanged<bool> f) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: sub == null ? null : Text(sub),
        value: v,
        onChanged: f,
      );

  Widget _perm(String title, String desc, bool on, String method) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(on ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            color: on ? SC.cyan : SC.muted),
        title: Text(title),
        subtitle: Text(desc, style: const TextStyle(fontSize: 12)),
        trailing: TextButton(
          onPressed: on ? null : () => Native.open(method),
          child: Text(on ? 'Enabled' : 'Enable'),
        ),
      );

  Future<void> _addContact() async {
    final n = TextEditingController();
    final p = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Add contact'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: const InputDecoration(labelText: 'Name (e.g. Rahul)')),
          TextField(
              controller: p,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Number (+91...)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && n.text.trim().isNotEmpty && p.text.trim().isNotEmpty) {
      settings.update(() => settings.contacts[n.text.trim()] = p.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text('Settings',
                    style: TextStyle(color: SC.text, fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                _section('LANGUAGE', [
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'en', label: Text('English')),
                        ButtonSegment(value: 'hi', label: Text('हिन्दी')),
                        ButtonSegment(value: 'hinglish', label: Text('Hinglish')),
                      ],
                      selected: {settings.lang},
                      onSelectionChanged: (s) => settings.update(() => settings.lang = s.first),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Used for what you say and how Sarthi answers.',
                      style: TextStyle(color: SC.muted, fontSize: 12)),
                ]),
                _section('VOICE', [
                  _sw('Sarthi speaks', 'Turn off to get text replies only.', settings.soundOn,
                      (v) => settings.update(() => settings.soundOn = v)),
                  _sw('Speak replies to typed messages too',
                      'Off = she only speaks when you talk to her.', settings.speakTyped,
                      (v) => settings.update(() => settings.speakTyped = v)),
                  _sw('Conversation mode',
                      'After she answers, she keeps listening for your next sentence.',
                      settings.conversationMode,
                      (v) => settings.update(() => settings.conversationMode = v)),
                  const SizedBox(height: 6),
                  const Text('Voice', style: TextStyle(color: SC.muted)),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'female', label: Text('Female')),
                      ButtonSegment(value: 'male', label: Text('Male')),
                    ],
                    selected: {settings.voiceGender},
                    onSelectionChanged: (s) => settings.update(() => settings.voiceGender = s.first),
                  ),
                  const SizedBox(height: 10),
                  const Text('Speech speed', style: TextStyle(color: SC.muted)),
                  Slider(
                    value: settings.speechRate,
                    min: 0.3,
                    max: 0.8,
                    onChanged: (v) => settings.update(() => settings.speechRate = v),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async => _snack(await widget.onTestVoice()),
                    icon: const Icon(Icons.volume_up_rounded),
                    label: const Text('Test voice'),
                  ),
                ]),
                _section('WAKE WORD', [
                  _sw('Listen for "Sarthi"',
                      'Say "Sarthi" once and she keeps listening until you say "out".',
                      settings.wakeWord, (v) => settings.update(() => settings.wakeWord = v)),
                  if (Native.ok) ...[
                    _sw('Keep listening in the background',
                        'Works with the screen off or the app minimised. Shows a notification.',
                        settings.backgroundListening, (v) async {
                      if (v) {
                        await Permission.microphone.request();
                        await Permission.notification.request();
                        settings.update(() {
                          settings.backgroundListening = true;
                          settings.wakeWord = true;
                        });
                        await Native.open('startListenService');
                      } else {
                        settings.update(() => settings.backgroundListening = false);
                        await Native.open('stopListenService');
                      }
                    }),
                    TextButton.icon(
                      onPressed: () => Native.open('openBatterySettings'),
                      icon: const Icon(Icons.battery_saver_rounded),
                      label: const Text('Allow background battery use'),
                    ),
                    const Text(
                      'Tip: set Sarthi to "Unrestricted" battery usage in app info so Android does not stop it.',
                      style: TextStyle(color: SC.muted, fontSize: 12),
                    ),
                  ],
                ]),
                _section('ACTIONS & DEVICE ACCESS', [
                  _sw('Auto-send WhatsApp messages',
                      'Needs Accessibility access. Sarthi presses Send for you.',
                      settings.autoSendWhatsapp,
                      (v) => settings.update(() => settings.autoSendWhatsapp = v)),
                  TextField(
                    controller: _macApp,
                    decoration: const InputDecoration(
                      labelText: 'Mac: app used for YouTube',
                      helperText: 'On the Mac, videos open in this app instead of Chrome.',
                    ),
                    onChanged: (v) => settings.update(() => settings.macYoutubeApp = v.trim()),
                  ),
                  if (!Native.ok)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('Phone access (usage, messages, calls) is only available in the Android app.',
                          style: TextStyle(color: SC.muted, fontSize: 13)),
                    )
                  else ...[
                    _perm('Usage access', 'See how long you use each app.',
                        _status['usage'] == true, 'openUsageSettings'),
                    _perm('Notification access', 'Read WhatsApp / SMS / Telegram messages as they arrive.',
                        _status['notifications'] == true, 'openNotificationSettings'),
                    _perm('Accessibility', 'Press Send in WhatsApp for you.',
                        _status['accessibility'] == true, 'openAccessibilitySettings'),
                    _perm('Display over other apps',
                        'Needed to make calls and open apps while the phone is locked or Sarthi is in the background.',
                        _status['overlay'] == true, 'openOverlaySettings'),
                    _sw('Share phone activity with Sarthi',
                        'Usage, messages and call log are sent to your own backend.',
                        settings.sharePhoneData, (v) async {
                      if (v) {
                        await Permission.phone.request();
                        await Permission.contacts.request();
                      }
                      settings.update(() => settings.sharePhoneData = v);
                      if (v) _snack(await PhoneSync.sync(force: true));
                    }),
                    Wrap(spacing: 8, children: [
                      OutlinedButton.icon(
                        onPressed: () async => _snack(await PhoneSync.sync(force: true)),
                        icon: const Icon(Icons.sync_rounded),
                        label: const Text('Sync now'),
                      ),
                      TextButton(
                        onPressed: () => Native.open('openAppSettings'),
                        child: const Text('Open app info'),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    const Text(
                      'If an option above is greyed out ("Restricted setting"): tap "Open app info", press the three dots (top right), choose "Allow restricted settings", then try again.',
                      style: TextStyle(color: SC.muted, fontSize: 12),
                    ),
                  ],
                ]),
                _section('LEARNING & MEMORY', [
                  _sw('Let Sarthi learn', 'Remembers your details, preferences and corrections.',
                      settings.learning, (v) => settings.update(() => settings.learning = v)),
                  const MemoryPanel(),
                ]),
                _section('PROFILE', [
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Your name'),
                    onChanged: (v) => settings.update(() => settings.userName = v.trim()),
                  ),
                ]),
                _section('CONTACTS (manual)', [
                  const Text('Your phone contacts are used automatically. Add numbers here only if needed.',
                      style: TextStyle(color: SC.muted, fontSize: 12)),
                  for (final e in settings.contacts.entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(e.key),
                      subtitle: Text(e.value),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => settings.update(() => settings.contacts.remove(e.key)),
                      ),
                    ),
                  TextButton.icon(
                    onPressed: _addContact,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add contact'),
                  ),
                ]),
                _section('SERVER', [
                  TextField(
                    controller: _host,
                    decoration: const InputDecoration(
                      labelText: 'Backend address',
                      hintText: 'https://xxxx.trycloudflare.com or 192.168.x.x:8000',
                    ),
                    onChanged: (v) => settings.update(() => settings.backendHost = v.trim()),
                  ),
                  TextField(
                    controller: _token,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Access token'),
                    onChanged: (v) => settings.update(() => settings.accessToken = v.trim()),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await HistoryApi.health();
                      _snack(ok ? '✅ Connected' : '❌ Could not connect (check address and token)');
                    },
                    icon: const Icon(Icons.wifi_tethering_rounded),
                    label: const Text('Test connection'),
                  ),
                ]),
                _section('DATA', [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Delete all chat history?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await HistoryApi.clearAll();
                        _snack('History deleted');
                      }
                    },
                    icon: const Icon(Icons.delete_sweep_rounded),
                    label: const Text('Clear all history'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
