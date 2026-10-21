// Guards a reload against repeated taps or pulls, used by Home and Profile.
// Runs a load one at a time and skips repeats within a short cooldown.
// In plain words: stops the app from reloading again and again when the user
// keeps pulling down.
class ThrottledLoader {
  ThrottledLoader(this._load, {this.cooldown = const Duration(seconds: 5)});

  final Future<void> Function() _load;
  final Duration cooldown;

  // The load that is currently running, or null when idle.
  Future<void>? _inFlight;

  // When the last load started, used for the cooldown check below.
  DateTime? _lastRun;

  // `force` ignores the cooldown, e.g. right after a new scan is saved.
  Future<void> call({bool force = false}) {
    // Already loading: join that run instead of starting a second one.
    final running = _inFlight;
    if (running != null) {
      return force ? running.whenComplete(() => call(force: true)) : running;
    }
    // Too soon after the last load, so do nothing and report success.
    final last = _lastRun;
    if (!force && last != null && DateTime.now().difference(last) < cooldown) {
      return Future.value();
    }
    // Cleared on both success and failure, so a failed load can be retried.
    _lastRun = DateTime.now();
    return _inFlight = _load().whenComplete(() => _inFlight = null);
  }
}
