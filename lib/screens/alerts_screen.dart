import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
import '../logic/mood.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'bed_screen.dart';

/// Screen 7. Alerts (M5): the plants call for help in their own voice.
/// Tapping an alert opens the right bed.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, required this.uid});
  final String uid;

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  late final Stream<List<AlertItem>> _stream = greenhouseRepository.watchAlerts(widget.uid);

  /// Only the colour of the card: yellow for water, air and light, blue and red for temperature.
  Mood _moodFor(AlertItem a) => a.param != 'airTemp' ? Mood.thirsty : (a.value < 15 ? Mood.cold : Mood.hot);

  void _open(AlertItem a) {
    if (!a.read) greenhouseRepository.markAlertRead(a.id);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BedScreen(greenhouseId: a.greenhouseId)));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AlertItem>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) return ErrorMessage('Could not load alerts.\n${snap.error}');
        if (!snap.hasData) return const Loading();
        final all = snap.data!;
        final now = DateTime.now();
        final today = all.where((a) => a.ts != null && a.ts!.year == now.year && a.ts!.month == now.month && a.ts!.day == now.day).toList();
        final earlier = all.where((a) => !today.contains(a)).toList();
        final unread = all.where((a) => !a.read).length;
        final yesterday = now.subtract(const Duration(days: 1));
        bool isYesterday(AlertItem a) => a.ts != null && a.ts!.year == yesterday.year && a.ts!.month == yesterday.month && a.ts!.day == yesterday.day;
        final yest = earlier.where(isYesterday).toList();
        final older = earlier.where((a) => !isYesterday(a)).toList();
        return ListView(
          padding: EdgeInsets.only(bottom: navSpace(context)),
          children: [
            TamyrHeader(eyebrow: unread == 0 ? 'Nothing new' : '$unread new', title: 'Notifications'),
            const OfflineBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (all.isEmpty) const ErrorMessage('No alerts — everyone is fine.'),
                if (today.isNotEmpty) ...[_label('Today'), for (final a in today) _row(a)],
                if (yest.isNotEmpty) ...[_label('Yesterday'), for (final a in yest) _row(a)],
                if (older.isNotEmpty) ...[_label('Earlier'), for (final a in older) _row(a)],
                if (unread > 0)
                  Center(
                    child: TextButton(
                      onPressed: () => greenhouseRepository.markAllAlertsRead(widget.uid),
                      child: Text('Mark all as read', style: nunito(14, FontWeight.w700, color: AppColors.primary)),
                    ),
                  ),
              ]),
            ),
          ],
        );
      },
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 0, 10),
        child: Text(t, style: nunito(13, FontWeight.w700, color: AppColors.muted)),
      );

  /// New alerts are coloured by the problem, read ones are white.
  Widget _row(AlertItem a) {
    final mood = _moodFor(a);
    final (bg, fg, _) = AppColors.tone(mood);
    final title = switch (mood) {
      _ when a.param == 'airHumidity' => '${a.plantName}: air humidity',
      _ when a.param == 'light' => '${a.plantName} needs light',
      Mood.thirsty => '${a.plantName}: soil is dry',
      Mood.cold => '${a.plantName} is too cold',
      _ => '${a.plantName} is too hot',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ToneCard(
        icon: switch (mood) {
          _ when a.param == 'airHumidity' => Icons.waves_rounded,
          _ when a.param == 'light' => Icons.wb_sunny_outlined,
          Mood.thirsty => Icons.water_drop_outlined,
          Mood.cold => Icons.ac_unit_rounded,
          _ => Icons.thermostat_rounded,
        },
        title: title,
        text: '${a.message}\n${timeAgo(a.ts)}',
        background: a.read ? Colors.white : bg,
        foreground: a.read ? AppColors.ink : fg,
        onTap: () => _open(a),
      ),
    );
  }
}
