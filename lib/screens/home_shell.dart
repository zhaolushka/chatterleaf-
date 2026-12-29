import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/alert_service.dart';
import '../data/automation_service.dart';
import '../data/data.dart';
import '../theme/app_theme.dart';
import 'alerts_screen.dart';
import 'bed_screen.dart';
import 'chat_list_screen.dart';
import 'devices_screen.dart';
import 'gardens_screen.dart';
import 'settings_screen.dart';

/// App frame after sign-in: 5 tabs, floating pill navigation, "No connection" bar.
/// Starts automation (M4) and alerts (M5) for this user.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user});
  final AppUser user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  late final AutomationService _automation = AutomationService(widget.user.uid);
  late final AlertService _alerts = AlertService(widget.user.uid);
  StreamSubscription<List<AlertItem>>? _alertSub;
  final Set<String> _seenAlerts = {};
  bool _firstAlertBatch = true;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _automation.start();
    _alerts.start();
    _alertSub = greenhouseRepository.watchAlerts(widget.user.uid).listen(_onAlerts);
  }

  @override
  void dispose() {
    _automation.dispose();
    _alerts.dispose();
    _alertSub?.cancel();
    super.dispose();
  }

  /// In-app banner for every NEW alert (M5). Old alerts are not shown again.
  void _onAlerts(List<AlertItem> list) {
    final fresh = list.where((a) => !a.read && !_seenAlerts.contains(a.id)).toList();
    _seenAlerts.addAll(list.map((a) => a.id));
    setState(() => _unread = list.where((a) => !a.read).length);
    if (_firstAlertBatch) {
      _firstAlertBatch = false;
      return;
    }
    if (fresh.isEmpty || !mounted) return;
    final a = fresh.first;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        duration: const Duration(seconds: 6),
        persist: false, // a snack bar with a button would stay forever otherwise
        content: Text('${a.plantName}: ${a.message}'),
        action: SnackBarAction(
          label: 'Help',
          textColor: AppColors.lime,
          onPressed: () {
            greenhouseRepository.markAlertRead(a.id);
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => BedScreen(greenhouseId: a.greenhouseId)));
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      GardensScreen(user: widget.user, unread: _unread, onOpenAlerts: () => setState(() => _tab = 3)),
      ChatListScreen(uid: widget.user.uid),
      DevicesTab(uid: widget.user.uid),
      AlertsScreen(uid: widget.user.uid),
      SettingsScreen(user: widget.user),
    ];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: _BottomNav(index: _tab, unread: _unread, onTap: (i) => setState(() => _tab = i)),
    );
  }
}

/// Dark floating menu; the active icon sits in a light green circle.
class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.unread, required this.onTap});
  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.chat_bubble_outline_rounded, 'Chats'),
    (Icons.grid_view_rounded, 'Devices'),
    (Icons.notifications_none_rounded, 'Notifications'),
    (Icons.settings_outlined, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 14),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFF16200F),
          borderRadius: BorderRadius.circular(34),
          boxShadow: const [BoxShadow(color: Color(0x5916200F), blurRadius: 26, offset: Offset(0, 10))],
        ),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  label: _items[i].$2,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () => onTap(i),
                    child: SizedBox(
                      height: 56,
                      child: Center(
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: i == index ? const Color(0xFF9BD15A) : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Badge(
                            isLabelVisible: i == 3 && unread > 0 && i != index,
                            backgroundColor: const Color(0xFFFF8A7A),
                            smallSize: 9,
                            child: Icon(_items[i].$1,
                                color: i == index ? const Color(0xFF16200F) : const Color(0xFFD9E2CF), size: 26),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
