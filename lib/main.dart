import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'home_tabs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  runApp(const WoundWatchApp());
}

class WoundWatchApp extends StatelessWidget {
  const WoundWatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WoundWatch',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFCC0000),
        ),
      ),
      home: const HomeTabs(),
    );
  }
}