/// Padding determines whether the number has a 0 at the start
/// if its single-digit
///
/// Example: 1 Hour, 30 Minutes, 9 Seconds
/// Using: unpaddedHours:paddedMinutes:paddedSeconds
/// Would return: 1:30:09
enum TimerPart {
  paddedHours,
  unpaddedHours,

  paddedMinutes,
  unpaddedMinutes,

  paddedSeconds,
  unpaddedSeconds,
}

class TimerFormat {
  const TimerFormat({required this.timerParts, this.separator = ':'});

  final List<TimerPart> timerParts;
  final String separator;

  /// Hours minutes and seconds.
  /// One without padding, using the default separator
  static const TimerFormat hmmss = TimerFormat(
    timerParts: [.unpaddedHours, .paddedMinutes, .paddedSeconds],
  );

  /// Minutes and Seconds.
  /// With padding, using the default separator
  static const TimerFormat mmss = TimerFormat(
    timerParts: [.paddedMinutes, .paddedSeconds],
  );

  /// Takes a duration and brings back a String like "01:30:10"
  /// toString can't be overridden with parameters, so we have to use toText instead...
  String toText(Duration duration) {
    int totalSeconds = (duration.inMilliseconds + 999) ~/ 1000; // rounds UP to nearest second

    final containsHours = timerParts.contains(TimerPart.paddedHours) || timerParts.contains(TimerPart.unpaddedHours);
    final containsMinutes = timerParts.contains(TimerPart.paddedMinutes) || timerParts.contains(TimerPart.unpaddedMinutes);

    int hours = 0;
    int minutes = 0;
    int seconds = totalSeconds;

    if (containsHours) {
      hours = totalSeconds ~/ 3600;
      totalSeconds %= 3600;
    }

    if (containsMinutes) {
      minutes = totalSeconds ~/ 60;
      totalSeconds %= 60;
    }

    String pad(int n) => n.toString().padLeft(2, '0');

    // im running out of variable names ngl
    List<String> pieces = [];

    for (final part in timerParts) {
      switch (part) {
        case .paddedHours:
          pieces.add(pad(hours));
        case .unpaddedHours:
          pieces.add('$hours');
        case .paddedMinutes:
          pieces.add(pad(minutes));
        case .unpaddedMinutes:
          pieces.add('$minutes');
        case .paddedSeconds:
          pieces.add(pad(seconds));
        case .unpaddedSeconds:
          pieces.add('$seconds');
      }
    }
    return pieces.join(separator);

  }
}
