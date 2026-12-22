import 'package:material_ui/material_ui.dart';

import '../data/data.dart';
import '../logic/crop_profiles.dart';
import '../logic/format.dart';
import '../logic/mood.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/plant_avatar.dart';
import 'bed_screen.dart';

/// Screen 2. Our beds (M2). Scenario 1: understand in 5 seconds whether all is
/// fine — by the plants' faces and the black "need help" card.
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

  void _open(Greenhouse g) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => BedScreen(greenhouseId: g.id)));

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
          final online = connectivity.online;
          final needHelp = beds.where((g) => needsHelp(moodOf(g, online: online))).toList();
          final columns = MediaQuery.sizeOf(context).width > 700 ? 4 : 2;

          final firstName = widget.user.displayName.trim().split(' ').first;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                // Light green header block with rounded bottom, as in Figma.
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFDDEDD8), Color(0xFFEAF4E6)],
                    ),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: _Bell(dot: widget.unread > 0, onTap: widget.onOpenAlerts),
                    ),
                    const SizedBox(height: 6),
                    Text('Hello, ${firstName.isEmpty ? 'friend' : firstName}!',
                        style: nunito(30, FontWeight.w800, spacing: -0.5, height: 1.1), overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(beds.isEmpty ? 'Our greenhouse' : beds.first.place,
                        style: nunito(17, FontWeight.w600, color: AppColors.muted), overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 16),
                    if (beds.isEmpty)
                      const ErrorMessage('No beds yet. In Firebase mode run the simulator: npm run seed')
                    else if (needHelp.isNotEmpty)
                      _HelpCard(beds: needHelp, online: online, onTap: () => _open(needHelp.first))
                    else
                      _AllGoodCard(count: beds.length, online: online),
                  ]),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Row(children: [
                    Expanded(child: Text('Your Plants', style: nunito(20, FontWeight.w800))),
                    if (beds.isNotEmpty)
                      Text('updated ${timeAgo(beds.first.current.updatedAt)}', style: nunito(13, FontWeight.w600, color: AppColors.muted)),
                  ]),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverGrid.count(
                  crossAxisCount: columns,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.8,
                  children: [for (final g in beds) _BedTile(greenhouse: g, online: online, onTap: () => _open(g))],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Bell with a green dot for unread alerts (top right in Figma).
class _Bell extends StatelessWidget {
  const _Bell({required this.dot, required this.onTap});
  final bool dot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Notifications',
        onPressed: onTap,
        icon: Badge(
          isLabelVisible: dot,
          backgroundColor: AppColors.primary,
          smallSize: 9,
          child: const Icon(Icons.notifications_none_rounded, size: 30, color: AppColors.ink),
        ),
      );
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.beds, required this.online, required this.onTap});
  final List<Greenhouse> beds;
  final bool online;
  final VoidCallback onTap;

  String _why(Greenhouse g) => switch (moodOf(g, online: online)) {
        Mood.hot => '${g.plantName} is hot',
        Mood.cold => '${g.plantName} is cold',
        Mood.thirsty => '${g.plantName} is thirsty',
        _ => g.plantName,
      };

  @override
  Widget build(BuildContext context) {
    final n = beds.length;
    return Material(
      color: AppColors.field,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.softShadow,
          ),
          child: Row(children: [
            const Icon(Icons.groups_rounded, size: 28, color: AppColors.ink),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n == 1 ? '1 friend needs help' : '$n friends need help', style: nunito(16, FontWeight.w700)),
                Text(beds.map(_why).join(' · '),
                    style: nunito(12, FontWeight.w600, color: AppColors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, size: 30, color: AppColors.ink),
          ]),
        ),
      ),
    );
  }
}

class _AllGoodCard extends StatelessWidget {
  const _AllGoodCard({required this.count, required this.online});
  final int count;
  final bool online;

  @override
  Widget build(BuildContext context) => SoftCard(
        radius: 16,
        color: online ? AppColors.lime : const Color(0xFFE3E6E1),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(online ? Icons.sentiment_very_satisfied_rounded : Icons.bedtime_outlined, size: 28, color: AppColors.black),
          const SizedBox(width: 12),
          Expanded(
            child: Text(online ? 'All $count friends are happy!' : 'No connection — the plants are asleep',
                style: nunito(16, FontWeight.w900)),
          ),
        ]),
      );
}

class _BedTile extends StatelessWidget {
  const _BedTile({required this.greenhouse, required this.online, required this.onTap});
  final Greenhouse greenhouse;
  final bool online;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final g = greenhouse;
    final mood = moodOf(g, online: online);
    final (t, u) = tempParts(g.current.airTemp, g.settings.units);
    final soil = g.current.soilMoisture.clamp(0, 100).toDouble();
    // White card: name with a mood dot, the character, a chip with temperature and soil water (Figma).
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      elevation: 3,
      shadowColor: const Color(0x331E2A1E),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: AppColors.forMood(mood), shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Expanded(child: Text(g.plantName, style: nunito(16, FontWeight.w800), overflow: TextOverflow.ellipsis)),
              ]),
              Text('${profileFor(g.cropKey).title} · ${moodLabel(mood)}',
                  style: nunito(11, FontWeight.w600, color: AppColors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
              Expanded(child: Center(child: FittedBox(child: GlowAvatar(cropKey: g.cropKey, mood: mood, size: 88)))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(color: AppColors.field, borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.thermostat_rounded, size: 16, color: AppColors.red),
                  Flexible(child: Text('$t$u', style: nunito(13, FontWeight.w700), maxLines: 1)),
                  const SizedBox(width: 8),
                  const Icon(Icons.water_drop_outlined, size: 15, color: AppColors.sky),
                  Text('${soil.round()}%', style: nunito(13, FontWeight.w700)),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
