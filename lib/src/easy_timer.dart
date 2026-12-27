// Human middleware refers to someone who's only job is to be a ctrl+c, ctrl+v bridge between
// a codebase and a chatbot. Essentially, cognitive outsourcers. ~ Absyllute, December 2026

import 'package:clock/clock.dart';
import 'package:easier_timer/src/timer_format.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// idle = EasyTimer class is initialized, but not running
/// running = A timer is actively running
/// paused  = A timer is stopped partway. The timer's progress gets saved
/// ended   = Timer started and finished. Start to finish.
enum TimerStatus { idle, running, paused, ended }

class _Marker {
  final Duration at;
  final VoidCallback callback;
  bool fired = false;

  _Marker({required this.at, required this.callback});
}

class EasyTimer {
  EasyTimer({
    required this.timerLength,
    required this.vsync,
    this.onStart,
    this.onEnd,
    this.format = .hmmss,
  }) : _timeRemaining = ValueNotifier(timerLength);

  /// Required in order to update animations every frame based on
  /// the device's refresh rate (60, 90, 120 times per second)
  final TickerProvider vsync;

  late final Ticker _ticker = vsync.createTicker((_) => _tick());

  Duration _timerOffset = .zero;

  /// Defines how long the timer is
  final Duration timerLength;

  /// Runs when the timer first starts
  /// ignores timer resumes.
  final VoidCallback? onStart;

  /// Runs whe the timer ends.
  /// start to finish
  final VoidCallback? onEnd;

  /// Read the [TimerFormat] docs for more info
  final TimerFormat format;

  final List<_Marker> _markers = [];

  VoidCallback at(Duration time, VoidCallback callback) {
    final marker = _Marker(at: time, callback: callback);
    _markers.add(marker);

    _markers.sort((a, b) => b.at.compareTo(a.at)); // Descending order.
    return () => _markers.remove(marker);
  }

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

  // --- Real stuff --- //
  /// This method starts the timer
  /// [startAt] defines at what point the timer should start at
  /// This also changes [zeroToOneProgress] and [oneToZeroProgress] and
  /// makes then start in the middle of an animations, rather than at the beginning
  void start({Duration startAt = .zero}) {
    if (_status.value != .idle) return;

    // Safety isn't for developers with an ounce of common sense.
    // It's for all the human middleware that don't know how to code.
    // :face_with_bags_under_eyes:
    _timerOffset = startAt < .zero ? .zero : (startAt > timerLength ? timerLength : startAt);

    final startingTimeLeft = timerLength - _timerOffset;

    // Skips markers where their start time is behind the starting point
    // Otherwise all of them would fire on the first tick...
    for (final marker in _markers) {
      marker.fired = marker.at > startingTimeLeft;
    }

    _stopwatch.reset();
    _stopwatch.start();
    _timeRemaining.value = startingTimeLeft;
    _status.value = .running;
    _startTicking();
    onStart?.call();

    // immediately tick. Matters if [timeLength] is zero (which it shouldn't be... But human middleware has to be accounted for)
    _tick();
  }

  void pause() {
    if (_status.value != .running) return;
    _stopwatch.stop();
    _stopTicking();
    _timeRemaining.value = _timeLeft();
    _status.value = .paused;
  }

  void resume() {
    if (_status.value != .paused) return;
    _startTicking();
    _stopwatch.start();
    _status.value = .running;
    _startTicking();
  }

  void reset() {
    _stopTicking();
    _stopwatch.stop();
    _stopwatch.reset();
    _timeRemaining.value = timerLength;
    _status.value = .idle;
    _timerOffset = .zero;

    for (final marker in _markers) {
      marker.fired = false;
    }
  }

  /// Remember to run before super.dispose()!!!!
  void dispose() {
    _stopTicking();
    _ticker.dispose();
    _stopwatch.stop();
    _timeRemaining.dispose();
    _status.dispose();
  }

  // --- Private functions --- //
  final Stopwatch _stopwatch = clock.stopwatch();

  Duration _timeLeft() {
    // I spent hours debugging the wrong codebase because i thought this one
    // was perfect ~ Absyllute (v0.2.1 - v0.2.2)
    final left = timerLength - _timerOffset - _stopwatch.elapsed;
    return left.isNegative ? .zero : left;
  }

  void _fireMarkers(Duration timeLeft) {
    List<_Marker>? markersDueToRun;

    for (final marker in _markers) {
      if (timeLeft > marker.at) break;
      if (marker.fired) continue; // "skip" this marker if it's already fired.

      marker.fired = true;
      (markersDueToRun ??= []).add(marker);
    }

    markersDueToRun?.forEach((element) => element.callback());
  }

  void _startTicking() {
    if (!_ticker.isActive) _ticker.start();
  }

  void _stopTicking() {
    if (_ticker.isActive) _ticker.stop();
  }

  void _tick() {
    final left = _timeLeft(); // Yes, we're use this variable somewhere else in _tick();
    _timeRemaining.value = left;
    _fireMarkers(left);

    if (left == .zero) {
      _stopTicking();
      _stopwatch.stop();
      _status.value = .ended;
      onEnd?.call();
    }
  }
}
