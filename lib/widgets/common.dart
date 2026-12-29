import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../theme/app_theme.dart';

/// Red "No connection" bar above any screen (M8).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: connectivity,
      builder: (context, _) => AnimatedSize(
        duration: const Duration(milliseconds: 250),
        child: connectivity.online
            ? const SizedBox(width: double.infinity)
            : Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(22)),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off_rounded, color: Colors.white),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('No connection to the greenhouse. Showing the last saved data.',
                          style: nunito(14, FontWeight.w800, color: Colors.white)),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator(color: AppColors.primary));
}

/// A friendly message instead of a crash.
class ErrorMessage extends StatelessWidget {
  const ErrorMessage(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center, style: nunito(15, FontWeight.w700, color: AppColors.muted)),
        ),
      );
}

/// White card with the soft shadow used everywhere.
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22, this.color = Colors.white});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: color == Colors.white ? AppColors.softShadow : null,
        ),
        child: child,
      );
}

/// Round white icon button (back, settings, bell).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.tooltip, required this.onTap, this.dot = false, this.size = 46});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool dot;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 0,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Container(
              width: size,
              height: size,
              decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: AppColors.softShadow),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, color: AppColors.ink, size: 22),
                  if (dot)
                    Positioned(
                      top: 10,
                      right: 11,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Lime circle with an arrow — the brand detail of primary buttons.
class ArrowCircle extends StatelessWidget {
  const ArrowCircle({super.key, this.color = AppColors.lime, this.size = 38});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: const Icon(Icons.arrow_forward_rounded, size: 20, color: AppColors.ink),
      );
}

/// Primary green pill button, as "Log In" / "Open Window" in Figma.
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, required this.onTap, this.loading = false, this.height = 54, this.icon});
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final double height;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(height / 2),
        elevation: 4,
        shadowColor: const Color(0x403F6B1F),
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2),
          onTap: loading ? null : onTap,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  else ...[
                    if (icon != null) ...[Icon(icon, color: Colors.white, size: 22), const SizedBox(width: 10)],
                    Flexible(
                      child: Text(label, style: nunito(17, FontWeight.w700, color: Colors.white), overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
}

/// Secondary light pill button ("Chat", "History" under the plant in Figma).
class SoftPillButton extends StatelessWidget {
  const SoftPillButton({super.key, required this.label, required this.icon, required this.onTap, this.height = 46});
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(height / 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2),
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 20, color: AppColors.muted),
              const SizedBox(width: 8),
              Flexible(child: Text(label, style: nunito(15, FontWeight.w600, color: AppColors.muted), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ),
      );
}

/// Sensor tile: coloured icon left, small label and value right (Figma plant screen).
class MetricTile extends StatelessWidget {
  const MetricTile({super.key, required this.icon, required this.iconColor, required this.label, required this.value, this.alert = false});
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final bool alert;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(22),
          border: alert ? Border.all(color: AppColors.red, width: 1.5) : null,
          boxShadow: AppColors.softShadow,
        ),
        child: Row(children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(label, style: nunito(11, FontWeight.w600, color: AppColors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(value, style: nunito(15, FontWeight.w800, color: alert ? AppColors.red : AppColors.ink), maxLines: 1),
            ]),
          ),
        ]),
      );
}

/// Small status chip: "● Hot".
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, this.dot, this.background = Colors.white, this.foreground = AppColors.ink, this.icon});
  final String label;
  final Color? dot;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(15)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot != null) ...[
              Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
              const SizedBox(width: 6),
            ],
            if (icon != null) ...[Icon(icon, size: 14, color: foreground), const SizedBox(width: 5)],
            Text(label, style: nunito(13, FontWeight.w900, color: foreground)),
          ],
        ),
      );
}

/// Big number with a small muted unit: 34.6 °C.
class BigNumber extends StatelessWidget {
  const BigNumber(this.value, this.unit, {super.key, this.size = 26, this.color = AppColors.ink});
  final String value;
  final String unit;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [
        TextSpan(text: value, style: nunito(size, FontWeight.w900, color: color, spacing: -0.6)),
        TextSpan(text: ' $unit', style: nunito(size * 0.5, FontWeight.w800, color: AppColors.muted)),
      ]));
}

/// Circular gauge used on the bed screen.
class RingGauge extends StatelessWidget {
  const RingGauge({super.key, required this.percent, required this.color, required this.value, required this.unit, required this.label, this.size = 74});
  final double percent; // 0..100
  final Color color;
  final String value;
  final String unit;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: _RingPainter(percent.clamp(0, 100) / 100, color),
              child: Center(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: value, style: nunito(18, FontWeight.w900, spacing: -0.5)),
                    TextSpan(text: unit, style: nunito(10, FontWeight.w800, color: AppColors.muted)),
                  ]),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: nunito(12, FontWeight.w800, color: AppColors.muted)),
        ],
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.1;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final base = Paint()
      ..color = AppColors.track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * t, false, base..color = color..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.t != t || old.color != color;
}

/// Speech bubble with a small tail on top.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({super.key, required this.text, this.center = true});
  final String text;
  final bool center;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          SoftCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(text, textAlign: center ? TextAlign.center : TextAlign.start, style: nunito(16, FontWeight.w800, height: 1.35)),
          ),
          Positioned(
            top: -7,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3)),
              ),
            ),
          ),
        ],
      );
}

/// Pill-shaped switch in brand colours.
class PillSwitch extends StatelessWidget {
  const PillSwitch({super.key, required this.value, required this.onChanged, required this.label});
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        label: label,
        button: true,
        child: GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 58,
            height: 34,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: value ? (onChanged == null ? const Color(0xFF9DB48A) : AppColors.primary) : const Color(0xFFC9CFC2),
              borderRadius: BorderRadius.circular(17),
            ),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(width: 26, height: 26, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
          ),
        ),
      );
}

/// Segmented control as "Manual / Auto" in Figma: two separate pills,
/// the selected one is green with white text.
class PillSegment<T> extends StatelessWidget {
  const PillSegment({super.key, required this.options, required this.selected, required this.onChanged});
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                button: true,
                selected: options[i].$1 == selected,
                child: GestureDetector(
                  onTap: () => onChanged(options[i].$1),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: options[i].$1 == selected ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(21),
                      boxShadow: options[i].$1 == selected ? null : AppColors.softShadow,
                    ),
                    child: Text(options[i].$2,
                        style: nunito(15, FontWeight.w600, color: options[i].$1 == selected ? Colors.white : AppColors.ink)),
                  ),
                ),
              ),
            ),
          ],
        ],
      );
}

/// Screen header: round back button, centred title + subtitle, optional right button.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle, this.right});
  final String title;
  final String? subtitle;
  final Widget? right;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Row(
          children: [
            RoundIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).maybePop()),
            Expanded(
              child: Column(
                children: [
                  Text(title, style: nunito(20, FontWeight.w900, spacing: -0.3), overflow: TextOverflow.ellipsis),
                  if (subtitle != null) Text(subtitle!, style: nunito(12, FontWeight.w700, color: AppColors.muted)),
                ],
              ),
            ),
            right ?? const SizedBox(width: 46),
          ],
        ),
      );
}

/// Bottom space so the floating menu never covers the last item of a tab.
double navSpace(BuildContext context) => 104 + MediaQuery.paddingOf(context).bottom;

/// Light block with rounded bottom corners at the top of every screen:
/// logo (tabs) or a back button (inner screens), a small line, a big title.
class TamyrHeader extends StatelessWidget {
  const TamyrHeader({super.key, required this.title, this.eyebrow, this.subtitle, this.back = false, this.image, this.child, this.bottom = 24});
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final bool back;

  /// Asset of a plant shown on the right.
  final String? image;
  final Widget? child;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final text = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (back)
        RoundIconButton(icon: Icons.chevron_left_rounded, tooltip: 'Back', size: 44, onTap: () => Navigator.of(context).maybePop())
      else
        Row(mainAxisSize: MainAxisSize.min, children: [
          Image.asset('assets/images/logo.png', height: 22),
          const SizedBox(width: 6),
          Text('tamyr', style: nunito(15, FontWeight.w800)),
        ]),
      const SizedBox(height: 14),
      if (eyebrow != null) Text(eyebrow!, style: nunito(15, FontWeight.w400, color: const Color(0xFF3E4936))),
      const SizedBox(height: 6),
      Text(title, style: nunito(34, FontWeight.w700, height: 1.1, spacing: -0.7)),
      if (subtitle != null) ...[
        const SizedBox(height: 8),
        Text(subtitle!, style: nunito(14, FontWeight.w400, color: const Color(0xFF3E4936), height: 1.4)),
      ],
    ]);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Container(
        width: double.infinity,
        color: AppColors.header,
        child: Stack(children: [
          if (image != null) Positioned(right: -20, bottom: 8, top: MediaQuery.paddingOf(context).top + 8, width: 165, child: Image.asset(image!, fit: BoxFit.contain, alignment: Alignment.bottomCenter)),
          Padding(
            padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 16, 24, bottom),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: EdgeInsets.only(right: image == null ? 0 : 125), child: text),
              if (child != null) child!,
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Rounded chip: plant picker, history parameter, quick question.
class ChoicePill extends StatelessWidget {
  const ChoicePill({super.key, required this.label, required this.onTap, this.selected = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppColors.lime : Colors.white,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Text(label, style: nunito(14, selected ? FontWeight.w700 : FontWeight.w500)),
            ),
          ),
        ),
      );
}

/// Horizontal row of [ChoicePill]s that scrolls on narrow phones.
class PillRow extends StatelessWidget {
  const PillRow({super.key, required this.children, this.padding = const EdgeInsets.symmetric(horizontal: 16)});
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 8), children[i]],
        ]),
      );
}

/// Coloured message row: icon, title, small line, arrow (alerts, history).
class ToneCard extends StatelessWidget {
  const ToneCard({super.key, required this.icon, required this.title, required this.text, required this.background, required this.foreground, this.onTap});
  final IconData icon;
  final String title;
  final String text;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: background,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
            child: Row(children: [
              Icon(icon, color: foreground, size: 23),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: nunito(15, FontWeight.w700, color: foreground)),
                  const SizedBox(height: 2),
                  Text(text, style: nunito(13, FontWeight.w400, color: foreground, height: 1.35)),
                ]),
              ),
              if (onTap != null) Icon(Icons.chevron_right_rounded, color: foreground, size: 22),
            ]),
          ),
        ),
      );
}

/// White two-part switch "Manual | Auto".
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key, required this.auto, required this.onChanged});
  final bool auto;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
        child: Row(children: [
          for (final (value, label) in const [(false, 'Manual'), (true, 'Auto')])
            Expanded(
              child: Semantics(
                button: true,
                selected: auto == value,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(value),
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: auto == value ? AppColors.lime : Colors.transparent, borderRadius: BorderRadius.circular(24)),
                    child: Text(label, style: nunito(15, auto == value ? FontWeight.w700 : FontWeight.w500, color: auto == value ? AppColors.ink : AppColors.muted)),
                  ),
                ),
              ),
            ),
        ]),
      );
}
