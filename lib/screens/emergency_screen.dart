import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:geolocator/geolocator.dart';
import 'helper/database_helper.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final FlutterTts flutterTts = FlutterTts();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  bool _isLoading = false;

  final String _senderEmail = 'parasnikum04@gmail.com';
  final String _appPassword = 'blupsznegdleuwcj';

  // Function to get current location
  Future<Position?> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition();
  }

  Future<void> _sendEmergency() async {
    setState(() => _isLoading = true);

    // 1. Fetch contacts
    final List<Map<String, dynamic>> contactData =
        await _dbHelper.getContacts();
    List<String> recipients = contactData
        .map((contact) => contact['email'] as String)
        .where((email) => email.isNotEmpty)
        .toList();

    if (recipients.isEmpty) {
      _showSnackBar(
          "No contacts found! Please add them in settings.", Colors.orange);
      setState(() => _isLoading = false);
      return;
    }

    // 2. Get Location
    Position? position = await _getCurrentLocation();
    String lat = position?.latitude.toString() ?? "Unknown";
    String lon = position?.longitude.toString() ?? "Unknown";
    String mapsUrl = position != null
        ? "https://www.google.com/maps/search/?api=1&query=$lat,$lon"
        : "Location not available";

    // 3. TTS Notification
    await flutterTts
        .speak("Emergency initiated. Sending your location to family.");

    // 4. Setup SMTP
    final smtpServer = gmail(_senderEmail, _appPassword);

    // 5. Create Professional HTML Email
    final String htmlContent = '''
      <div style="font-family: Arial, sans-serif; border: 2px solid #ff0000; padding: 20px; border-radius: 10px;">
        <h2 style="color: #d32f2f;">🚨 EMERGENCY SOS ALERT</h2>
        <p>This is an automated emergency message from <strong>Smart Eye Visual Assistant App</strong>.</p>
        <p style="font-size: 16px;">The user is requesting immediate assistance.</p>
        
        <div style="background-color: #f8f9fa; padding: 15px; border-left: 5px solid #d32f2f; margin: 20px 0;">
          <strong>Current Coordinates:</strong><br>
          Latitude: $lat <br>
          Longitude: $lon
        </div>

        <a href="$mapsUrl" style="background-color: #d32f2f; color: white; padding: 15px 25px; text-decoration: none; border-radius: 5px; display: inline-block; font-weight: bold;">
          📍 VIEW LOCATION ON GOOGLE MAPS
        </a>
        
        <p style="margin-top: 25px; font-size: 12px; color: #777;">
          Sent via Emergency SOS System.
        </p>
      </div>
    ''';

    final message = Message()
      ..from = Address(_senderEmail, 'Emergency SOS')
      ..recipients.addAll(recipients)
      ..subject = '🚨 URGENT: SOS Alert - Assistance Needed!'
      ..html = htmlContent;

    try {
      await send(message, smtpServer);
      _showSnackBar("SOS and Location sent successfully!", Colors.green);
      await flutterTts.speak("SOS Sent successfully");
    } catch (error) {
      _showSnackBar("Email failed: Check your connection.", Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: color),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Emergency SOS"),
        backgroundColor: Colors.redAccent.shade700,
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(20.0),
                child: CircularProgressIndicator(color: Colors.red),
              ),
            GestureDetector(
              onTap: _isLoading ? null : _sendEmergency,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 50, vertical: 40),
                decoration: BoxDecoration(
                  color: _isLoading ? Colors.grey : Colors.red.shade600,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.shade200,
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Text(
                  _isLoading ? "..." : "SOS",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              "Tap to alert all contacts",
              style: TextStyle(color: Colors.grey, fontSize: 16),
            )
          ],
        ),
      ),
    );
  }
}
