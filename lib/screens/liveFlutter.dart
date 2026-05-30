import 'package:flutter/material.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';

class CameraDetectionScreen extends StatefulWidget {
  const CameraDetectionScreen({super.key});

  @override
  State<CameraDetectionScreen> createState() => _CameraDetectionScreenState();
}

class _CameraDetectionScreenState extends State<CameraDetectionScreen> {
  List<YOLOResult> currentResults = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Ensure the background is black so the camera feed is clear
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // The Official YOLOView
          YOLOView(
            modelPath:
                'assets/yolo11m-sidewalk_float16.tflite', // Native path: android/app/src/main/assets/
            task: YOLOTask.detect,
            // 2026 Update: Native overlays are now the default.
            // Setting this to false allows you to draw your own UI.
            showOverlays: true,
            onResult: (results) {
              if (mounted) {
                setState(() {
                  currentResults = results;
                });
              }
            },
          ),

          // Detection Counter UI
          Positioned(
            top: 60,
            left: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: currentResults.isNotEmpty
                      ? Colors.greenAccent
                      : Colors.redAccent,
                  width: 2,
                ),
              ),
              child: Text(
                'Detections: ${currentResults.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // Debugging Info
          if (currentResults.isEmpty)
            const Center(
              child: Text(
                "Model loaded. No objects in view.\nTry pointing at a person or phone.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
            ),
        ],
      ),
    );
  }
}
