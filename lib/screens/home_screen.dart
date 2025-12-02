import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FlutterTts flutterTts = FlutterTts();

  Future<void> _speak(String message) async {
    await flutterTts.stop();
    await flutterTts.setLanguage("en-US");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.53);
    await flutterTts.speak(message);
  }

  @override
  void initState() {
    super.initState();
    _speak(
      "Welcome to the Smart Eye Assistant. "
      "Tap once to hear a button name. Double tap to open the selected feature.",
    );
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  Widget _buildAccessibleButton({
    required String label,
    required IconData icon,
    required String route,
    required Color color,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async => await _speak(label),
        onDoubleTap: () async {
          await _speak("Opening $label");
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              Navigator.pushNamed(context, route);
            }
          });
        },
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.9), color.withOpacity(0.7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 45, color: Colors.black),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.orange.shade600,
        centerTitle: true,
        elevation: 0, // keeps it minimal without a title
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Your personal navigation assistant. Tap a button to hear its function, double tap to open.",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildAccessibleButton(
                    label: "Start Navigation",
                    icon: Icons.navigation_rounded,
                    route: '/navigation',
                    color: Colors.yellow.shade700,
                  ),
                  _buildAccessibleButton(
                    label: "Get Current Location",
                    icon: Icons.map_rounded,
                    route: '/currentlocation',
                    color: Colors.orange.shade600,
                  ),
                  _buildAccessibleButton(
                    label: "Emergency SOS",
                    icon: Icons.warning_amber_rounded,
                    route: '/emergency',
                    color: Colors.red.shade500,
                  ),
                  _buildAccessibleButton(
                    label: "Settings",
                    icon: Icons.settings,
                    route: '/settings',
                    color: Colors.green.shade400,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
