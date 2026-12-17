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
    return _timeRemaining.value.inMilliseconds /
        timerLength.inMilliseconds /
        1000;
  }

  double get zeroToOneProgress {
    if (timerLength == .zero) return 1;
    return 1 - oneToZeroProgress; // 3000 IQ
  }
}
