import 'dart:async';

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
import '../logic/mood.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/plant_avatar.dart';
import 'bed_screen.dart';

/// Screen 2. Home (M2). Scenario 1: understand in 5 seconds whether all is
/// fine — the greenhouse card on top, then every plant with its mood.
class GardensScreen extends StatefulWidget {
  const GardensScreen({super.key, required this.user, required this.unread, required this.onOpenAlerts});
  final AppUser user;
  final int unread;
  final VoidCallback onOpenAlerts;

  @override
  State<GardensScreen> createState() => _GardensScreenState();
}

class _GardensScreenState extends State<GardensScreen> {
  late final Stream<List<Greenhouse>> _stream = greenhouseRepository.watchMyGreenhouses(widget.user.uid);
  final Map<String, StreamSubscription<List<Device>>> _deviceSubs = {};
  final Map<String, bool> _windows = {};
  String _query = '';

  @override
  void dispose() {
    for (final s in _deviceSubs.values) {
      s.cancel();
    }
    super.dispose();
  }

  /// The card shows whether any window is open, so listen to every bed's devices.
  void _watchWindows(List<Greenhouse> beds) {
    for (final g in beds) {
      if (_deviceSubs.containsKey(g.id)) continue;
      _deviceSubs[g.id] = greenhouseRepository.watchDevices(g.id).listen((list) {
        if (!mounted) return;
        setState(() => _windows[g.id] = list.any((d) => d.id == 'window' && d.isOn));
      });
    }
  }

  void _open(Greenhouse g) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BedScreen(greenhouseId: g.id)));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: connectivity,
      builder: (context, _) => StreamBuilder<List<Greenhouse>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) return ErrorMessage('Could not load the beds.\n${snap.error}');
          if (!snap.hasData) return const Loading();
          final beds = snap.data!;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _watchWindows(beds);
          });
          final online = connectivity.online;
          final q = _query.trim().toLowerCase();
          final shown = beds.where((g) => q.isEmpty || '${g.plantName} ${g.name}'.toLowerCase().contains(q)).toList();
          final firstName = widget.user.displayName.trim().split(' ').first;

          return ListView(
            padding: EdgeInsets.only(bottom: navSpace(context)),
            children: [
              // The greenhouse card overlaps the bottom of the header, as in the design.
              TamyrHeader(
                  eyebrow: DateFormat('EEEE, d MMMM').format(DateTime.now()),
                  title: 'Hello, ${firstName.isEmpty ? 'friend' : firstName}',
                  bottom: 56,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      style: nunito(14, FontWeight.w500),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Search plants',
                        hintStyle: nunito(14, FontWeight.w400, color: AppColors.muted),
                        prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.muted),
                        contentPadding: const EdgeInsets.symmetric(vertical: 13),
                        border: _round,
                        enabledBorder: _round,
                        focusedBorder: _round,
                      ),
                    ),
                  ),
              ),
              const OfflineBanner(),
              if (beds.isEmpty)
                const ErrorMessage('No beds yet. In Firebase mode run the simulator: npm run seed')
              else ...[
                Transform.translate(
                  offset: const Offset(0, -34),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: _GreenhouseCard(beds: beds, online: online, windowOpen: _windows.values.any((v) => v), onOpen: _open),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Text('My plants', style: nunito(17, FontWeight.w800)),
                    ),
                    const SizedBox(height: 12),
                    if (shown.isEmpty)
                      const ErrorMessage('No plant with this name.')
                    else
                      LayoutBuilder(builder: (context, box) {
                        final width = ((box.maxWidth - 32 - 20) / 3).clamp(104.0, 150.0);
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(children: [
                            for (var i = 0; i < shown.length; i++) ...[
                              if (i > 0) const SizedBox(width: 10),
                              SizedBox(width: width, child: _PlantCard(greenhouse: shown[i], online: online, onTap: () => _open(shown[i]))),
                            ],
                          ]),
                        );
                      }),
                  ]),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static final _round = OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none);
}

/// Average readings of the whole greenhouse + how many plants need help.
class _GreenhouseCard extends StatelessWidget {
  const _GreenhouseCard({required this.beds, required this.online, required this.windowOpen, required this.onOpen});
  final List<Greenhouse> beds;
  final bool online;
  final bool windowOpen;
  final void Function(Greenhouse) onOpen;

  double _avg(double Function(Readings) f) => beds.map((g) => f(g.current)).reduce((a, b) => a + b) / beds.length;

  @override
  Widget build(BuildContext context) {
    final need = beds.where((g) => needsHelp(moodOf(g, online: online))).toList();
    final (t, _) = tempParts(_avg((r) => r.airTemp), beds.first.settings.units);
    final light = _avg((r) => r.light);
    final autos = beds.where((g) => g.isAuto).length;
    final (String status, Color color) = !online
        ? ('No connection', AppColors.muted)
        : need.isEmpty
            ? ('All plants are happy', AppColors.primary)
            : (need.length == 1 ? '1 plant needs you' : '${need.length} plants need you', AppColors.red);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      elevation: 8,
      shadowColor: const Color(0x331E2A16),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: need.isEmpty ? null : () => onOpen(need.first),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(beds.first.place, style: nunito(13, FontWeight.w400, color: AppColors.muted), maxLines: 2),
                  const SizedBox(height: 4),
                  Text(status, style: nunito(13, FontWeight.w700, color: color)),
                ]),
              ),
              const SizedBox(width: 8),
              Text('$t°', style: nunito(34, FontWeight.w800, spacing: -0.7, height: 1.1)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _stat(Icons.water_drop_outlined, '${_avg((r) => r.airHumidity).round()}%', 'Humidity'),
              _stat(Icons.eco_outlined, '${_avg((r) => r.soilMoisture).round()}%', 'Soil'),
              _stat(Icons.wb_sunny_outlined, light >= 1000 ? '${(light / 1000).toStringAsFixed(1)}k lx' : '${light.round()} lx', 'Light'),
              _stat(Icons.air_rounded, windowOpen ? 'Open' : 'Closed', 'Window'),
            ]),
            const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1, color: AppColors.border)),
            Row(children: [
              Container(width: 7, height: 7, decoration: BoxDecoration(color: online ? const Color(0xFF7DBA3C) : AppColors.muted, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${online ? 'Live' : 'Offline'} · updated ${timeAgo(beds.first.current.updatedAt)}',
                    style: nunito(12, FontWeight.w400, color: AppColors.muted), overflow: TextOverflow.ellipsis),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: AppColors.lime, borderRadius: BorderRadius.circular(20)),
                child: Text(autos == 0 ? 'Manual' : (autos == beds.length ? 'Auto' : 'Auto: $autos of ${beds.length}'), style: nunito(12, FontWeight.w700)),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _stat(IconData icon, String value, String label) => Expanded(
        child: Column(children: [
          Icon(icon, size: 19, color: AppColors.muted),
          const SizedBox(height: 3),
          FittedBox(child: Text(value, style: nunito(15, FontWeight.w800))),
          Text(label, style: nunito(11, FontWeight.w400, color: AppColors.muted), maxLines: 1),
        ]),
      );
}

/// White card: photo on a coloured circle, name, bed, mood, soil water bar.
class _PlantCard extends StatelessWidget {
  const _PlantCard({required this.greenhouse, required this.online, required this.onTap});
  final Greenhouse greenhouse;
  final bool online;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = greenhouse;
    final mood = moodOf(g, online: online);
    final (bg, fg, bar) = AppColors.tone(mood);
    final soil = g.current.soilMoisture.clamp(0, 100).toDouble();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
          child: Column(children: [
            SizedBox(
              width: 92,
              height: 100,
              child: Stack(alignment: Alignment.bottomCenter, children: [
                Container(width: 82, height: 82, decoration: BoxDecoration(color: bg, shape: BoxShape.circle)),
                Positioned(bottom: 3, child: PlantAvatar(cropKey: g.cropKey, mood: mood, size: 95, shadow: false)),
              ]),
            ),
            const SizedBox(height: 8),
            Text(g.plantName, style: nunito(14, FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(g.name, style: nunito(11, FontWeight.w400, color: AppColors.muted)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
              child: Text(mood == Mood.sleepy ? 'No data' : moodLabel(mood), style: nunito(11, FontWeight.w800, color: fg)),
            ),
            const SizedBox(height: 10),
            Row(children: [
              const Icon(Icons.water_drop_outlined, size: 12, color: AppColors.muted),
              const SizedBox(width: 4),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(value: soil / 100, minHeight: 5, color: bar, backgroundColor: AppColors.track),
                ),
              ),
              const SizedBox(width: 5),
              Text('${soil.round()}%', style: nunito(11, FontWeight.w400, color: AppColors.muted)),
            ]),
          ]),
        ),
      ),
    );
  }
}
