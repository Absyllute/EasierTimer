# easy_timer

A pausable countdown timer for Flutter.

It only counts time while it is running. If you pause it for an hour, it resumes with exactly the same time left. No jumps, no skipped time.

## Features

- `start()`, `pause()`, `resume()`, `reset()`, `dispose()`
- Time comes from a `Stopwatch`, not `DateTime.now()`, so pausing can never make time jump
- `timeRemaining` and `timerStatus` are `ValueListenable`s, so your UI can rebuild without much code
- `onStart` and `onEnd` callbacks
- `timerAt` callback that gives you the time left every 0.1 seconds
- Text formatting with simple building blocks (no format strings)
- Two progress values for animations: 1 to 0, and 0 to 1

## Requirements

This package uses Dart's dot shorthand syntax (`.zero`, `.idle`, and so on), so it needs **Dart 3.10 or newer**.

## Install

Add it to your `pubspec.yaml`:

```yaml
dependencies:
  easy_timer:
    git:
      url: https://github.com/YOUR_NAME/easy_timer # change this
```

Then import it:

```dart
import 'package:easy_timer/easy_timer.dart';
```

## Quick start

```dart
final timer = EasyTimer(
  timerLength: const Duration(minutes: 25),
  onStart: () => print('Started!'),
  onEnd: () => print('Done!'),
  timerAt: (time) {
    if (time == const Duration(minutes: 5)) {
      showWarning();
    }
  },
);
 
timer.start();
timer.pause();
timer.resume();
timer.reset();
timer.dispose(); // when you are done with it
```

## Showing the timer in your UI

`timer.text` gives you the time left as a `String` (like `"24:59"`). It is a plain getter, so Flutter doesn't know when it changes. You need to tell your widget to rebuild whenever the time changes. There are two ways.

### Option 1: `ListenableBuilder` (recommended)

Only the `Text` rebuilds, so the rest of your screen is left alone.

```dart
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});
 
  @override
  State<FocusScreen> createState() => _FocusScreenState();
}
 
class _FocusScreenState extends State<FocusScreen> {
  final timer = EasyTimer(
    timerLength: const Duration(minutes: 25),
    format: TimerFormat.mmss,
  );
 
  @override
  void initState() {
    super.initState();
    timer.start();
  }
 
  @override
  void dispose() {
    timer.dispose(); // always dispose, or the timer keeps running
    super.dispose();
  }
 
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: timer.timeRemaining,
      builder: (context, _) => Text(timer.text), // "24:59", "24:58"...
    );
  }
}
```

### Option 2: `setState`

No builder, but the whole widget rebuilds 10 times a second. That's fine for a small screen.

```dart
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});
 
  @override
  State<FocusScreen> createState() => _FocusScreenState();
}
 
class _FocusScreenState extends State<FocusScreen> {
  final timer = EasyTimer(
    timerLength: const Duration(minutes: 25),
    format: TimerFormat.mmss,
  );
 
  @override
  void initState() {
    super.initState();
    timer.timeRemaining.addListener(() => setState(() {}));
    timer.start();
  }
 
  @override
  void dispose() {
    timer.dispose(); // always dispose, or the timer keeps running
    super.dispose();
  }
 
  @override
  Widget build(BuildContext context) {
    return Text(timer.text);
  }
}
```

## Status

`timerStatus` is a `ValueListenable<TimerStatus>`. It is always one of these:

| Status    | Meaning                                                           |
| --------- | ----------------------------------------------------------------- |
| `idle`    | Created (or reset) but not started. Time left is the full length. |
| `running` | Counting down.                                                    |
| `paused`  | Stopped partway. The time left is saved.                          |
| `ended`   | Started and finished all the way to zero.                         |

Each method only works from the right status. Pressing a button at the wrong time does nothing:

| Method     | Works from |
| ---------- | ---------- |
| `start()`  | `idle`     |
| `pause()`  | `running`  |
| `resume()` | `paused`   |
| `reset()`  | any status |

`reset()` goes back to `idle` with the full time left, so you can `start()` again.

## Callbacks

### `onStart`

Runs once when the timer starts. It does **not** run again on `resume()`.

### `onEnd`

Runs once when the time left reaches zero.

### `timerAt`

Runs every 0.1 seconds with the time left, rounded to the nearest 0.1 second: `10.0s`, `9.9s`, `9.8s`...

Use it to react when the timer reaches a certain value:

```dart
timerAt: (time) {
  if (time == const Duration(seconds: 5)) {
    swapToWarningUI();
  }
},
```

- Each value is sent once. Pausing and resuming on a value does not send it again.
- `reset()` starts the count over, so your check works again on the next run.
- If the phone is very busy and a tick comes in more than about 0.1 seconds late, a value can be skipped, and `==` would miss it. If you need a guarantee, use `<=` with your own flag:

```dart
var warned = false;
 
timerAt: (time) {
  if (!warned && time <= const Duration(seconds: 5)) {
    warned = true;
    swapToWarningUI();
  }
},
```

## Formatting the text

`timer.text` uses the `format` you give the timer. A `TimerFormat` is a list of `TimerPart`s:

```dart
final timer = EasyTimer(
  timerLength: const Duration(hours: 1),
  format: const TimerFormat(
    timerParts: [.paddedMinutes, .paddedSeconds],
  ),
);
```

### Parts

| Part              | Example |
| ----------------- | ------- |
| `paddedHours`     | `03`    |
| `unpaddedHours`   | `3`     |
| `paddedMinutes`   | `05`    |
| `unpaddedMinutes` | `5`     |
| `paddedSeconds`   | `09`    |
| `unpaddedSeconds` | `9`     |

"Padded" means a zero is added at the start of a single digit.

Parts show in the order you list them. They are joined by `separator`, which is `:` unless you change it.

### The biggest unit takes everything above it

The largest unit in your list is not capped. With 3 hours, 5 minutes and 9 seconds left:

| Parts                                           | Result     |
| ----------------------------------------------- | ---------- |
| `[paddedHours, paddedMinutes, paddedSeconds]`   | `03:05:09` |
| `[paddedMinutes, paddedSeconds]`                | `185:09`   |
| `[paddedHours, paddedMinutes, unpaddedSeconds]` | `03:05:9`  |
| `[unpaddedSeconds]`                             | `11109`    |

### Custom separator

```dart
const TimerFormat(
  timerParts: [.paddedMinutes, .paddedSeconds],
  separator: '.',
) // "05.09"
```

### Presets

| Preset              | Example   |
| ------------------- | --------- |
| `TimerFormat.hmmss` | `1:30:09` |
| `TimerFormat.mmss`  | `90:09`   |

`hmmss` is the default.

## Progress for animations

Two getters give you a number from 0.0 to 1.0, for things like progress bars:

| Getter              | Start | End |
| ------------------- | ----- | --- |
| `oneToZeroProgress` | 1.0   | 0.0 |
| `zeroToOneProgress` | 0.0   | 1.0 |

```dart
ListenableBuilder(
  listenable: timer.timeRemaining,
  builder: (context, _) =>
      LinearProgressIndicator(value: timer.zeroToOneProgress),
)
```

A timer with a length of zero counts as finished: `oneToZeroProgress` is `0` and `zeroToOneProgress` is `1`.

## How it works

A `Stopwatch` counts up, but only while the timer is running. The time left is always `timerLength - stopwatch time`.

`pause()` stops the stopwatch and `resume()` starts it again, so paused time is never counted.

A `Timer` wakes up every 100 milliseconds and reads the stopwatch. It does not do any counting itself, so a late wake-up can never make the timer drift.

## Testing

Your tests don't have to wait in real time. The stopwatch comes from the [`clock`](https://pub.dev/packages/clock) package, so `fakeAsync` can fake it:

```dart
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
 
test('paused time is not counted', () {
  fakeAsync((async) {
    // Create the timer INSIDE fakeAsync.
    final t = EasyTimer(timerLength: const Duration(seconds: 10));
    t.start();
 
    async.elapse(const Duration(seconds: 3));
    t.pause();
 
    async.elapse(const Duration(hours: 1)); // ignored
    expect(t.timeRemaining.value, const Duration(seconds: 7));
 
    t.resume();
    async.elapse(const Duration(seconds: 7));
    expect(t.timerStatus.value, TimerStatus.ended);
  });
});
```

Add these to your `dev_dependencies`:

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  fake_async: ^1.3.1
```

## API summary

**Constructor**

| Parameter     | Required | Description                                        |
| ------------- | -------- | -------------------------------------------------- |
| `timerLength` | yes      | How long the countdown is.                         |
| `onStart`     | no       | Runs once when the timer starts.                   |
| `onEnd`       | no       | Runs once when the timer ends.                     |
| `timerAt`     | no       | Runs every 0.1s with the time left.                |
| `format`      | no       | How `text` looks. Defaults to `TimerFormat.hmmss`. |

**Getters**

| Getter              | Type                           |
| ------------------- | ------------------------------ |
| `timeRemaining`     | `ValueListenable<Duration>`    |
| `timerStatus`       | `ValueListenable<TimerStatus>` |
| `text`              | `String`                       |
| `oneToZeroProgress` | `double`                       |
| `zeroToOneProgress` | `double`                       |

**Methods:** `start()`, `pause()`, `resume()`, `reset()`, `dispose()`
 
