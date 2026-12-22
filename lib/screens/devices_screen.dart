
import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
import '../logic/plant_talk.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Screen 5. Devices (M3) + automatic mode switch (M4).
/// A switch shows the state FROM THE DATABASE: it flips when the write is confirmed.
class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key, required this.greenhouseId});
  final String greenhouseId;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  late final Stream<List<Device>> _devices = greenhouseRepository.watchDevices(widget.greenhouseId);
  late final Stream<Greenhouse?> _bed = greenhouseRepository.watchGreenhouse(widget.greenhouseId);
  final Set<String> _sending = {};

  static const _meta = {
    'irrigation': (Icons.water_drop_rounded, Color(0xFFE3EEFF), PlantAction.water),
    'window': (Icons.window_rounded, Color(0xFFDFF2DC), PlantAction.openWindow),
    'light': (Icons.lightbulb_rounded, Color(0xFFFFF2CC), PlantAction.lightOn),
    'heater': (Icons.local_fire_department_rounded, Color(0xFFFFE3DD), PlantAction.heaterOn),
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
      messenger.showSnackBar(SnackBar(content: Text('${g.plantName}: ${PlantTalk(greenhouse: g).afterAction(_meta[d.id]!.$3).text}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: connectivity,
          builder: (context, _) => StreamBuilder<Greenhouse?>(
            stream: _bed,
            builder: (context, bedSnap) {
              final g = bedSnap.data;
              final online = connectivity.online;
              return Column(children: [
                ScreenHeader(title: 'Your devices', subtitle: g == null ? null : '${g.plantName} · ${g.name}'),
                Expanded(
                  child: g == null
                      ? const Loading()
                      : StreamBuilder<List<Device>>(
                          stream: _devices,
                          builder: (context, snap) {
                            if (snap.hasError) return ErrorMessage('Could not load devices.\n${snap.error}');
                            if (!snap.hasData) return const Loading();
                            final devices = snap.data!;
                            return ListView(
                              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                              children: [
                                _StatusStrip(online: online),
                                if (!online) ...[
                                  const SizedBox(height: 16),
                                  _section('Latest Readings', trailing: 'Offline, ${timeAgo(g.current.updatedAt)}'),
                                  _readings(g),
                                ],
                                const SizedBox(height: 16),
                                _section('Device Control'),
                                for (final d in devices) _row(g, d, online),
                                const SizedBox(height: 8),
                                _smartCenter(g, online),
                              ],
                            );
                          },
                        ),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }

  Widget _section(String title, {String? trailing}) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Row(children: [
          Expanded(child: Text(title, style: nunito(18, FontWeight.w800))),
          if (trailing != null) Text(trailing, style: nunito(12, FontWeight.w600, color: AppColors.muted)),
        ]),
      );

  /// M8 (Figma m9): the last saved readings, clearly marked as old.
  Widget _readings(Greenhouse g) {
    final r = g.current;
    final (t, u) = tempParts(r.airTemp, g.settings.units);
    return Column(children: [
      Row(children: [
        Expanded(child: MetricTile(icon: Icons.thermostat_rounded, iconColor: AppColors.muted, label: 'Air Temperature', value: '$t $u')),
        const SizedBox(width: 10),
        Expanded(child: MetricTile(icon: Icons.water_drop_outlined, iconColor: AppColors.muted, label: 'Soil Moisture', value: '${r.soilMoisture.round()} %')),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: MetricTile(icon: Icons.waves_rounded, iconColor: AppColors.muted, label: 'Air Humidity', value: '${r.airHumidity.round()} %')),
        const SizedBox(width: 10),
        Expanded(child: MetricTile(icon: Icons.wb_sunny_outlined, iconColor: AppColors.muted, label: 'Light Intensity', value: formatLux(r.light))),
      ]),
    ]);
  }

  /// One device: icon, name, who switched it last (or the schedule), switch.
  Widget _row(Greenhouse g, Device d, bool online) {
    final meta = _meta[d.id];
    final sending = _sending.contains(d.id);
    final s = g.settings;
    final String note;
    if (sending) {
      note = 'Sending…';
    } else if (!online) {
      note = d.isOn ? 'Was On · waits for connection' : 'Was Off · waits for connection';
    } else if (d.id == 'light') {
      note = 'Schedule: ${s.lightOnAt} – ${s.lightOffAt}';
    } else if (d.id == 'heater') {
      note = 'Auto: by temp (< ${formatTemp(s.tempMin, s.units)})';
    } else {
      note = 'Last: ${byLabel(d.changedBy)}, ${timeAgo(d.changedAt)}';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: d.isOn ? AppColors.primary : Colors.transparent, width: 1.5),
          boxShadow: AppColors.softShadow,
        ),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: d.isOn ? AppColors.lime : AppColors.field, shape: BoxShape.circle),
            child: Icon(meta?.$1 ?? Icons.power_settings_new_rounded, color: d.isOn ? AppColors.black : AppColors.muted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.name, style: nunito(16, FontWeight.w800)),
              const SizedBox(height: 2),
              Text(note, style: nunito(12, FontWeight.w600, color: online ? AppColors.muted : AppColors.red), maxLines: 2),
            ]),
          ),
          const SizedBox(width: 8),
          PillSwitch(label: d.name, value: d.isOn, onChanged: sending ? null : (v) => _toggle(g, d, v)),
        ]),
      ),
    );
  }

  /// Figma "Smart Control Center": the Auto switch and the rules it uses (M4).
  Widget _smartCenter(Greenhouse g, bool online) {
    final s = g.settings;
    Widget rule(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: nunito(13, FontWeight.w600, color: AppColors.ink))),
          ]),
        );
    return SoftCard(
      color: AppColors.field,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Smart Control Center', style: nunito(16, FontWeight.w800)),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.smart_toy_outlined, color: AppColors.black),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Auto Mode', style: nunito(15, FontWeight.w800)),
              Text(!online ? 'Unavailable without connection' : (g.isAuto ? 'Smart rules enabled' : 'Off — you control the devices'),
                  style: nunito(12, FontWeight.w600, color: !online ? AppColors.red : AppColors.muted)),
            ]),
          ),
          PillSwitch(
            label: 'Auto mode',
            value: g.isAuto,
            onChanged: (v) => greenhouseRepository.setMode(g.id, v ? 'auto' : 'manual'),
          ),
        ]),
        const Divider(height: 22, color: AppColors.border),
        rule(Icons.window_rounded, 'If temperature > ${formatTemp(s.tempMax, s.units)} → open window'),
        rule(Icons.water_drop_outlined, 'If soil humidity < ${s.soilMin.round()} % → water plants'),
      ]),
    );
  }
}

/// Green "all online" strip, or the red "no connection" card (Figma m5 / m9).
class _StatusStrip extends StatelessWidget {
  const _StatusStrip({required this.online});
  final bool online;

  @override
  Widget build(BuildContext context) {
    if (online) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.black),
          const SizedBox(width: 10),
          Text('All devices are online', style: nunito(14, FontWeight.w700, color: AppColors.black)),
        ]),
      );
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.red.withValues(alpha: 0.4)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.wifi_off_rounded, color: AppColors.red),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('No connection to the greenhouse', style: nunito(15, FontWeight.w800, color: AppColors.red)),
            const SizedBox(height: 2),
            Text('Readings are not updating. Commands are saved and will be sent when the connection is back.',
                style: nunito(12, FontWeight.w600, color: AppColors.ink, height: 1.35)),
          ]),
        ),
      ]),
    );
  }
}
