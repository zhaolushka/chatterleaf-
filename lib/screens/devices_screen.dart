
import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
import '../logic/plant_talk.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'activity_screen.dart';

/// Screen 5 as a page: devices of one bed, opened from the plant.
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key, required this.greenhouseId});
  final String greenhouseId;

  @override
  Widget build(BuildContext context) => Scaffold(body: DevicesView(greenhouseId: greenhouseId, back: true));
}

/// Screen 5 as a tab: pick a plant, then control its devices.
class DevicesTab extends StatefulWidget {
  const DevicesTab({super.key, required this.uid});
  final String uid;

  @override
  State<DevicesTab> createState() => _DevicesTabState();
}

class _DevicesTabState extends State<DevicesTab> {
  late final Stream<List<Greenhouse>> _stream = greenhouseRepository.watchMyGreenhouses(widget.uid);
  String? _selected;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Greenhouse>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) return ErrorMessage('Could not load the beds.\n${snap.error}');
          if (!snap.hasData) return const Loading();
          final beds = snap.data!;
          if (beds.isEmpty) return const ErrorMessage('No beds yet.');
          final id = beds.any((g) => g.id == _selected) ? _selected! : beds.first.id;
          return DevicesView(
            key: ValueKey(id),
            greenhouseId: id,
            picker: beds.length < 2
                ? null
                : PillRow(children: [
                    for (final g in beds) ChoicePill(label: g.plantName, selected: g.id == id, onTap: () => setState(() => _selected = g.id)),
                  ]),
          );
        },
      );
}

/// Devices (M3) + automatic mode switch (M4).
/// A switch shows the state FROM THE DATABASE: it flips when the write is confirmed.
class DevicesView extends StatefulWidget {
  const DevicesView({super.key, required this.greenhouseId, this.back = false, this.picker});
  final String greenhouseId;
  final bool back;
  final Widget? picker;

  @override
  State<DevicesView> createState() => _DevicesViewState();
}

class _DevicesViewState extends State<DevicesView> {
  late final Stream<List<Device>> _devices = greenhouseRepository.watchDevices(widget.greenhouseId);
  late final Stream<Greenhouse?> _bed = greenhouseRepository.watchGreenhouse(widget.greenhouseId);
  final Set<String> _sending = {};

  static const _meta = {
    'irrigation': (Icons.water_drop_outlined, PlantAction.water),
    'window': (Icons.air_rounded, PlantAction.openWindow),
    'light': (Icons.wb_sunny_outlined, PlantAction.lightOn),
    'heater': (Icons.local_fire_department_outlined, PlantAction.heaterOn),
  };

  Future<void> _toggle(Greenhouse g, Device d, bool on) async {
    setState(() => _sending.add(d.id));
    final messenger = ScaffoldMessenger.of(context);
    final result = await greenhouseRepository.setDevice(g.id, d.id, on, byName: authRepository.currentUser?.displayName ?? '');
    if (!mounted) return;
    setState(() => _sending.remove(d.id));
    if (result == CommandResult.queuedOffline) {
      messenger.showSnackBar(SnackBar(content: Text('No connection. “${d.name}” will switch when the internet is back')));
    } else if (on && _meta[d.id] != null) {
      messenger.showSnackBar(SnackBar(content: Text('${g.plantName}: ${PlantTalk(greenhouse: g).afterAction(_meta[d.id]!.$2).text}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: connectivity,
      builder: (context, _) => StreamBuilder<Greenhouse?>(
        stream: _bed,
        builder: (context, bedSnap) {
          final g = bedSnap.data;
          if (g == null) return const Loading();
          final online = connectivity.online;
          final s = g.settings;
          return StreamBuilder<List<Device>>(
            stream: _devices,
            builder: (context, snap) {
              if (snap.hasError) return ErrorMessage('Could not load devices.\n${snap.error}');
              if (!snap.hasData) return const Loading();
              final devices = snap.data!;
              return ListView(
                padding: EdgeInsets.only(bottom: widget.back ? 24 + MediaQuery.paddingOf(context).bottom : navSpace(context)),
                children: [
                  TamyrHeader(
                    back: widget.back,
                    eyebrow: '${g.name} · ${g.plantName}',
                    title: 'Devices',
                    subtitle: g.isAuto ? 'Tamyr runs the devices for you.' : 'You decide when devices run.',
                  ),
                  const OfflineBanner(),
                  if (widget.picker != null) Padding(padding: const EdgeInsets.only(top: 16), child: widget.picker!),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Column(children: [
                      ModeSwitch(auto: g.isAuto, onChanged: (v) => greenhouseRepository.setMode(g.id, v ? 'auto' : 'manual')),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
                        child: Column(children: [
                          for (var i = 0; i < devices.length; i++) ...[
                            if (i > 0) const Divider(height: 1, color: AppColors.border),
                            _row(g, devices[i], online),
                          ],
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 16, 6, 16),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Icon(Icons.info_outline_rounded, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(g.isAuto ? 'Rules are working' : 'Rules are paused in Manual', style: nunito(15, FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(
                                'In Auto, Tamyr opens the window above ${formatTemp(s.tempMax, s.units)} and waters when soil is below ${s.soilMin.round()}%.',
                                style: nunito(13, FontWeight.w400, color: AppColors.muted, height: 1.4),
                              ),
                            ]),
                          ),
                        ]),
                      ),
                      PillButton(
                        label: g.isAuto ? 'Switch to Manual' : 'Switch to Auto',
                        height: 56,
                        onTap: () => greenhouseRepository.setMode(g.id, g.isAuto ? 'manual' : 'auto'),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ActivityScreen(greenhouseId: g.id))),
                        child: Text('Activity log ›', style: nunito(14, FontWeight.w700, color: AppColors.primary)),
                      ),
                    ]),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  /// One device: icon, name, state and who switched it last, switch.
  Widget _row(Greenhouse g, Device d, bool online) {
    final sending = _sending.contains(d.id);
    final s = g.settings;
    final state = d.id == 'window' ? (d.isOn ? 'Open' : 'Closed') : (d.isOn ? 'On' : 'Off');
    final String note;
    if (sending) {
      note = 'Sending…';
    } else if (!online) {
      note = '$state · waits for connection';
    } else if (d.id == 'light' && !d.isOn) {
      note = '$state · ${s.lightOnAt}–${s.lightOffAt}';
    } else if (d.id == 'heater' && !d.isOn) {
      note = '$state · auto below ${formatTemp(s.tempMin, s.units)}';
    } else {
      note = '$state · ${byLabel(d.changedBy)}, ${timeAgo(d.changedAt)}';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
          child: Icon(_meta[d.id]?.$1 ?? Icons.power_settings_new_rounded, color: AppColors.ink, size: 21),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.name, style: nunito(16, FontWeight.w700)),
            const SizedBox(height: 2),
            Text(note, style: nunito(13, FontWeight.w400, color: online ? AppColors.muted : AppColors.red)),
          ]),
        ),
        const SizedBox(width: 8),
        PillSwitch(label: d.name, value: d.isOn, onChanged: sending ? null : (v) => _toggle(g, d, v)),
      ]),
    );
  }
}
