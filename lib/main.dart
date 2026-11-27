import 'package:flutter/material.dart';
import 'core/commands.dart';
import 'core/settings.dart';
import 'core/vision_commands.dart';
import 'screens/apps.dart';
import 'screens/life.dart';
import 'screens/nav_screen.dart';
import 'screens/home.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Settings.i.load();
  registerVisionCommands();
  registerNavCommands();
  registerLifeCommands();
  registerAppsCommands();
  ErrorWidget.builder = (d) => Material(
        color: Colors.transparent,
        child: Center(child: Text('Error: ${d.exceptionAsString()}', style: const TextStyle(color: Colors.orange, fontSize: 14))),
      );
  runApp(const BasiraApp());
}

class BasiraApp extends StatelessWidget {
  const BasiraApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (context, _) {
        final s = Settings.i;
        return MaterialApp(
          navigatorKey: navKey,
          title: 'BASIRA AI',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          builder: (context, child) => Directionality(
            textDirection: s.ar ? TextDirection.rtl : TextDirection.ltr,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(s.textScale)),
              child: child!,
            ),
          ),
          home: const HomeScreen(),
        );
      },
    );
  }
}
