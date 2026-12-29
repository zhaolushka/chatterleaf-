import 'dart:async';
import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
import '../logic/mood.dart';
import '../logic/plant_talk.dart';
import '../logic/status.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/plant_avatar.dart';
import 'bed_settings_screen.dart';
import 'chat_screen.dart';
import 'devices_screen.dart';
import 'history_screen.dart';

/// Screen 3. One bed (M2, M3, M4): the plant photo with its line, 4 readings,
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
      body: ListenableBuilder(
        listenable: connectivity,
        builder: (context, _) => StreamBuilder<Greenhouse?>(stream: _bed, builder: (context, snap) => _body(snap, snap.data)),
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
    final (t, _) = tempParts(r.airTemp, s.units);
    final light = r.light >= 1000 ? '${(r.light / 1000).toStringAsFixed(1)}k' : '${r.light.round()}';
    final top = MediaQuery.paddingOf(context).top;
    final (_, tone, _) = AppColors.tone(mood);

    return ListView(
      padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        SizedBox(
          height: 540 + top,
          child: Stack(children: [
            // The plant fills the right side; readings float over it on the left.
            Positioned(
              left: 104,
              right: 4,
              top: top + 130,
              bottom: 62,
              child: LayoutBuilder(
                builder: (context, box) => Align(
                  alignment: Alignment.bottomCenter,
                  child: PlantAvatar(cropKey: g.cropKey, mood: mood, size: min(box.maxHeight, box.maxWidth * 1.45), animate: true),
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              top: top + 12,
              child: Row(children: [
                RoundIconButton(icon: Icons.chevron_left_rounded, tooltip: 'Back', size: 44, onTap: () => Navigator.of(context).maybePop()),
                const Spacer(),
                _Glass(
                  radius: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: tone, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(mood == Mood.sleepy ? 'No data' : moodLabel(mood), style: nunito(14, FontWeight.w700)),
                  ]),
                ),
                const SizedBox(width: 8),
                RoundIconButton(icon: Icons.tune_rounded, tooltip: 'Bed settings', size: 44, onTap: () => _open(BedSettingsScreen(greenhouseId: g.id))),
              ]),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: top + 70,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(g.plantName, style: nunito(34, FontWeight.w800, height: 1.15, spacing: -0.7), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('${g.name} · updated ${timeAgo(r.updatedAt)}', style: nunito(14, FontWeight.w400, color: isStale(r) ? AppColors.red : AppColors.muted)),
              ]),
            ),
            Positioned(
              left: 18,
              top: top + 146,
              child: Column(children: [
                _Reading(label: 'Air', value: '$t°', icon: Icons.thermostat_rounded, alert: problems.contains('airTemp')),
                const SizedBox(height: 8),
                _Reading(label: 'Soil', value: '${r.soilMoisture.round()}%', icon: Icons.eco_outlined, alert: problems.contains('soilMoisture')),
                const SizedBox(height: 8),
                _Reading(label: 'Humidity', value: '${r.airHumidity.round()}%', icon: Icons.water_drop_outlined, alert: problems.contains('airHumidity')),
                const SizedBox(height: 8),
                _Reading(label: 'Light, lx', value: light, icon: Icons.wb_sunny_outlined, alert: problems.contains('light')),
              ]),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 0,
              child: GestureDetector(
                onTap: () => _open(ChatScreen(greenhouseId: g.id)),
                child: _Glass(
                  radius: 22,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Image.asset('assets/images/logo.png', width: 28, height: 28),
                    const SizedBox(width: 12),
                    Expanded(child: Text('“${talk.statusLine()}”', style: nunito(14, FontWeight.w400, height: 1.35))),
                  ]),
                ),
              ),
            ),
          ]),
        ),
        const OfflineBanner(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Column(children: [
            Row(children: [
              _modePill(g, 'manual', 'Manual'),
              const SizedBox(width: 6),
              _modePill(g, 'auto', 'Auto'),
              const Spacer(),
              _Link(label: 'Chat', onTap: () => _open(ChatScreen(greenhouseId: g.id))),
              _Link(label: 'History', onTap: () => _open(HistoryScreen(greenhouseId: g.id))),
            ]),
            const SizedBox(height: 10),
            actions.isNotEmpty
                ? _BigAction(label: actions.first.label, icon: _iconFor(actions.first), loading: _sending, onTap: () => _doAction(g, actions.first))
                : _BigAction(label: 'Devices', icon: Icons.grid_view_rounded, onTap: () => _open(DevicesScreen(greenhouseId: g.id))),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 4),
              _Link(label: 'All devices', onTap: () => _open(DevicesScreen(greenhouseId: g.id))),
            ],
          ]),
        ),
      ],
    );
  }

  static IconData _iconFor(PlantAction a) => switch (a.deviceId) {
        'irrigation' => Icons.water_drop_outlined,
        'window' => Icons.air_rounded,
        'heater' => Icons.local_fire_department_outlined,
        _ => Icons.wb_sunny_outlined,
      };

  Widget _modePill(Greenhouse g, String mode, String label) {
    final on = g.mode == mode;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => greenhouseRepository.setMode(g.id, mode),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            child: Text(label, style: nunito(13, FontWeight.w700, color: on ? Colors.white : AppColors.ink)),
          ),
        ),
      ),
    );
  }
}

/// Half-transparent white panel over the plant photo.
class _Glass extends StatelessWidget {
  const _Glass({required this.child, required this.padding, required this.radius});
  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: const Color(0xBFFFFFFF),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: Colors.white),
            ),
            child: child,
          ),
        ),
      );
}

class _Reading extends StatelessWidget {
  const _Reading({required this.label, required this.value, required this.icon, required this.alert});
  final String label;
  final String value;
  final IconData icon;
  final bool alert;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 102,
        child: _Glass(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(label, style: nunito(12, FontWeight.w400), maxLines: 1)),
              Icon(icon, size: 14, color: AppColors.muted),
            ]),
            Text(value, style: nunito(21, FontWeight.w800, color: alert ? AppColors.red : AppColors.ink), maxLines: 1),
          ]),
        ),
      );
}

/// Big green button with a white icon circle: what the plant asks for.
class _BigAction extends StatelessWidget {
  const _BigAction({required this.label, required this.icon, required this.onTap, this.loading = false});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: loading ? null : onTap,
          child: Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white,
                child: loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary))
                    : Icon(icon, color: AppColors.primary, size: 23),
              ),
              Expanded(child: Text(label, textAlign: TextAlign.center, style: nunito(16, FontWeight.w800, color: Colors.white))),
              const SizedBox(width: 48, child: Icon(Icons.chevron_right_rounded, color: Color(0xCCFFFFFF))),
            ]),
          ),
        ),
      );
}

class _Link extends StatelessWidget {
  const _Link({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 44)),
        child: Text('$label ›', style: nunito(14, FontWeight.w700, color: AppColors.primary)),
      );
}
