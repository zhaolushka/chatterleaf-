import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/crop_profiles.dart';
import '../logic/format.dart';
import '../logic/mood.dart';
import '../logic/plant_talk.dart';
import '../logic/status.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/plant_avatar.dart';
import 'activity_screen.dart';
import 'bed_settings_screen.dart';
import 'chat_screen.dart';
import 'devices_screen.dart';
import 'history_screen.dart';

/// Screen 3. One bed (M2, M3, M4): the character with its line, 4 gauges,
/// the action the plant asks for, and the Manual/Auto switch.
class BedScreen extends StatefulWidget {
  const BedScreen({super.key, required this.greenhouseId});
  final String greenhouseId;

  @override
  State<BedScreen> createState() => _BedScreenState();
}

class _BedScreenState extends State<BedScreen> {
  late final Stream<Greenhouse?> _bed = greenhouseRepository.watchGreenhouse(widget.greenhouseId);
  StreamSubscription<List<Device>>? _devSub;
  Map<String, bool> _devices = {};
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _devSub = greenhouseRepository
        .watchDevices(widget.greenhouseId)
        .listen((list) => setState(() => _devices = {for (final d in list) d.id: d.isOn}));
  }

  @override
  void dispose() {
    _devSub?.cancel();
    super.dispose();
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  Future<void> _doAction(Greenhouse g, PlantAction a) async {
    setState(() => _sending = true);
    final user = authRepository.currentUser;
    final result = await greenhouseRepository.setDevice(g.id, a.deviceId, a.turnOn, byName: user?.displayName ?? '');
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result == CommandResult.sent
          ? '${g.plantName}: ${PlantTalk(greenhouse: g).afterAction(a).text}'
          : 'No connection. The command will be sent when the internet is back'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: connectivity,
          builder: (context, _) => StreamBuilder<Greenhouse?>(
            stream: _bed,
            builder: (context, snap) {
              final g = snap.data;
              return Column(children: [
                ScreenHeader(
                  title: g == null ? 'Bed' : '${profileFor(g.cropKey).title} · ${g.name}',
                  right: RoundIconButton(
                    icon: Icons.tune_rounded,
                    tooltip: 'Bed settings',
                    onTap: g == null ? null : () => _open(BedSettingsScreen(greenhouseId: g.id)),
                  ),
                ),
                const OfflineBanner(),
                Expanded(child: _body(snap, g)),
              ]);
            },
          ),
        ),
      ),
    );
  }

  Widget _body(AsyncSnapshot<Greenhouse?> snap, Greenhouse? g) {
    if (snap.hasError) return ErrorMessage('Could not load the bed.\n${snap.error}');
    if (snap.connectionState == ConnectionState.waiting) return const Loading();
    if (g == null) return const ErrorMessage('Bed not found');

    final online = connectivity.online;
    final mood = moodOf(g, online: online);
    // The line changes once a minute, not on every data update.
    final talk = PlantTalk(greenhouse: g, devices: _devices, online: online, random: Random(g.id.hashCode ^ DateTime.now().minute));
    final actions = talk.suggestedActions();
    final r = g.current, s = g.settings;
    final problems = findProblems(r, s).map((p) => p.param).toSet();
    final (t, tu) = tempParts(r.airTemp, s.units);
    final light = r.light >= 1000 ? '${(r.light / 1000).toStringAsFixed(1)}k lx' : '${r.light.round()} lx';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        // The plant on a soft glow, name and mood pill — like the Figma plant screen.
        Center(child: GlowAvatar(cropKey: g.cropKey, mood: mood, size: 190, animate: true)),
        const SizedBox(height: 6),
        Center(child: Text(g.plantName, style: nunito(26, FontWeight.w800, spacing: -0.3))),
        const SizedBox(height: 8),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: needsHelp(mood) ? AppColors.forMood(mood).withValues(alpha: 0.14) : AppColors.lime,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(needsHelp(mood) ? Icons.sentiment_dissatisfied_rounded : Icons.sentiment_satisfied_alt_rounded,
                  size: 24, color: AppColors.forMood(mood)),
              const SizedBox(width: 6),
              Text(moodLabel(mood), style: nunito(18, FontWeight.w800, color: AppColors.forMood(mood))),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        SpeechBubble(text: '“${talk.statusLine()}”'),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: MetricTile(
              icon: Icons.thermostat_rounded,
              iconColor: AppColors.red,
              label: 'Air Temperature',
              value: '$t $tu',
              alert: problems.contains('airTemp'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MetricTile(
              icon: Icons.water_drop_outlined,
              iconColor: AppColors.sky,
              label: 'Soil Humidity',
              value: '${r.soilMoisture.round()}%',
              alert: problems.contains('soilMoisture'),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: MetricTile(
              icon: Icons.waves_rounded,
              iconColor: AppColors.sky,
              label: 'Air Humidity',
              value: '${r.airHumidity.round()}%',
              alert: problems.contains('airHumidity'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MetricTile(
              icon: Icons.wb_sunny_outlined,
              iconColor: AppColors.yellow,
              label: 'Light Level',
              value: light,
              alert: problems.contains('light'),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        Center(
          child: Text(
            isStale(r) ? 'Updated ${timeAgo(r.updatedAt)} — no new data' : 'Updated ${timeAgo(r.updatedAt)}',
            style: nunito(12, FontWeight.w600, color: isStale(r) ? AppColors.red : AppColors.muted),
          ),
        ),
        const SizedBox(height: 14),
        PillSegment<String>(
          options: const [('manual', 'Manual'), ('auto', 'Auto')],
          selected: g.isAuto ? 'auto' : 'manual',
          onChanged: (m) => greenhouseRepository.setMode(g.id, m),
        ),
        const SizedBox(height: 14),
        actions.isNotEmpty
            ? PillButton(
                label: actions.first.label,
                icon: Icons.grid_view_rounded,
                loading: _sending,
                onTap: () => _doAction(g, actions.first),
              )
            : PillButton(label: 'Devices', icon: Icons.toggle_on_outlined, onTap: () => _open(DevicesScreen(greenhouseId: g.id))),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: SoftPillButton(
              label: 'Chat',
              icon: Icons.chat_bubble_outline_rounded,
              onTap: () => _open(ChatScreen(greenhouseId: g.id)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SoftPillButton(
              label: 'History',
              icon: Icons.history_rounded,
              onTap: () => _open(HistoryScreen(greenhouseId: g.id)),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _Link(icon: Icons.toggle_on_outlined, label: 'Devices', onTap: () => _open(DevicesScreen(greenhouseId: g.id))),
          _Link(icon: Icons.menu_book_outlined, label: 'Log', onTap: () => _open(ActivityScreen(greenhouseId: g.id))),
        ]),
      ],
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: AppColors.muted),
        label: Text(label, style: nunito(14, FontWeight.w800, color: AppColors.muted)),
      );
}
