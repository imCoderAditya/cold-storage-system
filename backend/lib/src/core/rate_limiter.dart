/// Fixed window limiter held in memory; enough for a single LAN server process.
class RateLimiter {
  RateLimiter({required this.limit, required this.window, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final int limit;
  final Duration window;
  final DateTime Function() _clock;
  final _hits = <String, (DateTime, int)>{};

  bool allow(String key) {
    final now = _clock();
    if (_hits.length > 10000) {
      _hits.removeWhere((_, value) => now.difference(value.$1) >= window);
    }
    final current = _hits[key];
    if (current == null || now.difference(current.$1) >= window) {
      _hits[key] = (now, 1);
      return true;
    }
    if (current.$2 >= limit) return false;
    _hits[key] = (current.$1, current.$2 + 1);
    return true;
  }
}
