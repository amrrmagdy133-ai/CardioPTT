import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/home_shell.dart';
import 'state/monitor_controller.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => MonitorController(),
      child: const CardioPttApp(),
    ),
  );
}

class CardioPttApp extends StatelessWidget {
  const CardioPttApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.select<MonitorController, bool>((c) => c.isArabic);
    return MaterialApp(
      title: 'CardioPTT',
      debugShowCheckedModeBanner: false,
      theme: CardioTheme.build(isArabic),
      builder: (context, child) {
        return Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const HomeShell(),
    );
  }
}
