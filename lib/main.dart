import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/current_location_screen.dart';
import 'screens/emergency_screen.dart';
import 'screens/navigation_screen.dart';

void main() {
  runApp(const SmartNavApp());
}

class SmartNavApp extends StatelessWidget {
  const SmartNavApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Navigation',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      initialRoute: '/', // Home screen
      routes: {
        '/': (context) => const HomeScreen(),
        '/currentlocation': (context) => const CurrentLocationScreen(),
        '/emergency': (context) => const EmergencyScreen(),
        '/navigation': (context) => const NavigationScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}
