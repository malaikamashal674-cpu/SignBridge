import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class ClassificationResult {
  final String letter;
  final double confidence;

  const ClassificationResult({required this.letter, required this.confidence});
}

class ASLClassifier {
  Interpreter? _interpreter;
  List<String> _labels = [];
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  Future<void> loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(
        'assets/keypoint_classifier.tflite',
      );

      final labelData = await rootBundle.loadString(
        'assets/keypoint_classifier_label.csv',
      );
      _labels = labelData
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      _isLoaded = true;
    } catch (e) {
      _isLoaded = false;
      debugPrint('Error loading model: $e');
    }
  }

  List<double> preprocessLandmarks(
    List<Map<String, double>> landmarks, {
    required int imageWidth,
    required int imageHeight,
  }) {
    final pixelPoints = <List<int>>[];
    for (final lm in landmarks) {
      final x = (lm['x']! * imageWidth).toInt().clamp(0, imageWidth - 1);
      final y = (lm['y']! * imageHeight).toInt().clamp(0, imageHeight - 1);
      pixelPoints.add([x, y]);
    }

    final baseX = pixelPoints[0][0];
    final baseY = pixelPoints[0][1];

    final flat = <double>[];
    for (final point in pixelPoints) {
      flat.add((point[0] - baseX).toDouble());
      flat.add((point[1] - baseY).toDouble());
    }

    final maxVal = flat.map((v) => v.abs()).reduce(max);
    if (maxVal == 0) return flat;

    return flat.map((v) => v / maxVal).toList();
  }

  ClassificationResult? classify(
    List<Map<String, double>> landmarks, {
    required int imageWidth,
    required int imageHeight,
  }) {
    if (!_isLoaded || _interpreter == null) return null;

    final input = preprocessLandmarks(
      landmarks,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
    );

    final inputTensor = [input];
    final outputTensor = List.filled(1 * 26, 0.0).reshape([1, 26]);

    _interpreter!.run(inputTensor, outputTensor);

    final scores = List<double>.from(outputTensor[0]);
    var maxIndex = 0;
    var maxScore = scores[0];
    for (var i = 1; i < scores.length; i++) {
      if (scores[i] > maxScore) {
        maxScore = scores[i];
        maxIndex = i;
      }
    }

    final letter =
        _labels.length > maxIndex ? _labels[maxIndex] : maxIndex.toString();
    return ClassificationResult(letter: letter, confidence: maxScore);
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isLoaded = false;
  }
}
