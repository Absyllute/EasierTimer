# EasierTimer

A pausable countdown timer for Flutter.

Time comes from a `Stopwatch`, not `DateTime.now()`. If you pause it for an hour,
it resumes **exactly** where it left off. Without skips!!!!

## Features

- `start()`, `pause()`, `resume()`, `reset()`, `dispose()`
- `timeRemaining` and `timerStatus` are `ValueListenable`s, so your UI can rebuild without much code
- `onStart` and `onEnd` callbacks
- `timerAt` callback that gives you the time left every 0.1 seconds. Allowing you to execute code when a timer reaches a certain point
- Text formatting with simple enums (no format strings)
- Two progress values for animations: 1 to 0, and 0 to 1

## Requirements

This package uses Dart's dot shorthand syntax (`.zero`, `.idle`, and so on), so it needs **Dart 3.10 or newer**.

## Install

Add it to your `pubspec.yaml`:

```yaml
dependencies:
  easier_timer: ^0.1.0
```

Then import it:

```dart
import 'package:easier_timer/easier_timer.dart';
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

`timer.text` gives you the time left as a `String` (like `"24:59"`) using the formatting you picked (or the default).
It's just a plain getter, so Flutter doesn't know when it changes.
You need to tell your widget to rebuild whenever the time changes. You can do it in different ways

### Option 1: `ListenableBuilder` (recommended)

Only the `Text` rebuilds, so the rest of your screen is left alone. (optimised)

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
    timer.dispose(); // always dispose, or the timer keeps running!!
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

No builder widgets, but the whole widget has to rebuild 10 times a second. It's fine for testing, but it's not recommended.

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

`timerStatus` is a `ValueListenable<TimerStatus>` datatype. Here are the different statuses a timer can be in:

| Status    | Meaning                                                           |
| --------- | ----------------------------------------------------------------- |
| `idle`    | Timer's been initialized, but not used. Time left is still full.  |
| `running` | Actively counting down.                                           |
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

In this example, when the timer reaches 5 seconds remaining, it shows a warning:

```dart
timerAt: (time) {
  if (time == const Duration(seconds: 5)) {
    swapToWarningUI();
  }
},
```
note:
- Each value is sent once. Pausing and resuming on a value does not send it again.
- `reset()` starts the count over, so your check works again on the next run.
- If the device is very laggy and a tick comes in more than about 0.1 seconds late, a value can be skipped if a lag spike is timed unfortunately, and `==` would miss it. If you need a guarantee, use `<=` with your own flag:

Failproof example of the warning screen:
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

`timer.text` uses the `format` you give the timer. A `TimerFormat` is just a list of `TimerPart`s:

```dart
final timer = EasyTimer(
  timerLength: const Duration(hours: 1),
  format: const TimerFormat(
    timerParts: [.paddedMinutes, .paddedSeconds],
  ),
);
```

### Parts

Example with 3 hours, 5 minutes and 9 seconds left:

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

Two getters give you a number from 0.0 to 1.0, for things like progress indicators:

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

## Additional information
---

- **Issues and feature requests:** open an issue on
  the [repo](https://github.com/Absyllute/EasierTimer).
- **Contributing:** pull requests are welcome. Please run `dart format .`, `flutter analyze`, and
  `flutter test` before submitting.
- **Licence:** see [LICENCE](LICENSE).
 
