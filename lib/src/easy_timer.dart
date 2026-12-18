import 'dart:async';

import 'package:clock/clock.dart';
import 'package:easier_timer/src/timer_format.dart';
import 'package:flutter/foundation.dart';

/// idle = EasyTimer class is initialized, but not running
/// running = A timer is actively running
/// paused  = A timer is stopped partway. The timer's progress gets saved
/// ended   = Timer started and finished. Start to finish.
enum TimerStatus { idle, running, paused, ended }

class EasyTimer {
  EasyTimer({
    required this.timerLength,
    this.onStart,
    this.onEnd,
    this.timerAt,
    this.format = .hmmss,
  }) : _timeRemaining = ValueNotifier(timerLength);

  final Duration timerLength;

  /// Runs when the timer first starts
  /// ignores timer resumes.
  final VoidCallback? onStart;

  /// Runs whe the timer ends.
  /// start to finish
  final VoidCallback? onEnd;

  /// Read the [TimerFormat] docs for more info
  final TimerFormat format;

  /// Rechecks every 0.1s with the time left: 10.0s, 9.9s...
  /// Example: if (time == Duration(seconds: 10)) {showWarning();}
  final void Function(Duration time)? timerAt;

  final ValueNotifier<Duration> _timeRemaining;
  final ValueNotifier<TimerStatus> _status = ValueNotifier(.idle);

  // --- public functions --- //
  ValueListenable<Duration> get timeRemaining => _timeRemaining;
  ValueListenable<TimerStatus> get timerStatus => _status;

  /// Shows the timer's progress as a formattable string
  /// Check out [TimerFormat] for info on how to format [text]
  String get text => format.toText(_timeRemaining.value);

  /// For animations that require a progress variable.
  /// Goes from 1.0 down to 0.0
  double get oneToZeroProgress {
    if (timerLength == .zero) return 0;
    return _timeRemaining.value.inMilliseconds / timerLength.inMilliseconds;
  }

  /// For animations that require a progress variable.
  /// Goes from 0.0 up to 1.0
  double get zeroToOneProgress {
    if (timerLength == .zero) return 1;
    return 1 - oneToZeroProgress; // 3000 IQ
  }

  // --- Real sht --- //
  void start() {
    if (_status.value != .idle) return;
    _stopwatch.reset();
    _stopwatch.start();
    _status.value = .running;
    _startTicking();
    onStart?.call();
    _tick(); // immediately tick. Matters if TimeLength is zero
  }

  void pause() {
    if (_status.value != .running) return;
    _stopwatch.stop();
    _tickerTimer?.cancel();
    _timeRemaining.value = _timeLeft();
    _status.value = .paused;
  }

  void resume() {
    if (_status.value != .paused) return;
    _stopwatch.start();
    _status.value = .running;
    _startTicking();
  }

  void reset() {
    _tickerTimer?.cancel();
    _stopwatch.stop();
    _stopwatch.reset();
    _lastTenthSec = null;
    _timeRemaining.value = timerLength;
    _status.value = .idle;
  }

  void dispose() {
    _tickerTimer?.cancel();
    _stopwatch.stop();
    _timeRemaining.dispose();
    _status.dispose();
  }

  // --- Private functions --- //
  final Stopwatch _stopwatch = clock.stopwatch();
  Timer? _tickerTimer;
  int? _lastTenthSec;

  Duration _timeLeft() {
    final left = timerLength - _stopwatch.elapsed;
    return left.isNegative ? .zero : left;
  }

  void _startTicking() {
    _tickerTimer?.cancel();

    _tickerTimer = Timer.periodic(.new(milliseconds: 100), (_) => _tick());
  }

  void _tick() {
    final left = _timeLeft(); // Yes, we're use this variable somewhere else in _tick();
    _timeRemaining.value = left;
    final tenths = (_timeRemaining.value.inMilliseconds / 100).round();

    if (tenths != _lastTenthSec) {
      _lastTenthSec = tenths;
      timerAt?.call(timeRemaining.value);
    }

    if (left == .zero) {
      _tickerTimer?.cancel();
      _stopwatch.stop();
      _status.value = .ended;
      onEnd?.call();
    }
  }
}
