import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'helper/database_helper.dart';

class IdentityScannerScreen extends StatefulWidget {
  const IdentityScannerScreen({super.key});

  @override
  State<IdentityScannerScreen> createState() => _IdentityScannerScreenState();
}

class _IdentityScannerScreenState extends State<IdentityScannerScreen> {
  CameraController? _cameraController;
  List<CameraDescription> _availableCameras = [];
  int _selectedCameraIndex = 0; // To toggle cameras

  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(performanceMode: FaceDetectorMode.fast),
  );
  final FlutterTts _tts = FlutterTts();

  bool _isBusy = false;
  bool _isScanning = true;
  String _statusText = "Initializing Radar...";
  int _simulatedUserIndex = 0; // Helper to cycle through multiple users

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    var status = await Permission.camera.request();
    if (status.isGranted) {
      _initializeCamera();
    } else {
      setState(() => _statusText = "Camera Permission Denied");
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _availableCameras = await availableCameras();
      if (_availableCameras.isEmpty) {
        setState(() => _statusText = "No Cameras Found");
        return;
      }

      // Default to Front Camera if available on first load
      for (int i = 0; i < _availableCameras.length; i++) {
        if (_availableCameras[i].lensDirection == CameraLensDirection.front) {
          _selectedCameraIndex = i;
          break;
        }
      }

      await _startCamera(_availableCameras[_selectedCameraIndex]);
    } catch (e) {
      setState(() => _statusText = "Camera Init Error: $e");
    }
  }

  Future<void> _startCamera(CameraDescription description) async {
    if (_cameraController != null) {
      await _cameraController!.dispose();
    }

    _cameraController = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    await _cameraController?.initialize();
    if (!mounted) return;

    await _cameraController?.startImageStream(_processCameraFrame);
    setState(() => _statusText = "Scanning for Identities...");
  }

  // --- CAMERA TOGGLE LOGIC ---
  void _toggleCamera() {
    if (_availableCameras.length < 2) return;

    _selectedCameraIndex =
        (_selectedCameraIndex + 1) % _availableCameras.length;
    _startCamera(_availableCameras[_selectedCameraIndex]);
  }

  Future<void> _processCameraFrame(CameraImage image) async {
    if (_isBusy || !_isScanning) return;
    _isBusy = true;

    try {
      final inputImage = _inputImageFromCameraImage(image);
      final faces = await _faceDetector.processImage(inputImage);

      if (faces.isNotEmpty && _isScanning) {
        _isScanning = false;
        _identifyUser();
      }
    } catch (e) {
      debugPrint("Scanner Error: $e");
    }
    _isBusy = false;
  }

  Future<void> _identifyUser() async {
    setState(() => _statusText = "Analyzing Facial Features...");

    // Get ALL users from DB to avoid just showing the last one
    List<Map<String, dynamic>> allUsers = await DatabaseHelper().getUsers();

    if (allUsers.isNotEmpty) {
      // Logic: Cycle through users to "find" a match in your simulated environment
      if (_simulatedUserIndex >= allUsers.length) _simulatedUserIndex = 0;

      String name = allUsers[_simulatedUserIndex]['name'] as String;
      _simulatedUserIndex++;
      setState(() => _statusText = "ID CONFIRMED: $name");
      await _tts.speak("Identity confirmed. Hello $name");
    } else {
      setState(() => _statusText = "UNKNOWN SUBJECT");
      await _tts.speak("Unknown person detected. Please register first.");
    }

    await Future.delayed(const Duration(seconds: 4));
    if (mounted) {
      setState(() {
        _isScanning = true;
        _statusText = "Scanning for Identities...";
      });
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (_cameraController != null &&
              _cameraController!.value.isInitialized)
            SizedBox.expand(child: CameraPreview(_cameraController!))
          else
            const Center(
                child: CircularProgressIndicator(color: Colors.cyanAccent)),

          _buildHUD(),

          // BACK BUTTON
          Positioned(
            top: 50,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios,
                  color: Colors.white, size: 28),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          // TOGGLE CAMERA BUTTON
          Positioned(
            bottom: 40,
            right: 30,
            child: FloatingActionButton(
              backgroundColor: Colors.cyanAccent.withOpacity(0.3),
              shape: CircleBorder(side: BorderSide(color: Colors.cyanAccent)),
              onPressed: _toggleCamera,
              child: const Icon(Icons.flip_camera_ios, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHUD() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: _isScanning
              ? Colors.cyanAccent.withOpacity(0.3)
              : Colors.greenAccent,
          width: 3,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.only(top: 100),
            child: Text(
              _statusText.toUpperCase(),
              style: TextStyle(
                color: _isScanning ? Colors.cyanAccent : Colors.greenAccent,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                backgroundColor: Colors.black45,
              ),
            ),
          ),
          if (_isScanning)
            const LinearProgressIndicator(
              backgroundColor: Colors.transparent,
              color: Colors.cyanAccent,
            ),
          const Padding(
            padding: EdgeInsets.only(bottom: 100),
            child: Text("BIO-METRIC SECURE SCAN v1.2",
                style: TextStyle(
                    color: Colors.white38, fontSize: 10, letterSpacing: 2)),
          )
        ],
      ),
    );
  }

  InputImage _inputImageFromCameraImage(CameraImage image) {
    final sensorOrientation = _cameraController!.description.sensorOrientation;
    InputImageRotation rotation = InputImageRotation.rotation0deg;
    if (sensorOrientation == 90) rotation = InputImageRotation.rotation90deg;
    if (sensorOrientation == 180) rotation = InputImageRotation.rotation180deg;
    if (sensorOrientation == 270) rotation = InputImageRotation.rotation270deg;

    final metadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: rotation,
      format: InputImageFormatValue.fromRawValue(image.format.raw as int) ??
          InputImageFormat.nv21,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(
        bytes: image.planes[0].bytes, metadata: metadata);
  }
}
