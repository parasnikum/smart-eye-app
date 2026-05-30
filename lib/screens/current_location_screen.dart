import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.speak(message);
  }

  void _triggerAction(String message, String snackbarText) {
    HapticFeedback.heavyImpact();
    _speak(message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.grey[900],
        content:
            Text(snackbarText, style: const TextStyle(color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Dark Background
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Location Services",
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Your Position",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white70),
            ),
            const SizedBox(height: 12),

            // --- DARK MAP CARD ---
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white10),
                image: const DecorationImage(
                  // Using a darker placeholder style
                  image: NetworkImage('https://placeholder.com/dark-map'),
                  fit: BoxFit.cover,
                  opacity: 0.6,
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(Icons.location_on,
                        size: 50, color: Colors.indigoAccent[100]),
                  ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text("GPS Active",
                          style: TextStyle(
                              color: Colors.greenAccent, fontSize: 10)),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),

            // --- ACTION BUTTONS ---
            _buildActionCard(
              label: "Send My Current Location",
              subtitle: "Alert your emergency contacts",
              icon: Icons.send_rounded,
              color: Colors.orangeAccent,
              onDoubleTap: () =>
                  _triggerAction("Sending location", "Current location sent!"),
            ),

            _buildActionCard(
              label: "Share via SMS",
              subtitle: "Send coordinates to a friend",
              icon: Icons.message_rounded,
              color: Colors.tealAccent,
              onDoubleTap: () =>
                  _triggerAction("Sharing via SMS", "SMS Interface opened!"),
            ),

            _buildActionCard(
              label: "Copy Location",
              subtitle: "Save to your clipboard",
              icon: Icons.content_copy_rounded,
              color: Colors.indigoAccent,
              onDoubleTap: () =>
                  _triggerAction("Location copied", "Copied to clipboard!"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard({
    required String label,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onDoubleTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _speak(label),
        onDoubleTap: onDoubleTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E1E), // Slightly lighter than background
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: Colors.grey[700]),
            ],
          ),
        ),
      ),
    );
  }
}
