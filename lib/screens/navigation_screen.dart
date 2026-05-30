import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final FlutterTts flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _speak("Navigation screen opened. Tap the button to start navigation.");
  }

  Future<void> _speak(String message) async {
    await flutterTts.stop();
    await flutterTts.setLanguage("en-US");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.53);
    await flutterTts.speak(message);
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Navigation"),
        backgroundColor: Colors.yellow[700],
        centerTitle: true,
      ),
      body: Center(
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.yellow[700],
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          icon: const Icon(Icons.navigation, color: Colors.black),
          label: const Text(
            "Start Navigation",
            style: TextStyle(color: Colors.black, fontSize: 18),
          ),
          onPressed: () async {
            await _speak("Starting navigation...");
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Navigation started!")),
            );
          },
        ),
      ),
    );
  }
}
