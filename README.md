# EasierTimer

A pausable countdown timer for Flutter.

Time comes from a `Stopwatch`, not `DateTime.now()`. If you pause it for an hour,
it resumes **exactly** where it left off. Without skips!!!!

## Features

- `start()`, `pause()`, `resume()`, `reset()`, `dispose()`
- Start partway through with `start(startAt: ...)`, so progress animations can begin in the middle.
  Useful for resuming a timer that was disposed of.
- Frame-synced: updates once per frame (vsync), so it matches your device's refresh rate (60, 90, 120Hz...)
- `timeRemaining` and `timerStatus` are `ValueListenable`s, so your UI can rebuild without much code
- `onStart` and `onEnd` callbacks
- `at()` runs code when the timer passes a certain point, like "show a warning at 5 seconds left". It can't be missed, even if a frame is dropped
- Text formatting with simple enums (no format strings)
- Two progress values for animations: 1 to 0, and 0 to 1

## Requirements

This package uses Dart's dot shorthand syntax (`.zero`, `.idle`, and so on), so it needs **Dart 3.10 or newer**.

## Install

Add it to your `pubspec.yaml`:

```yaml
dependencies:
  easier_timer: ^0.2.0
```

Then import it:

```dart
import 'package:easier_timer/easier_timer.dart';
```

## Quick start

`EasyTimer` needs a `vsync` (a `TickerProvider`) so it can tick with the screen. The easiest way is to create it inside a `State` that uses `SingleTickerProviderStateMixin`, and pass `this`:

```dart
class _MyState extends State<MyWidget> with SingleTickerProviderStateMixin {
  late final timer = EasyTimer(
    timerLength: const Duration(minutes: 25),
    vsync: this,
    onStart: () => print('Started!'),
    onEnd: () => print('Done!'),
  );

  @override
  void initState() {
    super.initState();
    timer.at(const Duration(minutes: 5), () => showWarning());
    timer.start();
  }

  @override
  void dispose() {
    timer.dispose(); // before super.dispose()
    super.dispose();
  }

// ...
}
```

Controls:

```dart
timer.start();
timer.pause();
timer.resume();
timer.reset();
timer.dispose(); // when you're done with it
```

If you create more than one `EasyTimer` in the same `State`, use `TickerProviderStateMixin` (no "Single") instead.

## Showing the timer in your UI

`timer.text` gives you the time left as a `String` (like `"24:59"`) using the formatting you picked (or the default).
It's just a plain getter, so Flutter doesn't know when it changes.
You need to tell your widget to rebuild whenever the time changes. You can do it in different ways.

### Option 1: `ListenableBuilder` (recommended)

Only the `Text` rebuilds, so the rest of your screen is left alone. (optimised)

```dart
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with SingleTickerProviderStateMixin {
  late final timer = EasyTimer(
    timerLength: const Duration(minutes: 25),
    vsync: this,
    format: TimerFormat.mmss,
  );

  @override
  void initState() {
    super.initState();
    timer.start();
  }

  @override
  void dispose() {
    timer.dispose();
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

No builder widgets, but the whole widget has to rebuild every frame. It's fine for testing, but it's not recommended.

```dart
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with SingleTickerProviderStateMixin {
  late final timer = EasyTimer(
    timerLength: const Duration(minutes: 25),
    vsync: this,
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
    timer.dispose();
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

## Starting partway through

Pass `startAt` to `start()` to treat some of the time as already gone. `timerLength` stays the same, so the progress values start partway through too.

```dart
final timer = EasyTimer(
  timerLength: const Duration(seconds: 10),
  vsync: this,
);

timer.start(startAt: const Duration(seconds: 4));
// Time left: 6 seconds
// zeroToOneProgress: 0.4
// oneToZeroProgress: 0.6
```

To start from a progress value, such as halfway:

```dart
timer.start(startAt: timer.timerLength * 0.5);
```

Things to note:

- `startAt` is the time already elapsed, **not** the time left.
- Values below zero are treated as zero. Values at or above `timerLength` end the timer straight away.
- `at()` markers that are already behind the starting point are skipped. A marker exactly on the starting point runs immediately.
- `onStart` still runs.
- `reset()` goes back to the full time, so pass `from` again if you want the same starting point.

## Callbacks

### `onStart`

Runs once when the timer starts. It does **not** run again on `resume()`.

### `onEnd`

Runs once when the time left reaches zero.

### `at()`

Runs a function once, the first time the time left is **at or below** a point you choose.

```dart
timer.at(const Duration(seconds: 5), () {
  swapToWarningUI();
});
```

You can add as many as you like:

```dart
timer.at(const Duration(seconds: 10), () => showHint());
timer.at(const Duration(seconds: 5), () => showWarning());
```

`at()` returns a function that removes the marker, in case you change your mind:

```dart
final cancel = timer.at(const Duration(seconds: 5), () => swapToWarningUI());

cancel(); // it won't fire anymore
```

## Formatting the text

`timer.text` uses the `format` you give the timer. A `TimerFormat` is just a list of `TimerPart`s:

```dart
final timer = EasyTimer(
  timerLength: const Duration(hours: 1),
  vsync: this,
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

Two getters give you a number from 0.0 to 1.0, for things like progress indicators. Because the timer is frame-synced, they update every frame, so animations stay smooth at any refresh rate.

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

| Parameter     | Required | Description                                                            |
|---------------|----------|------------------------------------------------------------------------|
| `timerLength` | yes      | How long the countdown is.                                             |
| `vsync`       | yes      | A `TickerProvider`, usually `this` from a `State` with a ticker mixin. |
| `onStart`     | no       | Runs once when the timer starts.                                       |
| `onEnd`       | no       | Runs once when the timer ends.                                         |
| `format`      | no       | How `text` looks. Defaults to `TimerFormat.hmmss`.                     |

**Getters**

| Getter              | Type                           |
| ------------------- | ------------------------------ |
| `timeRemaining`     | `ValueListenable<Duration>`    |
| `timerStatus`       | `ValueListenable<TimerStatus>` |
| `text`              | `String`                       |
| `oneToZeroProgress` | `double`                       |
| `zeroToOneProgress` | `double`                       |

**Methods**

| Method                       | Description                                                                                       |
|------------------------------|---------------------------------------------------------------------------------------------------|
| `start()`                    | Starts the timer. Only works from `idle`.                                                         |
| `pause()`                    | Pauses the timer. Only works from `running`.                                                      |
| `resume()`                   | Continues a paused timer. Only works from `paused`.                                               |
| `reset()`                    | Back to `idle` with full time. Re-arms every `at()` marker.                                       |
| `at(Duration, VoidCallback)` | Runs the callback once when the time left reaches that point. Returns a function that removes it. |
| `dispose()`                  | Cleans everything up. Call it in your `State`'s `dispose()`.                                      |
## Additional information
---

- **Issues and feature requests:** open an issue on
  the [repo](https://github.com/Absyllute/EasierTimer).
- **Contributing:** pull requests are welcome. Please run `dart format .`, `flutter analyze`, and
  `flutter test` before submitting.
- **Licence:** see [LICENCE](LICENSE).