import 'dart:async';
import 'dart:nativewrappers/_internal/vm/lib/ffi_allocation_patch.dart';

import 'package:clock/clock.dart';
import 'package:easy_timer/easy_timer.dart';
import 'package:flutter/foundation.dart';

// todo: explain idle
enum TimerStatus { idle, running, paused, ended }

class EasyTimer {
  new({
    required this.timerLength,
    this.onStart,
    this.onEnd,
    this.timerAt,
    this.format = .hmmss,
  }) : _timeRemaining = ValueNotifier(timerLength);

  final Duration timerLength;
  final VoidCallback? onStart;
  final VoidCallback? onEnd;

  final TimerFormat format;

  final void Function(Duration time)? timerAt;

  final ValueNotifier<Duration> _timeRemaining;
  final ValueNotifier<TimerStatus> _status = ValueNotifier(.idle);

  ValueListenable<Duration> get timeRemaining => _timeRemaining;
  ValueListenable<TimerStatus> get timerStatus => _status;

  String get text => format.toText(_timeRemaining.value);

  double get oneToZeroProgress {
    if (timerLength == .zero) return 0;
    return _timeRemaining.value.inMilliseconds / timerLength.inMilliseconds;
  }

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
    _tickerTimer?.call();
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
