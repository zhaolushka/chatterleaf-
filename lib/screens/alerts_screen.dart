import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/format.dart';
import '../logic/mood.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/plant_avatar.dart';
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

  Mood _moodFor(AlertItem a) => a.param == 'soilMoisture' ? Mood.thirsty : (a.value < 15 ? Mood.cold : Mood.hot);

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
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            Text('Notifications', style: nunito(28, FontWeight.w800, spacing: -0.5)),
            const SizedBox(height: 4),
            Row(children: [
              Expanded(
                child: Text(unread == 0 ? 'No new notifications' : (unread == 1 ? '1 new notification' : '$unread new notifications'),
                    style: nunito(14, FontWeight.w600, color: AppColors.muted)),
              ),
              if (unread > 0)
                TextButton(
                  onPressed: () => greenhouseRepository.markAllAlertsRead(widget.uid),
                  child: Text('Mark all as read', style: nunito(13, FontWeight.w700, color: AppColors.primary)),
                ),
            ]),
            const SizedBox(height: 12),
            if (all.isEmpty) const ErrorMessage('No alerts — everyone is fine.'),
            if (today.isNotEmpty) ...[_label('Today'), for (final a in today) _row(a)],
            if (earlier.isNotEmpty) ...[_label('Earlier'), for (final a in earlier) _row(a)],
          ],
        );
      },
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 0, 8),
        child: Text(t, style: nunito(16, FontWeight.w800)),
      );

  Widget _row(AlertItem a) {
    final fresh = !a.read;
    final mood = _moodFor(a);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        elevation: fresh ? 2 : 0,
        shadowColor: const Color(0x331E2A1E),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _open(a),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: fresh ? AppColors.border : const Color(0xFFE8EDE6)),
            ),
            child: Row(children: [
              Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: AppColors.field, shape: BoxShape.circle),
                child: PlantAvatar(cropKey: a.cropKey, mood: mood, size: 48, shadow: false),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(a.plantName, style: nunito(15, FontWeight.w800), overflow: TextOverflow.ellipsis)),
                    Text(timeAgo(a.ts), style: nunito(12, FontWeight.w600, color: AppColors.muted)),
                    if (fresh) ...[
                      const SizedBox(width: 6),
                      Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Row(children: [
                    Icon(_iconFor(a), size: 16, color: AppColors.forMood(mood)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(a.message,
                          style: nunito(13, fresh ? FontWeight.w700 : FontWeight.w500, color: fresh ? AppColors.ink : AppColors.muted, height: 1.3)),
                    ),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  IconData _iconFor(AlertItem a) => switch (a.param) {
        'soilMoisture' => Icons.water_drop_outlined,
        'airHumidity' => Icons.waves_rounded,
        'light' => Icons.wb_sunny_outlined,
        _ => Icons.thermostat_rounded,
      };
}
