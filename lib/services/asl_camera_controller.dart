import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:hand_landmarker/hand_landmarker.dart';
import 'package:permission_handler/permission_handler.dart';

import 'app_settings_store.dart';
import 'asl_classifier.dart';
import 'landmark_transform.dart';

class AslCameraController extends ChangeNotifier {
  AslCameraController({
    AppSettingsStore? settings,
    this.onConfirmedTextChanged,
  }) : _settings = settings ?? AppSettingsStore.instance;

  final AppSettingsStore _settings;
  final VoidCallback? onConfirmedTextChanged;
  final ASLClassifier _classifier = ASLClassifier();

  CameraController? cameraController;
  HandLandmarkerPlugin? _handLandmarker;

  String confirmedText = '';
  String previewLetter = '';
  double holdProgress = 0.0;
  String? holdLetter;
  DateTime? holdStartTime;
  bool letterJustConfirmed = false;

  bool isProcessing = false;
  bool isReady = false;
  String? errorMessage;
  int _frameCount = 0;
  String debugConfidence = '';

  static const int frameSkip = 2;
  static const int holdDurationMs = 2000;
  static const double minConfidence = 0.30;

  Future<void> initialize() async {
    try {
      final permission = await Permission.camera.request();
      if (!permission.isGranted) {
        errorMessage = 'Camera permission is required to detect signs.';
        notifyListeners();
        return;
      }

      await _classifier.loadModel();
      if (!_classifier.isLoaded) {
        errorMessage = 'Failed to load ASL model';
        notifyListeners();
        return;
      }

      _handLandmarker = HandLandmarkerPlugin.create(
        numHands: 1,
        minHandDetectionConfidence: 0.5,
        delegate: HandLandmarkerDelegate.cpu,
      );

      await _initCamera();
      isReady = cameraController != null;
      notifyListeners();
    } catch (e) {
      errorMessage = 'Initialization failed: $e';
      notifyListeners();
    }
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final camera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await controller.initialize();
    await controller.startImageStream(_processFrame);
    cameraController = controller;
  }

  void _processFrame(CameraImage image) async {
    if (isProcessing || !isReady) return;

    _frameCount++;
    if (_frameCount % frameSkip != 0) return;

    final landmarker = _handLandmarker;
    final controller = cameraController;
    if (landmarker == null || controller == null) return;

    isProcessing = true;

    try {
      final hands = landmarker.detect(
        image,
        controller.description.sensorOrientation,
      );

      if (hands.isEmpty || hands.first.landmarks.length != 21) {
        letterJustConfirmed = false;
        _resetHoldState(clearPreview: true);
        notifyListeners();
        return;
      }

      final isFront =
          controller.description.lensDirection == CameraLensDirection.front;
      final sensorOrientation = controller.description.sensorOrientation;
      final upright = LandmarkTransform.uprightDimensions(
        image.width,
        image.height,
        sensorOrientation,
      );
      final landmarks = LandmarkTransform.toClassifierSpace(
        landmarks: hands.first.landmarks,
        bufferWidth: image.width,
        bufferHeight: image.height,
        rotationDegrees: sensorOrientation,
        isFrontCamera: isFront,
      );
      final result = _classifier.classify(
        landmarks,
        imageWidth: upright.width,
        imageHeight: upright.height,
      );

      if (result == null) {
        _resetHoldState(clearPreview: true);
        debugConfidence = '';
        notifyListeners();
        return;
      }

      debugConfidence = '${(result.confidence * 100).toStringAsFixed(0)}%';

      if (result.confidence < minConfidence) {
        _resetHoldState(clearPreview: true);
        notifyListeners();
        return;
      }

      if (_settings.autoDetectEnabled) {
        _updateHoldLogic(result.letter);
      } else {
        _resetHoldState();
      }
      previewLetter = result.letter;
      notifyListeners();
    } catch (e) {
      debugPrint('Frame processing error: $e');
    } finally {
      isProcessing = false;
    }
  }

  void _updateHoldLogic(String letter) {
    final now = DateTime.now();

    if (holdLetter != letter) {
      holdLetter = letter;
      holdStartTime = now;
      holdProgress = 0.0;
      letterJustConfirmed = false;
      return;
    }

    if (holdStartTime == null || letterJustConfirmed) return;

    final elapsedMs = now.difference(holdStartTime!).inMilliseconds;
    holdProgress = (elapsedMs / holdDurationMs).clamp(0.0, 1.0);

    if (elapsedMs >= holdDurationMs) {
      confirmedText += letter;
      letterJustConfirmed = true;
      holdProgress = 1.0;
      onConfirmedTextChanged?.call();
      notifyListeners();
    }
  }

  void _resetHoldState({bool clearPreview = false}) {
    holdLetter = null;
    holdStartTime = null;
    holdProgress = 0.0;
    letterJustConfirmed = false;
    if (clearPreview) {
      previewLetter = '';
    }
  }

  void addSpace() {
    if (confirmedText.isEmpty || confirmedText.endsWith(' ')) return;
    confirmedText += ' ';
    _resetHoldState(clearPreview: true);
    onConfirmedTextChanged?.call();
    notifyListeners();
  }

  void deleteLast() {
    if (confirmedText.isEmpty) return;
    confirmedText = confirmedText.substring(0, confirmedText.length - 1);
    _resetHoldState(clearPreview: true);
    onConfirmedTextChanged?.call();
    notifyListeners();
  }

  void clearConfirmedText() {
    confirmedText = '';
    _resetHoldState(clearPreview: true);
    notifyListeners();
  }

  String takeConfirmedPhrase() {
    final phrase = confirmedText.trim();
    confirmedText = '';
    _resetHoldState(clearPreview: true);
    notifyListeners();
    return phrase;
  }

  String get previewHint {
    if (!_settings.autoDetectEnabled) {
      return 'Auto Detect is off. Send phrase when ready.';
    }
    if (!_settings.showConfidenceEnabled || debugConfidence.isEmpty) {
      return 'Hold sign for 2 sec to add';
    }
    return 'Confidence: $debugConfidence';
  }

  @override
  void dispose() {
    cameraController?.stopImageStream().catchError((_) {});
    cameraController?.dispose();
    _handLandmarker?.dispose();
    _classifier.dispose();
    super.dispose();
  }
}
