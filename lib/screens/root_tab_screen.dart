// Tab shell: keeps Home, Scan and Profile alive in one IndexedStack.
// In plain words: holds the three main tabs so switching between them is
// instant.
import 'dart:async';

import 'package:flutter/material.dart';

import '../services/sync_service.dart';
import '../widgets/app_bottom_nav.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';

// Hosts Home, Scan, and Profile as peer tabs in one IndexedStack instead of
// pushing/replacing routes between them. All three stay mounted, so
// switching tabs only changes which one is visible - it doesn't rebuild the
// others or re-run their initState data fetches every time.
class RootTabScreen extends StatefulWidget {
  const RootTabScreen({super.key});

  @override
  State<RootTabScreen> createState() => _RootTabScreenState();
}

class _RootTabScreenState extends State<RootTabScreen>
    with WidgetsBindingObserver {
  // Order must match the IndexedStack children below.
  static const _tabs = [AppTab.home, AppTab.scan, AppTab.profile];

  // Which tab is visible.
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Catches anything saved while the phone had no connection, and pulls
    // the backup down if this phone has no scans yet.
    const SyncService().syncInBackground();
    unawaited(const SyncService().restoreIfEmpty());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back to the app is the usual moment the connection has returned.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      const SyncService().syncInBackground();
    }
  }

  // Registered by ScanScreen while it's mounted (see ScanScreen's
  // onRegisterLeaveGuard), so switching away from Scan can still warn about
  // an unsaved result the same way it did when Scan owned its own bottom nav.
  Future<bool> Function()? _scanLeaveGuard;

  Future<void> _onTabSelected(AppTab tab) async {
    final targetIndex = _tabs.indexOf(tab);
    if (targetIndex == _index) return;
    if (_tabs[_index] == AppTab.scan && _scanLeaveGuard != null) {
      final canLeave = await _scanLeaveGuard!();
      if (!canLeave || !mounted) return;
    }
    setState(() => _index = targetIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onScan: () => _onTabSelected(AppTab.scan)),
          ScanScreen(onRegisterLeaveGuard: (guard) => _scanLeaveGuard = guard),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        current: _tabs[_index],
        onTabSelected: _onTabSelected,
      ),
    );
  }
}
