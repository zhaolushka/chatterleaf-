import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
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
      body: SafeArea(
        child: StreamBuilder<Greenhouse?>(
          stream: _bed,
          builder: (context, bedSnap) {
            final g = bedSnap.data;
            return Column(children: [
              ScreenHeader(title: 'History', subtitle: g == null ? null : '${g.plantName} · ${g.name}'),
              Expanded(
                child: g == null
                    ? const Loading()
                    : StreamBuilder<List<HistoryPoint>>(
                        stream: _points,
                        builder: (context, snap) {
                          if (snap.hasError) return ErrorMessage('Could not load history.\n${snap.error}');
                          if (!snap.hasData) return const Loading();
                          return _content(g, snap.data!);
                        },
                      ),
              ),
            ]);
          },
        ),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        // Parameter tabs.
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final p in _Param.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _Tab(
                    label: _ParamSpec.of(p, g.settings).title,
                    selected: p == _param,
                    onTap: () => setState(() => _param = p),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PillSegment<_Period>(
          options: const [(_Period.day, 'Day'), (_Period.week, 'Week'), (_Period.month, 'Month')],
          selected: _period,
          onChanged: _setPeriod,
        ),
        const SizedBox(height: 14),
        SoftCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(spec.icon, color: spec.color, size: 26),
              const SizedBox(width: 8),
              Expanded(child: Text(spec.title, style: nunito(16, FontWeight.w700))),
              _StateChip(state: spec.state(current)),
            ]),
            const SizedBox(height: 6),
            Text(spec.format(current), style: nunito(32, FontWeight.w800, spacing: -0.5)),
            Text(range, style: nunito(12, FontWeight.w600, color: AppColors.muted)),
            const SizedBox(height: 10),
            SizedBox(
              height: 170,
              child: values.length < 2
                  ? Center(child: Text('Not enough data yet', style: nunito(13, FontWeight.w600, color: AppColors.muted)))
                  : CustomPaint(
                      size: Size.infinite,
                      painter: _ChartPainter(values, from, now, spec, _period),
                    ),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 14, runSpacing: 4, children: [
              _Legend(color: AppColors.primary.withValues(alpha: 0.25), label: spec.normalText),
              _Legend(color: AppColors.red, label: 'Out of range', dot: true),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        _Observation(spec: spec, values: values),
      ],
    );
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
            title: 'Soil Moisture',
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
            title: 'Air Humidity',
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
            title: 'Light Intensity',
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

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.black : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: selected ? AppColors.black : AppColors.border),
            ),
            child: Text(label, style: nunito(14, FontWeight.w600, color: selected ? Colors.white : AppColors.ink)),
          ),
        ),
      );
}

class _StateChip extends StatelessWidget {
  const _StateChip({required this.state});
  final int state;

  @override
  Widget build(BuildContext context) {
    final (text, bg, fg) = switch (state) {
      -1 => ('Below normal', const Color(0xFFFDECEA), AppColors.red),
      1 => ('Above normal', const Color(0xFFFDECEA), AppColors.red),
      _ => ('Normal', AppColors.lime, AppColors.black),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: nunito(12, FontWeight.w700, color: fg)),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.dot = false});
  final Color color;
  final String label;
  final bool dot;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: dot ? 9 : 16,
          height: 9,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(dot ? 5 : 2)),
        ),
        const SizedBox(width: 6),
        Text(label, style: nunito(12, FontWeight.w600, color: AppColors.muted)),
      ]);
}

/// "Observation" card: when the value left its range, and the worst value.
class _Observation extends StatelessWidget {
  const _Observation({required this.spec, required this.values});
  final _ParamSpec spec;
  final List<(DateTime, double)> values;

  @override
  Widget build(BuildContext context) {
    String text;
    var bad = false;
    if (values.isEmpty) {
      text = 'No readings for this period yet.';
    } else {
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
      if (lowDays.isNotEmpty) {
        bad = true;
        text = '${spec.lowText[0].toUpperCase()}${spec.lowText.substring(1)} on ${days(lowDays)}. '
            'Minimum: ${spec.format(minV)} (lower threshold: ${spec.format(spec.lo!)}).';
      } else if (highDays.isNotEmpty) {
        bad = true;
        text = '${spec.highText[0].toUpperCase()}${spec.highText.substring(1)} on ${days(highDays)}. '
            'Maximum: ${spec.format(maxV)} (upper threshold: ${spec.format(spec.hi!)}).';
      } else {
        text = 'Everything stayed in the normal range. Lowest ${spec.format(minV)}, highest ${spec.format(maxV)}.';
      }
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bad ? const Color(0xFFFDECEA) : AppColors.field,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bad ? AppColors.red.withValues(alpha: 0.35) : AppColors.border),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(bad ? Icons.warning_amber_rounded : Icons.eco_rounded, color: bad ? AppColors.red : AppColors.black),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Observation', style: nunito(15, FontWeight.w800)),
            const SizedBox(height: 2),
            Text(text, style: nunito(13, FontWeight.w500, height: 1.35)),
          ]),
        ),
      ]),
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
    const label = TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w600);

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
        ..color = AppColors.black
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
