import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final FlutterTts flutterTts = FlutterTts();

  bool voiceFeedback = true;
  bool notifications = true;
  String language = 'English';

  String emergencyName = '';
  String emergencyContact = '';

  Future<void> _speak(String message) async {
    await flutterTts.stop();
    await flutterTts.setLanguage("en-US");
    await flutterTts.setPitch(1.0);
    await flutterTts.setSpeechRate(0.53);
    await flutterTts.speak(message);
  }

  Widget _buildSettingButton({
    required String label,
    required VoidCallback onDoubleTap,
    String? stateText,
    Color startColor = const Color(0xFF6DD5FA),
    Color endColor = const Color(0xFF2980B9),
  }) {
    return GestureDetector(
      onTap: () => _speak(stateText != null ? "$label is $stateText" : label),
      onDoubleTap: onDoubleTap,
      child: Container(
        margin: const EdgeInsets.all(10),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [startColor, endColor],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  void _toggleVoiceFeedback() {
    setState(() => voiceFeedback = !voiceFeedback);
    _speak("Voice Feedback ${voiceFeedback ? 'enabled' : 'disabled'}");
  }

  void _toggleNotifications() {
    setState(() => notifications = !notifications);
    _speak("Notifications ${notifications ? 'enabled' : 'disabled'}");
  }


  void _changeLanguage() {
    List<String> languages = ['English', 'Hindi', 'Marathi' , 'Gujrati' , "Spanish"];
    int currentIndex = languages.indexOf(language);
    int nextIndex = (currentIndex + 1) % languages.length;
    setState(() => language = languages[nextIndex]);
    _speak("Language set to $language");
  }

  void _addEmergencyContact() {
    TextEditingController nameController = TextEditingController();
    TextEditingController contactController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Emergency Contact"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: "Name"),
            ),
            TextField(
              controller: contactController,
              decoration: const InputDecoration(labelText: "Contact Number"),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                emergencyName = nameController.text;
                emergencyContact = contactController.text;
              });
              _speak(
                  "Emergency contact added: $emergencyName, $emergencyContact");
              Navigator.pop(context);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = [
      {
        "label": "Voice Feedback",
        "state": voiceFeedback ? "On" : "Off",
        "action": _toggleVoiceFeedback,
        "startColor": Colors.teal.shade400,
        "endColor": Colors.teal.shade700
      },
      {
        "label": "Notifications",
        "state": notifications ? "On" : "Off",
        "action": _toggleNotifications,
        "startColor": Colors.deepPurple.shade400,
        "endColor": Colors.deepPurple.shade700
      },
    
      {
        "label": "Language",
        "state": language,
        "action": _changeLanguage,
        "startColor": Colors.orange.shade400,
        "endColor": Colors.orange.shade700
      },
      {
        "label": "Emergency Contact",
        "state": emergencyName.isEmpty ? "Not Set" : emergencyName,
        "action": _addEmergencyContact,
        "startColor": Colors.red.shade400,
        "endColor": Colors.red.shade700
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: Colors.blueGrey[900],
      ),
      body: GridView.count(
        padding: const EdgeInsets.all(20),
        crossAxisCount: 2,
        childAspectRatio: 1.1,
        children: settings.map((setting) {
          return _buildSettingButton(
            label: setting["label"] as String,
            stateText: setting["state"] as String?,
            onDoubleTap: setting["action"] as VoidCallback,
            startColor: setting["startColor"] as Color,
            endColor: setting["endColor"] as Color,
          );
        }).toList(),
      ),
    );
  }
}
