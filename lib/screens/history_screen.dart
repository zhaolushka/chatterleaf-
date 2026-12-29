import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
import '../logic/mood.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

enum _Period { day, week, month }

enum _Param { temp, soil, air, light }

/// Screen 6. History (M6), as in the Figma "History" screen: pick a parameter
/// and a period, see the current value, a chart with the normal zone and a
/// short observation. Scenario 4: find when the plant lacked water.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.greenhouseId});
  final String greenhouseId;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _Period _period = _Period.week;
  _Param _param = _Param.soil;
  late final Stream<Greenhouse?> _bed = greenhouseRepository.watchGreenhouse(widget.greenhouseId);
  late Stream<List<HistoryPoint>> _points = _load();

  Stream<List<HistoryPoint>> _load() => greenhouseRepository.watchHistory(widget.greenhouseId, _span(_period));

  static Duration _span(_Period p) => switch (p) {
        _Period.day => const Duration(days: 1),
        _Period.week => const Duration(days: 7),
        _Period.month => const Duration(days: 31),
      };

  void _setPeriod(_Period p) => setState(() {
        _period = p;
        _points = _load();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<Greenhouse?>(
        stream: _bed,
        builder: (context, bedSnap) {
          final g = bedSnap.data;
          if (g == null) return const Loading();
          return StreamBuilder<List<HistoryPoint>>(
            stream: _points,
            builder: (context, snap) => ListView(
              padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                TamyrHeader(back: true, eyebrow: '${g.plantName} · ${g.name}', title: 'History'),
                const SizedBox(height: 16),
                if (snap.hasError)
                  ErrorMessage('Could not load history.\n${snap.error}')
                else if (!snap.hasData)
                  const Padding(padding: EdgeInsets.all(40), child: Loading())
                else
                  _content(g, snap.data!),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _content(Greenhouse g, List<HistoryPoint> all) {
    final now = DateTime.now();
    final from = now.subtract(_span(_period));
    final pts = all.where((p) => p.ts.isAfter(from)).toList()..sort((a, b) => a.ts.compareTo(b.ts));
    final spec = _ParamSpec.of(_param, g.settings);
    final values = [for (final p in pts) (p.ts, spec.read(p))];
    final current = spec.read(HistoryPoint(
      ts: now,
      airTemp: g.current.airTemp,
      airHumidity: g.current.airHumidity,
      soilMoisture: g.current.soilMoisture,
      light: g.current.light,
    ));

    final range = _period == _Period.day
        ? 'Last 24 hours'
        : '${DateFormat.MMMd().format(from)} – ${DateFormat.MMMd().format(now)} · ${_period == _Period.week ? 7 : 31} days';

    return Column(children: [
      PillRow(children: [
        for (final p in _Param.values)
          ChoicePill(label: _ParamSpec.of(p, g.settings).title, selected: p == _param, onTap: () => setState(() => _param = p)),
      ]),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${spec.title} now', style: nunito(13, FontWeight.w400, color: AppColors.muted)),
                    Text(spec.format(current),
                        style: nunito(34, FontWeight.w700, spacing: -0.7, height: 1.2, color: spec.state(current) == 0 ? AppColors.ink : AppColors.red)),
                  ]),
                  _PeriodSwitch(selected: _period, onChanged: _setPeriod),
                ],
              ),
              Text(range, style: nunito(12, FontWeight.w400, color: AppColors.muted)),
              const SizedBox(height: 12),
              SizedBox(
                height: 170,
                child: values.length < 2
                    ? Center(child: Text('Not enough data yet', style: nunito(13, FontWeight.w500, color: AppColors.muted)))
                    : CustomPaint(size: Size.infinite, painter: _ChartPainter(values, from, now, spec, _period)),
              ),
              const SizedBox(height: 8),
              Text(spec.lo == null && spec.hi == null ? spec.normalText : 'Green band · ${spec.normalText}',
                  style: nunito(12, FontWeight.w400, color: AppColors.muted)),
            ]),
          ),
          const SizedBox(height: 12),
          _Observation(spec: spec, values: values),
        ]),
      ),
    ]);
  }
}

/// What one parameter means: how to read it, its normal range, colours, text.
class _ParamSpec {
  _ParamSpec({
    required this.title,
    required this.icon,
    required this.color,
    required this.read,
    required this.format,
    required this.min,
    required this.max,
    required this.lo,
    required this.hi,
    required this.lowText,
    required this.highText,
  });

  final String title;
  final IconData icon;
  final Color color;
  final double Function(HistoryPoint) read;
  final String Function(double) format;
  final double min, max; // chart axis
  final double? lo, hi; // normal range (null = no limit)
  final String lowText, highText;

  static _ParamSpec of(_Param p, GreenhouseSettings s) => switch (p) {
        _Param.temp => _ParamSpec(
            title: 'Temperature',
            icon: Icons.thermostat_rounded,
            color: AppColors.red,
            read: (h) => h.airTemp,
            format: (v) => formatTemp(v, s.units),
            min: math.min(s.tempMin - 10, 0.0),
            max: math.max(s.tempMax + 15, 40.0),
            lo: s.tempMin,
            hi: s.tempMax,
            lowText: 'too cold',
            highText: 'too hot',
          ),
        _Param.soil => _ParamSpec(
            title: 'Soil',
            icon: Icons.water_drop_outlined,
            color: AppColors.sky,
            read: (h) => h.soilMoisture,
            format: (v) => '${v.round()} %',
            min: 0,
            max: 100,
            lo: s.soilMin,
            hi: null,
            lowText: 'not enough water',
            highText: '',
          ),
        _Param.air => _ParamSpec(
            title: 'Humidity',
            icon: Icons.waves_rounded,
            color: AppColors.sky,
            read: (h) => h.airHumidity,
            format: (v) => '${v.round()} %',
            min: 0,
            max: 100,
            lo: s.humidityMin,
            hi: s.humidityMax,
            lowText: 'air too dry',
            highText: 'air too humid',
          ),
        _Param.light => _ParamSpec(
            title: 'Light',
            icon: Icons.wb_sunny_outlined,
            color: AppColors.yellow,
            read: (h) => h.light,
            format: formatLux,
            min: 0,
            max: math.max(s.lightMin * 4, 30000.0),
            lo: null, // darkness at night is normal, so no lower alarm on the chart
            hi: null,
            lowText: '',
            highText: '',
          ),
      };

  /// -1 below, 0 normal, 1 above.
  int state(double v) {
    if (lo != null && v < lo!) return -1;
    if (hi != null && v > hi!) return 1;
    return 0;
  }

  String get normalText {
    if (lo != null && hi != null) return 'Normal range: ${format(lo!)} – ${format(hi!)}';
    if (lo != null) return 'Normal: from ${format(lo!)}';
    return 'Day and night light';
  }
}

/// Day | Week | Month inside the chart card.
class _PeriodSwitch extends StatelessWidget {
  const _PeriodSwitch({required this.selected, required this.onChanged});
  final _Period selected;
  final ValueChanged<_Period> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final (p, label) in const [(_Period.day, 'Day'), (_Period.week, 'Week'), (_Period.month, 'Month')])
            Semantics(
              button: true,
              selected: p == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(p),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                  decoration: BoxDecoration(color: p == selected ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(18)),
                  child: Text(label, style: nunito(12, p == selected ? FontWeight.w700 : FontWeight.w400, color: p == selected ? AppColors.ink : AppColors.muted)),
                ),
              ),
            ),
        ]),
      );
}

/// "Observation" card: when the value left its range, and the worst value.
class _Observation extends StatelessWidget {
  const _Observation({required this.spec, required this.values});
  final _ParamSpec spec;
  final List<(DateTime, double)> values;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return const ToneCard(
          icon: Icons.info_outline_rounded, title: 'No readings yet', text: 'Try another period.', background: Colors.white, foreground: AppColors.ink);
    }
    final lowDays = <DateTime>{};
    final highDays = <DateTime>{};
    for (final (t, v) in values) {
      final day = DateTime(t.year, t.month, t.day);
      final st = spec.state(v);
      if (st < 0) lowDays.add(day);
      if (st > 0) highDays.add(day);
    }
    final minV = values.map((e) => e.$2).reduce(math.min);
    final maxV = values.map((e) => e.$2).reduce(math.max);
    String days(Set<DateTime> d) => (d.toList()..sort()).map((x) => DateFormat.MMMd().format(x)).join(', ');
    String cap(String t) => '${t[0].toUpperCase()}${t.substring(1)}';
    if (lowDays.isNotEmpty) {
      final (bg, fg, _) = AppColors.tone(spec.lowText == 'too cold' ? Mood.cold : Mood.thirsty);
      return ToneCard(
        icon: spec.icon,
        title: '${cap(spec.lowText)} on ${days(lowDays)}',
        text: 'Lowest ${spec.format(minV)} · normal starts at ${spec.format(spec.lo!)}',
        background: bg,
        foreground: fg,
      );
    }
    if (highDays.isNotEmpty) {
      final (bg, fg, _) = AppColors.tone(Mood.hot);
      return ToneCard(
        icon: spec.icon,
        title: '${cap(spec.highText)} on ${days(highDays)}',
        text: 'Highest ${spec.format(maxV)} · normal is up to ${spec.format(spec.hi!)}',
        background: bg,
        foreground: fg,
      );
    }
    final (bg, fg, _) = AppColors.tone(Mood.happy);
    return ToneCard(
      icon: Icons.eco_outlined,
      title: spec.lo == null && spec.hi == null ? 'Light for this period' : 'Everything was normal',
      text: 'Lowest ${spec.format(minV)} · highest ${spec.format(maxV)}',
      background: bg,
      foreground: fg,
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.points, this.from, this.to, this.spec, this.period);
  final List<(DateTime, double)> points;
  final DateTime from, to;
  final _ParamSpec spec;
  final _Period period;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, bottom = 20.0, top = 6.0;
    final w = size.width - left;
    final h = size.height - bottom - top;
    final span = to.difference(from).inMinutes.toDouble();
    double x(DateTime t) => left + w * (t.difference(from).inMinutes / span).clamp(0.0, 1.0);
    double y(double v) => top + h * (1 - ((v - spec.min) / (spec.max - spec.min)).clamp(0.0, 1.0));
    const label = TextStyle(fontFamily: 'Sora', color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w600);

    void text(String s, Offset at, {bool right = false}) {
      final tp = TextPainter(text: TextSpan(text: s, style: label), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, right ? at - Offset(tp.width, tp.height / 2) : at);
    }

    // Normal zone.
    final lo = spec.lo ?? spec.min, hi = spec.hi ?? spec.max;
    if (spec.lo != null || spec.hi != null) {
      canvas.drawRect(
        Rect.fromLTRB(left, y(hi), size.width, y(lo)),
        Paint()..color = AppColors.primary.withValues(alpha: 0.12),
      );
    }

    // Grid and Y labels (5 lines).
    final grid = Paint()
      ..color = const Color(0xFFE3EDE0)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final v = spec.min + (spec.max - spec.min) * i / 4;
      final yy = y(v);
      canvas.drawLine(Offset(left, yy), Offset(size.width, yy), grid);
      final s = v.abs() >= 1000 ? '${(v / 1000).round()}k' : v.round().toString();
      text(s, Offset(left - 6, yy), right: true);
    }

    // X labels.
    final ticks = period == _Period.day ? 4 : (period == _Period.week ? 7 : 5);
    for (var i = 0; i < ticks; i++) {
      final DateTime t;
      final String s;
      if (period == _Period.day) {
        t = from.add(Duration(hours: 6 * i + 3));
        s = DateFormat.Hm().format(DateTime(t.year, t.month, t.day, t.hour));
      } else if (period == _Period.week) {
        t = from.add(Duration(days: i, hours: 12));
        s = '${t.day}';
      } else {
        t = from.add(Duration(days: 7 * i + 3));
        s = DateFormat.MMMd().format(t);
      }
      final tp = TextPainter(text: TextSpan(text: s, style: label), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset((x(t) - tp.width / 2).clamp(left, size.width - tp.width), size.height - 14));
    }

    // Line (downsampled to ~80 points).
    final step = math.max(1, points.length ~/ 80);
    final sampled = [for (var i = 0; i < points.length; i += step) points[i], if ((points.length - 1) % step != 0) points.last];
    final path = Path()..moveTo(x(sampled.first.$1), y(sampled.first.$2));
    for (var i = 1; i < sampled.length; i++) {
      final x0 = x(sampled[i - 1].$1), y0 = y(sampled[i - 1].$2);
      final x1 = x(sampled[i].$1), y1 = y(sampled[i].$2);
      final mx = (x0 + x1) / 2;
      path.cubicTo(mx, y0, mx, y1, x1, y1);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Red dots where the value left the normal range.
    final red = Paint()..color = AppColors.red;
    for (final (t, v) in sampled) {
      if (spec.state(v) != 0) canvas.drawCircle(Offset(x(t), y(v)), 3.2, red);
    }

    final last = Offset(x(sampled.last.$1), y(sampled.last.$2));
    canvas.drawCircle(last, 6.5, Paint()..color = Colors.white);
    canvas.drawCircle(last, 4.5, Paint()..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => old.points != points || old.spec != spec || old.period != period;
}
