import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

class CurrencyScanner extends StatefulWidget {
  @override
  _CurrencyScannerState createState() => _CurrencyScannerState();
}

class _CurrencyScannerState extends State<CurrencyScanner> {
  CameraController? _cameraController;
  Interpreter? _interpreter;
  List<String>? _labels;
  final FlutterTts _tts = FlutterTts();

  bool _isProcessing = false;
  String _currentResult = "Scanning...";
  String _lastSpoken = "";
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _initializeAll();
  }

  Future<void> _initializeAll() async {
    await _initTts();
    await _loadModel();
    await _initCamera();
    _startAutoDetection();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.5);
    await _tts.speak("Currency mode active. Point camera at a note.");
  }

  Future<void> _loadModel() async {
    try {
      // Initialize the Interpreter from tflite_flutter 0.12.1
      _interpreter =
          await Interpreter.fromAsset('assets/currency_model.tflite');

      final labelsData = await rootBundle.loadString('assets/labels.txt');
      setState(() {
        _labels =
            labelsData.split('\n').where((s) => s.trim().isNotEmpty).toList();
      });
      print("Model and Labels loaded successfully.");
    } catch (e) {
      print("Error loading model: $e");
      _speak("Failed to load detection model.");
    }
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    _cameraController = CameraController(
      cameras[0],
      ResolutionPreset.medium,
      enableAudio: false,
    );

    try {
      await _cameraController!.initialize();
      if (mounted) setState(() {});
    } catch (e) {
      _speak("Camera initialization failed.");
    }
  }

  void _startAutoDetection() {
    // Process a frame every 2 seconds to keep the UI smooth
    _timer = Timer.periodic(const Duration(milliseconds: 2000), (timer) {
      if (_cameraController != null &&
          _cameraController!.value.isInitialized &&
          !_isProcessing) {
        _runInference();
      }
    });
  }

  Future<void> _runInference() async {
    if (_interpreter == null || _labels == null) return;

    setState(() => _isProcessing = true);
    HapticFeedback.selectionClick();

    try {
      final XFile imageFile = await _cameraController!.takePicture();
      final bytes = await imageFile.readAsBytes();
      final img.Image? oriImage = img.decodeImage(bytes);

      if (oriImage != null) {
        // 1. Resize to 224x224 (Standard for MobileNet/Currency models)
        img.Image resizedImage =
            img.copyResize(oriImage, width: 224, height: 224);

        // 2. Build 4D Input: [1, 224, 224, 3]
        var input = _preprocessImage(resizedImage);

        // 3. Build 2D Output: [1, labelsCount]
        // Manual "reshape" using nested lists
        var output = [List<double>.filled(_labels!.length, 0.0)];

        // 4. Run Inference
        _interpreter!.run(input, output);

        // 5. Parse Results
        List<double> probabilities = output[0];
        double maxProb = -1.0;
        int bestIndex = -1;

        for (int i = 0; i < probabilities.length; i++) {
          if (probabilities[i] > maxProb) {
            maxProb = probabilities[i];
            bestIndex = i;
          }
        }

        // 6. Handle Detection (Threshold 0.7 for balance)
        if (maxProb > 0.7 && bestIndex != -1) {
          String result = _labels![bestIndex];
          setState(() => _currentResult = result);

          if (result != _lastSpoken) {
            _speak(result);
            _lastSpoken = result;
            HapticFeedback.heavyImpact(); // Distinct vibe for found note
          }
        } else {
          setState(() => _currentResult = "Scanning...");
        }
      }
    } catch (e) {
      print("Inference Error: $e");
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  // Prepares the image as a nested list structure: [1, 224, 224, 3]
  List<List<List<List<double>>>> _preprocessImage(img.Image image) {
    var buffer = List.generate(
        224,
        (y) => List.generate(224, (x) {
              var pixel = image.getPixel(x, y);
              // Normalize 0-255 to 0.0-1.0
              return [
                pixel.r / 255.0,
                pixel.g / 255.0,
                pixel.b / 255.0,
              ];
            }));
    return [buffer];
  }

  Future<void> _speak(String text) async {
    await _tts.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(
          backgroundColor: Colors.black,
          body: Center(
              child: CircularProgressIndicator(color: Colors.cyanAccent)));
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera Background
          Positioned.fill(child: CameraPreview(_cameraController!)),

          // Accessibility Touch Layer
          GestureDetector(
            onTap: () => _speak("Last detected: $_lastSpoken"),
            child: Container(color: Colors.transparent),
          ),

          // Top Label
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.all(20),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.cyanAccent)),
                child: const Text("CURRENCY SCANNER",
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5)),
              ),
            ),
          ),

          // Bottom Results Panel
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.9),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(30)),
                border: const Border(
                    top: BorderSide(color: Colors.cyanAccent, width: 3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _currentResult.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    "HOLD NOTE STEADY",
                    style: TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 14,
                        letterSpacing: 2),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cameraController?.dispose();
    _interpreter?.close();
    super.dispose();
  }
}
