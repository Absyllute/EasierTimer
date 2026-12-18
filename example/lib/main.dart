import 'package:easy_timer_example/timer_page.dart';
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