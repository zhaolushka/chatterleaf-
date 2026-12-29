import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
import '../logic/mood.dart';
import '../logic/plant_talk.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/plant_avatar.dart';

class _Entry {
  _Entry({required this.fromPlant, required this.text, required this.mood, this.actions = const []}) : time = DateTime.now();
  final bool fromPlant;
  final String text;
  final Mood mood;
  final List<PlantAction> actions;
  final DateTime time;
  bool actionsUsed = false;
}

/// Screen 4. Chat with the plant — Tamyr's own feature.
/// The plant answers from the bed's current data (lib/logic/plant_talk.dart)
/// and can ask for help with a button: [Water me], [Open window]…
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.greenhouseId});
  final String greenhouseId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _subs = <StreamSubscription<dynamic>>[];
  final _messages = <_Entry>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Greenhouse? _gh;
  Map<String, bool> _devices = {};
  bool _devicesLoaded = false;
  bool _typing = false;
  bool _greeted = false;

  @override
  void initState() {
    super.initState();
    _subs.add(greenhouseRepository.watchGreenhouse(widget.greenhouseId).listen((g) {
      setState(() => _gh = g);
      _greetOnce();
    }));
    _subs.add(greenhouseRepository.watchDevices(widget.greenhouseId).listen((list) {
      setState(() {
        _devices = {for (final d in list) d.id: d.isOn};
        _devicesLoaded = true;
      });
      _greetOnce();
    }));
    connectivity.addListener(_onConnectivity);
  }

  void _onConnectivity() => setState(() {});

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    connectivity.removeListener(_onConnectivity);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  PlantTalk get _talk => PlantTalk(greenhouse: _gh!, devices: _devices, online: connectivity.online);

  void _greetOnce() {
    if (_greeted || _gh == null || !_devicesLoaded) return;
    _greeted = true;
    _addPlant(_talk.greeting());
  }

  void _addPlant(PlantMessage m) {
    setState(() => _messages.add(_Entry(fromPlant: true, text: m.text, mood: _talk.mood, actions: m.actions)));
    _scrollDown();
  }

  void _addUser(String text) {
    setState(() => _messages.add(_Entry(fromPlant: false, text: text, mood: Mood.happy)));
    _scrollDown();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  /// The plant "types" for a moment, so the answer feels alive.
  Future<void> _answer(PlantMessage Function() build) async {
    setState(() => _typing = true);
    _scrollDown();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted || _gh == null) return;
    setState(() => _typing = false);
    _addPlant(build());
  }

  void _send(String text) {
    final q = text.trim();
    if (q.isEmpty || _gh == null || _typing) return;
    _input.clear();
    _addUser(q);
    _answer(() => _talk.reply(q));
  }

  Future<void> _doAction(_Entry entry, PlantAction a) async {
    final g = _gh;
    if (g == null) return;
    setState(() => entry.actionsUsed = true);
    _addUser('✓ ${a.label}');
    final result = await greenhouseRepository.setDevice(g.id, a.deviceId, a.turnOn,
        byName: authRepository.currentUser?.displayName ?? '');
    if (!mounted) return;
    if (result == CommandResult.queuedOffline) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No connection. The command will be sent when the internet is back')));
    }
    _answer(() => _talk.afterAction(a));
  }

  @override
  Widget build(BuildContext context) {
    final g = _gh;
    return Scaffold(
      body: Column(children: [
          TamyrHeader(
            back: true,
            eyebrow: g == null ? null : '${_typing ? 'typing…' : (connectivity.online ? 'Online' : 'Offline')} · ${g.name}',
            title: g?.plantName ?? 'Chat',
            image: g == null ? null : plantPhotoAsset(g.cropKey),
          ),
          const OfflineBanner(),
          Expanded(
            child: g == null
                ? const Loading()
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    itemCount: _messages.length + (_typing ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _messages.length) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SoftCard(
                              radius: 22,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              child: Text('•••', style: nunito(16, FontWeight.w900, color: AppColors.muted)),
                            ),
                          ),
                        );
                      }
                      return _MessageView(entry: _messages[i], onAction: _doAction);
                    },
                  ),
          ),
          PillRow(children: [for (final q in PlantTalk.quickQuestions) ChoicePill(label: q, onTap: () => _send(q))]),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: SoftCard(
              radius: 32,
              padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    style: nunito(15, FontWeight.w700),
                    decoration: InputDecoration(
                      hintText: 'Write to ${g?.plantName ?? 'the plant'}…',
                      hintStyle: nunito(15, FontWeight.w400, color: AppColors.muted),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Send',
                  child: Material(
                    color: AppColors.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _send(_input.text),
                      child: const SizedBox(width: 46, height: 46, child: Icon(Icons.chevron_right_rounded, color: Colors.white, size: 26)),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ]),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({required this.entry, required this.onAction});
  final _Entry entry;
  final void Function(_Entry, PlantAction) onAction;

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.sizeOf(context).width * 0.74;
    final time = formatTime(entry.time);
    if (!entry.fromPlant) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: BoxConstraints(maxWidth: maxW),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 9),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(entry.text, style: nunito(15, FontWeight.w400, color: Colors.white, height: 1.4)),
            Text('$time ✓✓', style: nunito(10, FontWeight.w700, color: const Color(0xFFDCEFD6))),
          ]),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 9),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(6),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(entry.text, style: nunito(15, FontWeight.w400, height: 1.4)),
                Text(time, style: nunito(10, FontWeight.w800, color: AppColors.muted)),
              ]),
            ),
          ),
        if (entry.actions.isNotEmpty && !entry.actionsUsed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in entry.actions)
                Material(
                  color: AppColors.lime,
                  borderRadius: BorderRadius.circular(22),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => onAction(entry, a),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      child: Text(a.label, style: nunito(14, FontWeight.w700)),
                    ),
                  ),
                ),
            ]),
          ),
      ]),
    );
  }
}
