// Settings: notification and scanning switches, not yet persisted.
// In plain words: the page with the notification and scanning switches.
import 'package:flutter/material.dart';

import '../core/colors.dart';
import '../services/sync_service.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/list_group.dart';
import '../widgets/page_heading.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Switch states live only in memory for now, so they reset on restart.
  bool _scanReminders = true;
  bool _deficiencyAlerts = true;
  bool _saveScanPhotos = false;

  // Backup state, refreshed whenever a sync finishes.
  int _pending = 0;
  DateTime? _lastSynced;
  bool _syncing = false;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    SyncService.changes.addListener(_loadBackupState);
    _loadBackupState();
  }

  @override
  void dispose() {
    SyncService.changes.removeListener(_loadBackupState);
    super.dispose();
  }

  Future<void> _loadBackupState() async {
    const service = SyncService();
    final pending = await service.pendingCount();
    final last = await service.lastSyncedAt();
    if (!mounted) return;
    setState(() {
      _pending = pending;
      _lastSynced = last;
    });
  }

  // Manual run, so a backup can be tested without waiting for a trigger.
  Future<void> _backUpNow() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final result = await const SyncService().syncNow();
    if (!mounted) return;
    setState(() => _syncing = false);
    final message = switch (result.status) {
      SyncStatus.done => 'Backed up ${result.uploaded} scan'
          '${result.uploaded == 1 ? '' : 's'}.',
      SyncStatus.nothingToDo => 'Everything is already backed up.',
      SyncStatus.notSignedIn => 'Sign in once to turn on backup.',
      SyncStatus.failed =>
        'Could not back up. Check your connection and try again.',
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    _loadBackupState();
  }

  // Pulls scans down from the backup; already-held scans are skipped.
  Future<void> _restore() async {
    if (_restoring) return;
    setState(() => _restoring = true);
    final result = await const SyncService().restore();
    if (!mounted) return;
    setState(() => _restoring = false);
    final message = switch (result.status) {
      SyncStatus.done when result.uploaded == 0 =>
        'Nothing new to restore.',
      SyncStatus.done => 'Restored ${result.uploaded} scan'
          '${result.uploaded == 1 ? '' : 's'}.',
      SyncStatus.nothingToDo => 'A backup is already running.',
      SyncStatus.notSignedIn => 'Sign in to restore your scans.',
      SyncStatus.failed =>
        'Could not restore. Check your connection and try again.',
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    _loadBackupState();
  }

  // "Waiting" matters more than the timestamp, so it is said first.
  String get _backupSubtitle {
    if (_pending > 0) {
      return '$_pending scan${_pending == 1 ? '' : 's'} waiting to back up';
    }
    final last = _lastSynced;
    if (last == null) return 'No scans backed up yet';
    return 'Everything backed up, last on ${_formatDate(last)}';
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return '${local.month}/${local.day}/${local.year}, $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const AppTopBar(showProfile: false, showBack: true),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.of(context).padding.top + AppTopBar.height + 8,
          20,
          32,
        ),
        children: [
          const PageHeading(kicker: 'Preferences', title: 'Settings'),
          const SectionTitle('Notifications'),
          ListGroup(
            children: [
              ListRow(
                icon: Icons.notifications_none_rounded,
                title: 'Scan reminders',
                subtitle: 'Remind me to scan my crop regularly',
                trailing: _buildSwitch(
                  _scanReminders,
                  (v) => setState(() => _scanReminders = v),
                ),
              ),
              ListRow(
                icon: Icons.warning_amber_rounded,
                title: 'Deficiency alerts',
                subtitle: 'Notify me when a deficiency is detected',
                trailing: _buildSwitch(
                  _deficiencyAlerts,
                  (v) => setState(() => _deficiencyAlerts = v),
                ),
              ),
            ],
          ),
          const SectionTitle('Scanning'),
          ListGroup(
            children: [
              ListRow(
                icon: Icons.photo_library_outlined,
                title: 'Save scan photos',
                subtitle: 'Keep a copy of every leaf photo on this device',
                trailing: _buildSwitch(
                  _saveScanPhotos,
                  (v) => setState(() => _saveScanPhotos = v),
                ),
              ),
            ],
          ),
          const SectionTitle('Backup'),
          ListGroup(
            children: [
              ListRow(
                icon: _pending > 0
                    ? Icons.cloud_queue_rounded
                    : Icons.cloud_done_outlined,
                title: 'Online backup',
                subtitle: _backupSubtitle,
                trailing: const SizedBox.shrink(),
              ),
              ListRow(
                icon: Icons.cloud_download_outlined,
                title: 'Restore from backup',
                subtitle: 'Bring back scans saved on another phone',
                onTap: _restore,
                trailing: _restoring
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textMuted,
                        ),
                      )
                    : null,
              ),
              ListRow(
                icon: Icons.sync_rounded,
                title: 'Back up now',
                subtitle: 'Scans are kept on this phone until they upload',
                onTap: _backUpNow,
                trailing: _syncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textMuted,
                        ),
                      )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'These preferences are not saved yet.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Styled to match the palette, since the default green is not ours.
  Widget _buildSwitch(bool value, ValueChanged<bool> onChanged) {
    return Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: Colors.white,
      activeTrackColor: AppColors.primary,
      inactiveThumbColor: AppColors.textMuted,
      inactiveTrackColor: AppColors.background,
      trackOutlineColor: const WidgetStatePropertyAll(AppColors.border),
    );
  }
}
