import 'package:easier_timer/easier_timer.dart';
import 'package:material_ui/material_ui.dart';

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});

  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage>
    with SingleTickerProviderStateMixin {
  bool _showWarning = false;
  String _message = 'Press start';

  late final EasyTimer _timer = EasyTimer(
    timerLength: const Duration(seconds: 15),
    format: TimerFormat.mmss,
    onStart: () => setState(() => _message = 'Focus time!'),
    onEnd: () => setState(() => _message = 'Done!'),
    vsync: this,
  );

  void _reset() {
    _timer.reset();
    setState(() {
      _showWarning = false;
      _message = 'Press start';
    });
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();

    _timer.at(.new(seconds: 5), () {
      setState(() {
        _showWarning = true;
        _message = 'Only 5 seconds left!';
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = _showWarning ? Colors.red : null;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ListenableBuilder(
              listenable: _timer.timeRemaining,
              builder: (context, _) => Column(
                children: [
                  Stack(
                    alignment: .center,
                    children: [
                      Text(
                        _timer.text,
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(color: color),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 240,
                        height: 240,
                        child: CircularProgressIndicator(
                          value: _timer.oneToZeroProgress,
                          color: color,
                          strokeWidth: 12,
                        ),
                      ),
                    ],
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
