import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';
import '../utils/colors.dart';
import 'package:ultralytics_yolo/widgets/yolo_controller.dart';

class Objdetect extends StatefulWidget {
  const Objdetect({super.key, required this.title});
  final String title;

  @override
  State<Objdetect> createState() => _HomePageState();
}

class _HomePageState extends State<Objdetect> {
  final YOLOViewController _controller = YOLOViewController();
  final FlutterTts _flutterTts = FlutterTts();

  double _confidence = 0.5;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _initTTS();
  }

  void _initTTS() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
  }

  /// This version uses dynamic with safe casting to prevent "Undefined Class" errors
  void _processResults(List<dynamic> results) async {
    if (results.isEmpty || _isSpeaking) return;

    try {
      // 1. Treat the first result as a dynamic object
      final dynamic detection = results.first;

      // 2. Access the box property as dynamic first to satisfy the linter
      final dynamic box = detection.box;

      // 3. Explicitly cast each coordinate to double using 'as double'
      // This solves the "A value of type dynamic can't be assigned to double" error
      final double left = (box.left as num).toDouble();
      final double right = (box.right as num).toDouble();
      final double top = (box.top as num).toDouble();
      final double bottom = (box.bottom as num).toDouble();

      final String label = detection.label.toString();

      // --- Spatial Calculations ---
      double centerX = (left + right) / 2;
      String side = "in center";
      if (centerX < 0.35) side = "on your left";
      if (centerX > 0.65) side = "on your right";

      // --- Distance Approximation ---
      double height = bottom - top;
      String distance = "3 meters";
      if (height > 0.7) {
        distance = "half meter";
      } else if (height > 0.4) {
        distance = "2 meters";
      }

      // Format: "Chair on your left 2 meters"
      _speak("$label $side $distance");
    } catch (e) {
      // If the package uses 'rect' instead of 'box', this catch will help you debug
      debugPrint("Smart Eye Detection Error: $e");
    }
  }

  Future<void> _speak(String text) async {
    setState(() => _isSpeaking = true);
    await _flutterTts.speak(text);
    // 3 second delay for Smart Eye users to process information
    await Future.delayed(const Duration(seconds: 3));
    if (mounted) {
      setState(() => _isSpeaking = false);
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0.0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(widget.title, style: const TextStyle(color: Colors.white)),
      ),
      body: YOLOView(
        modelPath: 'assets/yolo11m-sidewalk_float16.tflite',
        task: YOLOTask.detect,
        controller: _controller,
        onResult: (results) => _processResults(results),
      ),
      bottomSheet: BottomSheet(
        onClosing: () {},
        backgroundColor: AppColor.deepNavyBlue,
        builder: (_) => Container(
          padding: const EdgeInsets.all(12.0),
          height: 180,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Confidence',
                      style: TextStyle(color: Colors.white)),
                  Text(_confidence.toStringAsFixed(2),
                      style: TextStyle(color: AppColor.primaryBlueAccent)),
                ],
              ),
              Slider(
                value: _confidence,
                onChanged: (val) {
                  _controller.setConfidenceThreshold(val);
                  setState(() => _confidence = val);
                },
              ),
              ElevatedButton.icon(
                onPressed: () => _controller.switchCamera(),
                icon: const Icon(Icons.cameraswitch),
                label: const Text("Switch Camera"),
              )
            ],
          ),
        ),
      ),
    );
  }
}
