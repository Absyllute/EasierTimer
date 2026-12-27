## WiP: 0.3.0
- Fix: Fixed timer's `startAt` by actually calculating `timeRemaining` using the offset!!!!! (test your code kids)

## 0.2.1

- Added startAt to `timer.start()` allow a timer to start partway through. This also affects
  animations using `oneToZeroProgress()` and `zeroToOneProgress()`.

## 0.2.0

- Update Timer's ticks to run once per frame (based on the devices refresh rate) rather than every
  0.1s. This smoothens out animations, specifically `zeroToOneProgress();` and
  `oneToZeroProgress();`
- Replaced `timerAt:` callback with `.at()`, which works more reliably since timestamps cant
  accidentally get skipped due to lag-spikes or dropped frames. Check `README.md` for more info.

## 0.1.1

- Fixed timer's second calculations not properly dividing between hours and minutes. (1 minute
  30-second timers would appear as 1:90, 1 min 90 secs)

## 0.1.0

Initial release!!

- `EasyTimer`, a pausable countdown timer with `start()`, `pause()`, `resume()`, `reset()` and
  `dispose()`.
- Time is counted with a `Stopwatch`, so paused time is never counted and time never jumps on
  resume.
- `timeRemaining` and `timerStatus` as `ValueListenable`s.
- `TimerStatus` with `idle`, `running`, `paused` and `ended`.
- `onStart` and `onEnd` callbacks.
- `timerAt` callback, called every 0.1 seconds with the time left rounded to the nearest 0.1 second.
- `TimerFormat` and `TimerPart` for formatting the time as text, with the `hmmss` and `mmss`
  presets.
- `text` getter that shows the time left using the timer's `format`.
- `oneToZeroProgress` and `zeroToOneProgress` for progress bars and animations.
- Requires Dart 3.10 or newer.