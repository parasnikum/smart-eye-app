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
      "Welcome to the Smart Eye Assistant. Tap once to hear a button name. Double tap to open.",
    );
  }

  @override
  void dispose() {
    flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // 1. HERO SECTION (Based on your wireframe)
          SliverToBoxAdapter(
            child: _buildHeroSection(),
          ),

          // 2. ACTION GRID (Responsive & Scrollable)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, // Smaller, usable buttons
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.9,
              ),
              delegate: SliverChildListDelegate([
                // _buildActionButton("Nav", Icons.navigation_rounded,
                //     '/navigation', Colors.yellow.shade700),
                // _buildActionButton("Location", Icons.map_rounded,
                //     '/currentlocation', Colors.orange.shade600),
                _buildActionButton("SOS", Icons.warning_amber_rounded,
                    '/emergency', Colors.red.shade500),
                // _buildActionButton(
                //     "Map", Icons.layers_rounded, '/map', Colors.green.shade400),
                // _buildActionButton("OBJ", Icons.visibility_rounded, '/obj',
                //     Colors.purple.shade400),
                _buildActionButton(
                    "Map Navigation",
                    Icons.center_focus_strong_rounded,
                    '/map',
                    Colors.blue.shade400),
                _buildActionButton("Object Detection", Icons.videocam_rounded,
                    '/obj', Colors.pink.shade400),
                // _buildActionButton("Settings", Icons.settings, '/settings',
                //     Colors.blueGrey.shade400),
                _buildActionButton("Face Register", Icons.face, '/faceregister',
                    Colors.blueGrey.shade400),
                _buildActionButton("Registerd Faces", Icons.verified_user,
                    '/userlist', Colors.blueGrey.shade400),
                _buildActionButton("Identify Faces", Icons.face_4,
                    '/identifyface', Colors.blueGrey.shade400),
                _buildActionButton("Currency Detect", Icons.eco_outlined,
                    '/currency', Colors.blueGrey.shade400),
                _buildActionButton(
                    "Emergency Contacts",
                    Icons.person_4_outlined,
                    '/emegencycontact',
                    Colors.blueGrey.shade400),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.45,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Smart Eye Visual Assistant",
            style: TextStyle(
                color: Colors.white54,
                fontSize: 13,
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.network(
                      'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcQ0qfyfG-bqmNHmqfqa2jPjopLIxld2CuYd5g&s',
                      height: 250, // Adjust height as needed
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.broken_image,
                            size: 50); // Shows if link fails
                      },
                    ),
                    Positioned(
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          "Smart Eye Visual Assitant",
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              letterSpacing: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
      String label, IconData icon, String route, Color color) {
    return Material(
      color: const Color(0xFF222222),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _speak(label),
        onDoubleTap: () async {
          await _speak("Opening $label");
          if (mounted) Navigator.pushNamed(context, route);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
