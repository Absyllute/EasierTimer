import 'package:easy_timer/easy_timer.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: .system,
      darkTheme: ThemeData.dark(),
      theme: ThemeData.light(),
      home: const TimerPage(),
    );
  }
}

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  // Changes when the timer hits 5 seconds. The screen turns red.
  bool _showWarning = false;

  // A message shown under the timer.
  String _message = 'Press start';

  late final EasyTimer _timer = EasyTimer(
    timerLength: const Duration(seconds: 15),

    // How the text looks. "00:15", "00:14"...
    format: TimerFormat.mmss,

    // Runs once when you press start (not on resume).
    onStart: () => setState(() => _message = 'Focus time!'),

    // Runs once when the time reaches zero.
    onEnd: () => setState(() => _message = 'Done!'),

    // Runs every 0.1s with the time left.
    // The time is rounded to 0.1s, so == works.
    timerAt: (time) {
      if (time == const Duration(seconds: 5)) {
        setState(() {
          _showWarning = true;
          _message = 'Only 5 seconds left!';
        });
      }
    },
  );

  void _reset() {
    _timer.reset();
    setState(() {
      _showWarning = false; // timerAt works again after a reset
      _message = 'Press start';
    });
  }

  @override
  void dispose() {
    _timer.dispose(); // always dispose, or the timer keeps running
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = _showWarning ? Colors.red : null;

    return Scaffold(
      appBar: AppBar(title: const Text('easy_timer example')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Only this part rebuilds 10 times a second.
            ListenableBuilder(
              listenable: _timer.timeRemaining,
              builder: (context, _) => Column(
                children: [
                  Text(
                    _timer.text,
                    style: Theme.of(
                      context,
                    ).textTheme.displayLarge?.copyWith(color: color),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 240,
                    child: LinearProgressIndicator(
                      value: _timer.zeroToOneProgress, // 0.0 up to 1.0
                      color: color,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            Text(_message),
            const SizedBox(height: 24),

            // Buttons turn on and off depending on the status.
            ValueListenableBuilder<TimerStatus>(
              valueListenable: _timer.timerStatus,
              builder: (context, status, _) => Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: status == TimerStatus.idle ? _timer.start : null,
                    child: const Text('Start'),
                  ),
                  OutlinedButton(
                    onPressed: status == TimerStatus.running
                        ? _timer.pause
                        : null,
                    child: const Text('Pause'),
                  ),
                  OutlinedButton(
                    onPressed: status == TimerStatus.paused
                        ? _timer.resume
                        : null,
                    child: const Text('Resume'),
                  ),
                  OutlinedButton(onPressed: _reset, child: const Text('Reset')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}