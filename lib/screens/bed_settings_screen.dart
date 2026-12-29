import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/crop_profiles.dart';
import '../logic/mood.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/plant_avatar.dart';

/// Bed settings (M7): crop profile, thresholds, light schedule, units.
/// Wrong values (for example −50 %) are rejected — see GreenhouseSettings.validate().
/// Saved thresholds are used by automation immediately.
class BedSettingsScreen extends StatefulWidget {
  const BedSettingsScreen({super.key, required this.greenhouseId});
  final String greenhouseId;

  @override
  State<BedSettingsScreen> createState() => _BedSettingsScreenState();
}

class _BedSettingsScreenState extends State<BedSettingsScreen> {
  static const _fields = [
    ('tempMin', 'Min temp, °C'),
    ('tempMax', 'Max temp, °C'),
    ('humidityMin', 'Min air humidity, %'),
    ('humidityMax', 'Max air humidity, %'),
    ('soilMin', 'Water when soil below, %'),
    ('irrigationMinutes', 'Watering time, min'),
    ('lightOnAt', 'Lights on (HH:MM)'),
    ('lightOffAt', 'Lights off (HH:MM)'),
  ];

  final _c = {for (final f in _fields) f.$1: TextEditingController()};
  Greenhouse? _g;
  String _units = 'C';
  String? _profile;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  Future<void> _load() async {
    final g = await greenhouseRepository.watchGreenhouse(widget.greenhouseId).first;
    if (!mounted || g == null) return;
    final s = g.settings;
    _c['tempMin']!.text = _n(s.tempMin);
    _c['tempMax']!.text = _n(s.tempMax);
    _c['humidityMin']!.text = _n(s.humidityMin);
    _c['humidityMax']!.text = _n(s.humidityMax);
    _c['soilMin']!.text = _n(s.soilMin);
    _c['irrigationMinutes']!.text = '${s.irrigationMinutes}';
    _c['lightOnAt']!.text = s.lightOnAt;
    _c['lightOffAt']!.text = s.lightOffAt;
    setState(() {
      _g = g;
      _units = s.units;
      _profile = g.cropKey;
    });
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _applyProfile(CropProfile p) {
    setState(() {
      _profile = p.key;
      _c['tempMin']!.text = _n(p.preset.tempMin);
      _c['tempMax']!.text = _n(p.preset.tempMax);
      _c['humidityMin']!.text = _n(p.preset.humidityMin);
      _c['humidityMax']!.text = _n(p.preset.humidityMax);
      _c['soilMin']!.text = _n(p.preset.soilMin);
      _error = null;
    });
  }

  double? _num(String key) => double.tryParse(_c[key]!.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    final g = _g;
    if (g == null) return;
    setState(() => _error = null);
    for (final f in _fields.where((f) => !f.$1.startsWith('light'))) {
      if (_num(f.$1) == null) {
        setState(() => _error = '“${f.$2}” must be a number');
        return;
      }
    }
    final settings = GreenhouseSettings(
      tempMin: _num('tempMin')!,
      tempMax: _num('tempMax')!,
      humidityMin: _num('humidityMin')!,
      humidityMax: _num('humidityMax')!,
      soilMin: _num('soilMin')!,
      irrigationMinutes: _num('irrigationMinutes')!.round(),
      lightMin: g.settings.lightMin,
      lightOnAt: _c['lightOnAt']!.text.trim(),
      lightOffAt: _c['lightOffAt']!.text.trim(),
      units: _units,
    );
    final error = settings.validate();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      // Offline, Firestore saves later, so we don't wait longer than 5 seconds.
      await greenhouseRepository.updateSettings(g.id, settings).timeout(const Duration(seconds: 5), onTimeout: () {});
      messenger.showSnackBar(SnackBar(content: Text('Saved. ${g.plantName} will use the new thresholds right away.')));
      navigator.pop();
    } catch (e) {
      setState(() => _error = 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _box(String key) => SizedBox(
        width: 74,
        child: TextField(
          controller: _c[key],
          textAlign: TextAlign.center,
          keyboardType: key.startsWith('light')
              ? TextInputType.datetime
              : const TextInputType.numberWithOptions(decimal: true, signed: true),
          style: nunito(16, FontWeight.w700),
          decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10)),
        ),
      );

  Widget _thresholdRow(String label, String minKey, String? maxKey) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Expanded(child: Text(label, style: nunito(14, FontWeight.w600))),
          _box(minKey),
          const SizedBox(width: 8),
          maxKey == null
              ? SizedBox(width: 74, child: Text('—', textAlign: TextAlign.center, style: nunito(16, FontWeight.w600, color: AppColors.muted)))
              : _box(maxKey),
        ]),
      );

  Widget _scheduleRow(IconData icon, String label, String key) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: nunito(14, FontWeight.w600))),
          _box(key),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final g = _g;
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(children: [
          TamyrHeader(back: true, eyebrow: g == null ? null : '${g.plantName} · ${g.name}', title: 'Limits'),
          const OfflineBanner(),
          Expanded(
            child: g == null
                ? const Loading()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                    children: [
                      Text('Plant profile', style: nunito(16, FontWeight.w800)),
                      const SizedBox(height: 8),
                      Row(children: [
                        for (final p in mainProfiles.map(profileFor)) ...[
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _applyProfile(p),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: _profile == p.key ? AppColors.primary : AppColors.border, width: _profile == p.key ? 2.5 : 1),
                                ),
                                child: Column(children: [
                                  PlantAvatar(cropKey: p.key, mood: Mood.happy, size: 46, shadow: false),
                                  Text(p.title, style: nunito(12, FontWeight.w900), overflow: TextOverflow.ellipsis),
                                  Text(p.idealTemp.replaceAll(' °C', '°'), style: nunito(11, FontWeight.w700, color: AppColors.muted)),
                                ]),
                              ),
                            ),
                          ),
                          if (p.key != mainProfiles.last) const SizedBox(width: 8),
                        ],
                      ]),
                      const SizedBox(height: 14),
                      // Figma "Thresholds for Automatic Mode": Parameter | Min | Max.
                      SoftCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Thresholds for Automatic Mode', style: nunito(16, FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text('New thresholds are applied after saving.', style: nunito(12, FontWeight.w500, color: AppColors.muted)),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(child: Text('Parameter', style: nunito(12, FontWeight.w700, color: AppColors.muted))),
                            SizedBox(width: 74, child: Text('Min', textAlign: TextAlign.center, style: nunito(12, FontWeight.w700, color: AppColors.muted))),
                            const SizedBox(width: 8),
                            SizedBox(width: 74, child: Text('Max', textAlign: TextAlign.center, style: nunito(12, FontWeight.w700, color: AppColors.muted))),
                          ]),
                          const SizedBox(height: 6),
                          _thresholdRow('Temperature, °C', 'tempMin', 'tempMax'),
                          _thresholdRow('Air Humidity, %', 'humidityMin', 'humidityMax'),
                          _thresholdRow('Soil Moisture, %', 'soilMin', null),
                          const SizedBox(height: 4),
                          Text('Min ≤ Max · Humidity from 0 to 100 %', style: nunito(11, FontWeight.w500, color: AppColors.muted)),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      SoftCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Irrigation and Light Schedule', style: nunito(16, FontWeight.w800)),
                          const SizedBox(height: 12),
                          _scheduleRow(Icons.water_drop_outlined, 'Watering time, min', 'irrigationMinutes'),
                          _scheduleRow(Icons.wb_sunny_outlined, 'Lights on (HH:MM)', 'lightOnAt'),
                          _scheduleRow(Icons.nightlight_outlined, 'Lights off (HH:MM)', 'lightOffAt'),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      Row(children: [
                        Text('Units', style: nunito(15, FontWeight.w900)),
                        const Spacer(),
                        SizedBox(
                          width: 170,
                          child: PillSegment<String>(
                            options: const [('C', '°C'), ('F', '°F')],
                            selected: _units,
                            onChanged: (v) => setState(() => _units = v),
                          ),
                        ),
                      ]),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: const Color(0xFFFFE9E7), borderRadius: BorderRadius.circular(20)),
                          child: Text(_error!, style: nunito(14, FontWeight.w800, color: const Color(0xFFC62F35))),
                        ),
                      ],
                      const SizedBox(height: 22),
                      PillButton(label: 'Save', loading: _saving, onTap: _save),
                      const SizedBox(height: 10),
                      Center(
                        child: Text('Invalid values (e.g. −50 %) won’t be saved',
                            style: nunito(13, FontWeight.w700, color: AppColors.muted)),
                      ),
                    ],
                  ),
          ),
        ]),
      ),
    );
  }
}
