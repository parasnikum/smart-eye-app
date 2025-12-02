import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class CurrentLocationScreen extends StatefulWidget {
  const CurrentLocationScreen({super.key});

  @override
  State<CurrentLocationScreen> createState() => _CurrentLocationScreenState();
}

class _CurrentLocationScreenState extends State<CurrentLocationScreen> {
  final FlutterTts flutterTts = FlutterTts();

  Future<void> _speak(String message) async {
    await flutterTts.stop();
    await flutterTts.setLanguage("en-US");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.53);
    await flutterTts.speak(message);
  }

  void _sendCurrentLocation() {
    _speak("Sending your current location");
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Current location sent!"),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _shareViaSMS() {
    _speak("Sharing location via SMS");
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Location shared via SMS!"),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _copyLocation() {
    _speak("Location copied to clipboard");
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Location copied!"),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _buildOptionButton({
    required String label,
    required VoidCallback onDoubleTap,
    Color startColor = const Color(0xFFFFB74D),
    Color endColor = const Color(0xFFFF8A65),
  }) {
    return GestureDetector(
      onTap: () => _speak(label),
      onDoubleTap: onDoubleTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [startColor, endColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: startColor.withOpacity(0.4),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Current Location"),
        backgroundColor: Colors.deepOrange.shade400,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildOptionButton(
              label: "Send My Current Location",
              onDoubleTap: _sendCurrentLocation,
              startColor: Colors.orange.shade300,
              endColor: Colors.deepOrange.shade400,
            ),
            _buildOptionButton(
              label: "Share Location via SMS",
              onDoubleTap: _shareViaSMS,
              startColor: Colors.green.shade300,
              endColor: Colors.teal.shade400,
            ),
            _buildOptionButton(
              label: "Copy Location",
              onDoubleTap: _copyLocation,
              startColor: Colors.purple.shade300,
              endColor: Colors.purple.shade500,
            ),
          ],
        ),
      ),
    );
  }
}
