import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'bed_settings_screen.dart';

/// Screen 8. Settings tab: account, beds (thresholds), demo tools, sign out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.user});
  final AppUser user;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Stream<List<Greenhouse>> _stream = greenhouseRepository.watchMyGreenhouses(widget.user.uid);

  String? _selected;

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Log out?', style: nunito(20, FontWeight.w900)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
        ],
      ),
    );
    if (ok == true) await authRepository.signOut();
  }

  void _toast(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Greenhouse>>(
      stream: _stream,
      builder: (context, snap) {
        final beds = snap.data ?? const <Greenhouse>[];
        if (beds.isEmpty) return const Loading();
        final g = beds.firstWhere((b) => b.id == _selected, orElse: () => beds.first);
        final st = g.settings;
        String n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
        void edit() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BedSettingsScreen(greenhouseId: g.id)));
        return ListView(
          padding: EdgeInsets.only(bottom: navSpace(context)),
          children: [
            TamyrHeader(eyebrow: g.place, title: 'Settings'),
            const OfflineBanner(),
            const SizedBox(height: 16),
            if (beds.length > 1) ...[
              PillRow(children: [
                for (final b in beds) ChoicePill(label: b.plantName, selected: b.id == g.id, onTap: () => setState(() => _selected = b.id)),
              ]),
              const SizedBox(height: 12),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _Panel(
                  onTap: edit,
                  child: Column(children: [
                    _limits('Auto mode limits', 'Min', 'Max', head: true),
                    _limits('Temperature, °C', n(st.tempMin), n(st.tempMax)),
                    const Divider(height: 1, color: AppColors.border),
                    _limits('Soil, %', n(st.soilMin), '—'),
                    const Divider(height: 1, color: AppColors.border),
                    _limits('Humidity, %', n(st.humidityMin), n(st.humidityMax)),
                    const Divider(height: 1, color: AppColors.border),
                    _limits('Light, lx', n(st.lightMin), '—'),
                  ]),
                ),
                const SizedBox(height: 12),
                _Panel(
                  onTap: edit,
                  child: Column(children: [
                    _line('Watering', '${st.irrigationMinutes} min each time', arrow: true),
                    const Divider(height: 1, color: AppColors.border),
                    _line('Light schedule', '${st.lightOnAt}–${st.lightOffAt}', arrow: true),
                    const Divider(height: 1, color: AppColors.border),
                    _line('Units', '°${st.units}', arrow: true),
                  ]),
                ),
                const SizedBox(height: 12),
                _Panel(child: _line(widget.user.displayName, '${widget.user.email} · ${kUseFirebase ? 'Firebase' : 'demo mode'}')),
            if (demoBackend != null) ...[
              const SizedBox(height: 20),
              Text('Demo tools', style: nunito(17, FontWeight.w800)),
              Text('For the defense: trigger the stress-test scenarios without Firebase.',
                  style: nunito(13, FontWeight.w400, color: AppColors.muted)),
              const SizedBox(height: 10),
              _Panel(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [
                  if (beds.isNotEmpty)
                    _DemoTile(
                      icon: Icons.thermostat_rounded,
                      title: 'Heat wave: ${beds.first.plantName} → 45 °C',
                      onTap: () {
                        demoBackend!.demoHeatWave(beds.first.id);
                        _toast('${beds.first.plantName} is now at 45 °C');
                      },
                    ),
                  if (beds.length > 1)
                    _DemoTile(
                      icon: Icons.water_drop_outlined,
                      title: 'Dry soil: ${beds[1].plantName} → 18 %',
                      onTap: () {
                        demoBackend!.demoDrySoil(beds[1].id);
                        _toast('${beds[1].plantName}’s soil is now at 18 %');
                      },
                    ),
                  ListenableBuilder(
                    listenable: connectivity,
                    builder: (context, _) => ListTile(
                      leading: const Icon(Icons.wifi_off_rounded, color: AppColors.ink),
                      title: Text('Simulate no internet', style: nunito(15, FontWeight.w500)),
                      trailing: PillSwitch(
                        label: 'Simulate no internet',
                        value: connectivity.simulatedOffline,
                        onChanged: connectivity.setSimulatedOffline,
                      ),
                    ),
                  ),
                  _DemoTile(
                    icon: Icons.refresh_rounded,
                    title: 'Reset demo data',
                    onTap: () {
                      demoBackend!.reset();
                      _toast('Demo data restored');
                    },
                  ),
                ]),
              ),
            ],
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: PillButton(label: 'Edit limits', height: 56, onTap: edit)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Material(
                      color: const Color(0xFFFBE4E1),
                      borderRadius: BorderRadius.circular(28),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(28),
                        onTap: _signOut,
                        child: SizedBox(height: 56, child: Center(child: Text('Log out', style: nunito(16, FontWeight.w700, color: AppColors.red)))),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _limits(String label, String min, String max, {bool head = false}) {
    final style = head ? nunito(12, FontWeight.w400, color: AppColors.muted) : nunito(15, FontWeight.w700);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: head ? 6 : 14),
      child: Row(children: [
        Expanded(child: Text(label, style: head ? style : nunito(15, FontWeight.w400))),
        SizedBox(width: 62, child: Text(min, textAlign: TextAlign.right, style: style)),
        SizedBox(width: 62, child: Text(max, textAlign: TextAlign.right, style: style)),
      ]),
    );
  }

  Widget _line(String title, String text, {bool arrow = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: nunito(15, FontWeight.w400)),
              const SizedBox(height: 2),
              Text(text, style: nunito(13, FontWeight.w400, color: AppColors.muted)),
            ]),
          ),
          if (arrow) const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 22),
        ]),
      );
}

/// White rounded block of rows.
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.onTap, this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 6)});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

class _DemoTile extends StatelessWidget {
  const _DemoTile({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppColors.ink),
        title: Text(title, style: nunito(15, FontWeight.w500)),
        trailing: const Icon(Icons.play_circle_fill_rounded, color: AppColors.limeDark, size: 30),
        onTap: onTap,
      );
}
