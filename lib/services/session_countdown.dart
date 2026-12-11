import 'dart:async';

// Hitung mundur sesi yang dapat dijeda dan dilanjutkan
// Waktu dihitung dengan Stopwatch sehingga tetap akurat walaupun tick terlambat.
class SessionCountdown {
  SessionCountdown({
    required Duration initial,
    required this.onTick,
    required this.onFinished,
    this.tickInterval = const Duration(milliseconds: 200),
  }) : _remainingAtStart = initial < Duration.zero ? Duration.zero : initial;

  final void Function(Duration remaining) onTick;
  final void Function() onFinished;
  final Duration tickInterval;

  final Stopwatch _stopwatch = Stopwatch();
  Duration _remainingAtStart;
  Timer? _ticker;
  bool _isFinished = false;

  bool get isRunning => _ticker != null;

  bool get isFinished => _isFinished;

  Duration get remaining {
    final left = _remainingAtStart - _stopwatch.elapsed;
    return left < Duration.zero ? Duration.zero : left;
  }

  void start() {
    if (_isFinished || isRunning) return;
    if (remaining == Duration.zero) {
      _finish();
      return;
    }
    _stopwatch.start();
    _ticker = Timer.periodic(tickInterval, (_) => _tick());
  }

  // Menyimpan sisa waktu dan menghentikan hitung mundur
  void pause() {
    if (!isRunning) return;
    _remainingAtStart = remaining;
    _stopwatch
      ..stop()
      ..reset();
    _ticker?.cancel();
    _ticker = null;
  }

  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    _stopwatch.stop();
  }

  void _tick() {
    final left = remaining;
    if (left == Duration.zero) {
      _finish();
    } else {
      onTick(left);
    }
  }

  void _finish() {
    if (_isFinished) return;
    pause();
    _remainingAtStart = Duration.zero;
    _isFinished = true;
    onTick(Duration.zero);
    onFinished();
  }
}