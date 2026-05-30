import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_location_marker/flutter_map_location_marker.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:geolocator/geolocator.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_compass/flutter_compass.dart';

// --- PERSISTENCE LAYER ---
List<LatLng> persistentRoute = [];
List<Map<String, dynamic>> persistentSteps = [];
String persistentInstruction = "Smart Eye Active. Double tap to search.";
double currentUserHeading = 0.0;

class MapNavigation extends StatefulWidget {
  @override
  _MapNavigationState createState() => _MapNavigationState();
}

class _MapNavigationState extends State<MapNavigation> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController =
      TextEditingController(); // Added Controller
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isNavigating = false;
  StreamSubscription<Position>? _positionStream;
  StreamSubscription<CompassEvent>? _compassStream;

  @override
  void initState() {
    super.initState();
    _speak(
        "Press Left bottom corner to get location update , Right bottom corner to center the map");
    _initTts();
    _setupLocation();
  }

  void _initTts() async {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.5);
    _speak(persistentInstruction);
  }

  Future<void> _setupLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      Position pos = await Geolocator.getCurrentPosition();
      _mapController.move(LatLng(pos.latitude, pos.longitude), 18);

      _startCompass();
      if (persistentRoute.isNotEmpty) {
        setState(() => _isNavigating = true);
        _startBackgroundServices();
      }
    }
  }

  void _startCompass() {
    _compassStream = FlutterCompass.events?.listen((event) {
      if (mounted) setState(() => currentUserHeading = event.heading ?? 0.0);
    });
  }

  void _startBackgroundServices() {
    _positionStream?.cancel();
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation, distanceFilter: 0),
    ).listen((pos) => _processNavigation(pos));
  }

  void _processNavigation(Position pos) {
    if (persistentSteps.isEmpty) {
      _speak("Destination reached.");
      setState(() => _isNavigating = false);
      return;
    }

    final Map<String, dynamic> step = persistentSteps[0];

    // SAFE EXTRACTION OF INSTRUCTION
    // Most OSRM APIs put the human-readable part in maneuver['instruction']
    final Map<String, dynamic> maneuver =
        step['maneuver'] as Map<String, dynamic>;

    // Fallback logic: Try 'instruction', then 'name', then 'type'
    String instructionText = maneuver['instruction']?.toString() ??
        step['name']?.toString() ??
        maneuver['type']?.toString() ??
        "Proceed";

    if (instructionText.isEmpty || instructionText == "null") {
      instructionText = "Walk straight";
    }

    final List loc = maneuver['location'] as List;
    final double lon =
        (loc[0] is int) ? (loc[0] as int).toDouble() : (loc[0] as double);
    final double lat =
        (loc[1] is int) ? (loc[1] as int).toDouble() : (loc[1] as double);

    LatLng stepPos = LatLng(lat, lon);
    double dist = Geolocator.distanceBetween(
        pos.latitude, pos.longitude, stepPos.latitude, stepPos.longitude);

    // Increase threshold slightly for mobile GPS jitter (8-10m is standard)
    if (dist < 10) {
      _speak("Now, $instructionText");
      persistentSteps.removeAt(0);
      HapticFeedback.heavyImpact();
    }

    setState(() {
      persistentInstruction =
          "$instructionText, ${dist.toInt()} meters remaining";
    });
  }

  Future<void> _speak(String text) async =>
      await _tts.speak(text.toLowerCase());

  void _toggleMic() async {
    bool available = await _speech.initialize();
    if (available) {
      _speak("Where to?");
      _speech.listen(onResult: (result) {
        if (result.finalResult) {
          _searchController.text = result.recognizedWords; // Fill text field
          _searchAndRoute(result.recognizedWords);
        }
      });
    }
  }

  Future<void> _searchAndRoute(String query) async {
    if (query.isEmpty) return;
    _speak("Searching $query");
    final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(query)}&format=json&limit=1');

    try {
      final response =
          await http.get(url, headers: {'User-Agent': 'SmartEye_App'});
      final List<dynamic> data = json.decode(response.body) as List<dynamic>;

      if (data.isNotEmpty) {
        final Map<String, dynamic> firstResult =
            data[0] as Map<String, dynamic>;
        final target = LatLng(double.parse(firstResult['lat'].toString()),
            double.parse(firstResult['lon'].toString()));

        Position currentPos = await Geolocator.getCurrentPosition();
        _getRoute(LatLng(currentPos.latitude, currentPos.longitude), target);
      } else {
        _speak("Place not found.");
      }
    } catch (e) {
      _speak("Search failed.");
    }
  }

  Future<void> _getRoute(LatLng start, LatLng end) async {
    final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/foot/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson&steps=true');

    try {
      final response = await http.get(url);
      final Map<String, dynamic> data =
          json.decode(response.body) as Map<String, dynamic>;

      if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
        final List routesList = data['routes'] as List;
        final Map<String, dynamic> route =
            routesList[0] as Map<String, dynamic>;
        final List legs = route['legs'] as List;
        final Map<String, dynamic> firstLeg = legs[0] as Map<String, dynamic>;
        final List stepsRaw = firstLeg['steps'] as List;
        final Map<String, dynamic> geometry =
            route['geometry'] as Map<String, dynamic>;
        final List coordinatesRaw = geometry['coordinates'] as List;

        setState(() {
          persistentSteps = stepsRaw
              .map<Map<String, dynamic>>((s) => s as Map<String, dynamic>)
              .toList();
          persistentRoute = coordinatesRaw.map<LatLng>((c) {
            final List coord = c as List;
            final double lon = coord[0] is int
                ? (coord[0] as int).toDouble()
                : coord[0] as double;
            final double lat = coord[1] is int
                ? (coord[1] as int).toDouble()
                : coord[1] as double;
            return LatLng(lat, lon);
          }).toList();
          _isNavigating = true;
          final Map<String, dynamic> firstStep =
              stepsRaw[0] as Map<String, dynamic>;
          final String initialMsg =
              (firstStep['maneuver'] as Map)['instruction']?.toString() ??
                  "Path found. Walk straight.";

          _speak(initialMsg);
          Navigator.pushNamed(context, "/obj");
        });

        _speak("Path found. Walk straight.");
        _startBackgroundServices();
        _mapController.move(start, 18);
      }
    } catch (e) {
      _speak("Routing error.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Inside your build method, replace the FlutterMap widget with this:

          GestureDetector(
            onDoubleTap: () => _toggleMic(), // Your function
            behavior:
                HitTestBehavior.opaque, // Ensures the detector captures the tap
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: LatLng(18.5204, 73.8567),
                initialZoom: 18,
                // Important: Disable doubleTapZoom if you want your custom
                // action to take priority, otherwise the map might zoom
                // AND open the mic at the same time.
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.doubleTapZoom,
                ),
              ),
              children: [
                // ... your existing tile/polyline layers
              ],
            ),
          ),
          // --- TOP SEARCH BAR PANEL ---
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.cyanAccent, width: 2),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 15),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          hintText: "Type destination...",
                          hintStyle: TextStyle(color: Colors.white54),
                          border: InputBorder.none,
                        ),
                        onSubmitted: (val) => _searchAndRoute(val),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.mic, color: Colors.cyanAccent),
                      onPressed: _toggleMic,
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_rounded,
                          color: Colors.cyanAccent),
                      onPressed: () => _searchAndRoute(_searchController.text),
                    ),
                    const SizedBox(width: 5),
                  ],
                ),
              ),
            ),
          ),

          // Instruction Overlay (Moved down to avoid overlapping search bar)
          if (_isNavigating)
            Positioned(
              top: 100,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.cyanAccent)),
                child: Text(persistentInstruction.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18)),
              ),
            ),

          Positioned(
            bottom: 40,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FloatingActionButton(
                  heroTag: "vol",
                  backgroundColor: Colors.white,
                  onPressed: () => _speak(persistentInstruction),
                  child: const Icon(Icons.volume_up, color: Colors.black),
                ),
                FloatingActionButton(
                  heroTag: "loc",
                  backgroundColor: Colors.cyanAccent,
                  onPressed: () async {
                    Position pos = await Geolocator.getCurrentPosition();
                    _mapController.move(
                        LatLng(pos.latitude, pos.longitude), 18);
                  },
                  child: const Icon(Icons.my_location, color: Colors.black),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _compassStream?.cancel();
    _searchController.dispose();
    super.dispose();
  }
}
