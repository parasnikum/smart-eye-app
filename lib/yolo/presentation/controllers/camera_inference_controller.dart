// Ultralytics 🚀 AGPL-3.0 License - https://ultralytics.com/license

import 'package:flutter/material.dart';
import 'package:ultralytics_yolo/models/yolo_result.dart';
import 'package:ultralytics_yolo/widgets/yolo_controller.dart';
import 'package:ultralytics_yolo/utils/error_handler.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:ultralytics_yolo/yolo_view.dart';
import '../../models/models.dart';
import '../../services/model_manager.dart';

class CameraInferenceController extends ChangeNotifier {
  // Detection state
  int _detectionCount = 0;
  double _currentFps = 0.0;
  int _frameCount = 0;
  DateTime _lastFpsUpdate = DateTime.now();

  // Threshold state
  double _confidenceThreshold = 0.5;
  double _iouThreshold = 0.45;
  int _numItemsThreshold = 30;
  SliderType _activeSlider = SliderType.none;

  // Model state
  ModelType _selectedModel = ModelType.detect;
  bool _isModelLoading = false;
  String? _modelPath;
  String _loadingMessage = '';
  double _downloadProgress = 0.0;

  // Camera state
  double _currentZoomLevel = 1.0;
  LensFacing _lensFacing = LensFacing.back;
  bool _isFrontCamera = false;

  // Controllers
  final _yoloController = YOLOViewController();
  late final ModelManager _modelManager;
  final FlutterTts _flutterTts = FlutterTts();

  // TTS & Distance Estimation State
  String _lastSpokenObject = '';
  DateTime _lastSpokenTime = DateTime.fromMillisecondsSinceEpoch(0);

  // Focal length constant for distance estimation (tune this if distance is inaccurate)
  final double _focalLength = 600.0;

  // Real-world heights in meters for common objects
  final Map<String, double> _realObjectHeights = {
    'person': 1.7,
    'chair': 1.0,
    'bottle': 0.25,
    'cell phone': 0.15,
    'cup': 0.12,
    'laptop': 0.25,
    'default': 1.0,
  };

  // Performance optimization
  bool _isDisposed = false;
  Future<void>? _loadingFuture;

  // Getters
  int get detectionCount => _detectionCount;
  double get currentFps => _currentFps;
  double get confidenceThreshold => _confidenceThreshold;
  double get iouThreshold => _iouThreshold;
  int get numItemsThreshold => _numItemsThreshold;
  SliderType get activeSlider => _activeSlider;
  ModelType get selectedModel => _selectedModel;
  bool get isModelLoading => _isModelLoading;
  String? get modelPath => _modelPath;
  String get loadingMessage => _loadingMessage;
  double get downloadProgress => _downloadProgress;
  double get currentZoomLevel => _currentZoomLevel;
  bool get isFrontCamera => _isFrontCamera;
  LensFacing get lensFacing => _lensFacing;
  YOLOViewController get yoloController => _yoloController;

  CameraInferenceController() {
    _isFrontCamera = _lensFacing == LensFacing.front;

    _modelManager = ModelManager(
      onDownloadProgress: (progress) {
        _downloadProgress = progress;
        notifyListeners();
      },
      onStatusUpdate: (message) {
        _loadingMessage = message;
        notifyListeners();
      },
    );
  }

  /// Initialize the controller
  Future<void> initialize() async {
    await _loadModelForPlatform();
    _yoloController.setThresholds(
      confidenceThreshold: _confidenceThreshold,
      iouThreshold: _iouThreshold,
      numItemsThreshold: _numItemsThreshold,
    );

    // Configure TTS to speak clearly and loudly
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setPitch(1.0);
  }

  bool _isSpeaking = false; // Prevents overlapping
  double _lastSpokenDistance = 0.0;
  String _lastSpokenSide = "";

  /// Handle detection results, calculate distance/position, and trigger TTS
  void onDetectionResults(List<YOLOResult> results) {
    if (_isDisposed) return;

    // --- FPS Calculation (Keep this) ---
    _frameCount++;
    final now = DateTime.now();
    final elapsed = now.difference(_lastFpsUpdate).inMilliseconds;
    if (elapsed >= 1000) {
      _currentFps = _frameCount * 1000 / elapsed;
      _frameCount = 0;
      _lastFpsUpdate = now;
    }

    // --- SMART TTS LOGIC ---
    if (results.isNotEmpty && !_isSpeaking) {
      final bestDetection = results.reduce(
        (curr, next) => curr.confidence > next.confidence ? curr : next,
      );

      // Filter: Only care if confidence is high (> 65%)
      if (bestDetection.confidence < 0.65) return;

      final String detectedClass = bestDetection.className;
      final Rect box = bestDetection.boundingBox;

      // 1. Distance Calculation (Rounded to nearest 0.5 for stability)
      double realHeight = _realObjectHeights[detectedClass.toLowerCase()] ??
          _realObjectHeights['default']!;
      double pixelHeight = box.height < 1.0 ? box.height * 720 : box.height;
      double distance =
          (realHeight * _focalLength) / (pixelHeight > 0 ? pixelHeight : 1);
      double roundedDist =
          (distance * 2).round() / 2; // Rounds to 0.5, 1.0, 1.5...

      final double centerX = box.left + (box.width / 2);
      double normX = box.height < 1.0 ? centerX : centerX / 640;

      String side = "straight";
      if (normX < 0.35)
        side = "left";
      else if (normX > 0.65) side = "right";

      bool isNewObject = detectedClass != _lastSpokenObject;
      bool movedSignificantly =
          (roundedDist - _lastSpokenDistance).abs() >= 0.5;
      bool sideChanged = side != _lastSpokenSide;

      final timeSinceLastSpoken =
          now.difference(_lastSpokenTime).inMilliseconds;

      if (isNewObject ||
          movedSignificantly ||
          sideChanged ||
          timeSinceLastSpoken > 5000) {
        String speechText =
            "$detectedClass, ${roundedDist.toStringAsFixed(1)} meters, $side";

        _lastSpokenObject = detectedClass;
        _lastSpokenDistance = roundedDist;
        _lastSpokenSide = side;
        _lastSpokenTime = now;

        _protectedSpeak(speechText);
      }
    }
  }

  /// Helper to ensure TTS finishes before starting next
  Future<void> _protectedSpeak(String text) async {
    _isSpeaking = true;
    try {
      await _flutterTts.stop(); // Clear any existing buffer
      await _flutterTts.speak(text);

      // Calculate approximate duration of speech based on length
      // 150ms per character is a safe buffer for 0.5 speech rate
      int durationMs = (text.length * 150);
      await Future.delayed(Duration(milliseconds: durationMs));
    } finally {
      _isSpeaking = false;
    }
  }

  /// Handle performance metrics
  void onPerformanceMetrics(double fps) {
    if (_isDisposed) return;

    if ((_currentFps - fps).abs() > 0.1) {
      _currentFps = fps;
      notifyListeners();
    }
  }

  void onZoomChanged(double zoomLevel) {
    if (_isDisposed) return;

    if ((_currentZoomLevel - zoomLevel).abs() > 0.01) {
      _currentZoomLevel = zoomLevel;
      notifyListeners();
    }
  }

  void toggleSlider(SliderType type) {
    if (_isDisposed) return;

    if (_activeSlider != type) {
      _activeSlider = _activeSlider == type ? SliderType.none : type;
      notifyListeners();
    }
  }

  void updateSliderValue(double value) {
    if (_isDisposed) return;

    bool changed = false;
    switch (_activeSlider) {
      case SliderType.numItems:
        final newValue = value.toInt();
        if (_numItemsThreshold != newValue) {
          _numItemsThreshold = newValue;
          _yoloController.setNumItemsThreshold(_numItemsThreshold);
          changed = true;
        }
        break;
      case SliderType.confidence:
        if ((_confidenceThreshold - value).abs() > 0.01) {
          _confidenceThreshold = value;
          _yoloController.setConfidenceThreshold(value);
          changed = true;
        }
        break;
      case SliderType.iou:
        if ((_iouThreshold - value).abs() > 0.01) {
          _iouThreshold = value;
          _yoloController.setIoUThreshold(value);
          changed = true;
        }
        break;
      default:
        break;
    }

    if (changed) {
      notifyListeners();
    }
  }

  void setZoomLevel(double zoomLevel) {
    if (_isDisposed) return;

    if ((_currentZoomLevel - zoomLevel).abs() > 0.01) {
      _currentZoomLevel = zoomLevel;
      _yoloController.setZoomLevel(zoomLevel);
      notifyListeners();
    }
  }

  void flipCamera() {
    if (_isDisposed) return;

    _isFrontCamera = !_isFrontCamera;
    _lensFacing = _isFrontCamera ? LensFacing.front : LensFacing.back;
    if (_isFrontCamera) _currentZoomLevel = 1.0;
    _yoloController.switchCamera();
    notifyListeners();
  }

  void setLensFacing(LensFacing facing) {
    if (_isDisposed) return;

    if (_lensFacing != facing) {
      _lensFacing = facing;
      _isFrontCamera = facing == LensFacing.front;

      _yoloController.switchCamera();

      if (_isFrontCamera) {
        _currentZoomLevel = 1.0;
      }

      notifyListeners();
    }
  }

  void changeModel(ModelType model) {
    if (_isDisposed) return;

    if (!_isModelLoading && model != _selectedModel) {
      _selectedModel = model;
      _loadModelForPlatform();
    }
  }

  Future<void> _loadModelForPlatform() async {
    if (_isDisposed) return;

    if (_loadingFuture != null) {
      await _loadingFuture;
      return;
    }

    _loadingFuture = _performModelLoading();
    try {
      await _loadingFuture;
    } finally {
      _loadingFuture = null;
    }
  }

  Future<void> _performModelLoading() async {
    if (_isDisposed) return;

    _isModelLoading = true;
    _loadingMessage = 'Loading ${_selectedModel.modelName} model...';
    _downloadProgress = 0.0;
    _detectionCount = 0;
    _currentFps = 0.0;
    notifyListeners();

    try {
      final modelPath = await _modelManager.getModelPath(_selectedModel);

      if (_isDisposed) return;

      _modelPath = modelPath;
      _isModelLoading = false;
      _loadingMessage = '';
      _downloadProgress = 0.0;
      notifyListeners();

      if (modelPath == null) {
        throw Exception('Failed to load ${_selectedModel.modelName} model');
      }
    } catch (e) {
      if (_isDisposed) return;

      final error = YOLOErrorHandler.handleError(
        e,
        'Failed to load model ${_selectedModel.modelName} for task ${_selectedModel.task.name}',
      );

      _isModelLoading = false;
      _loadingMessage = 'Failed to load model: ${error.message}';
      _downloadProgress = 0.0;
      notifyListeners();
      rethrow;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _flutterTts.stop();
    super.dispose();
  }
}
