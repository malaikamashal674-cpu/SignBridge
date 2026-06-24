import 'package:hand_landmarker/hand_landmarker.dart';

class LandmarkTransform {
  static List<Map<String, double>> toClassifierSpace({
    required List<Landmark> landmarks,
    required int bufferWidth,
    required int bufferHeight,
    required int rotationDegrees,
    required bool isFrontCamera,
  }) {
    final upright = uprightDimensions(
      bufferWidth,
      bufferHeight,
      rotationDegrees,
    );

    return landmarks.map((lm) {
      var px = lm.x * bufferWidth;
      var py = lm.y * bufferHeight;

      final rotated = _rotateClockwise(
        px,
        py,
        bufferWidth,
        bufferHeight,
        rotationDegrees,
      );
      px = rotated.dx;
      py = rotated.dy;

      if (isFrontCamera) {
        px = upright.width - px;
      }

      return {
        'x': px / upright.width,
        'y': py / upright.height,
      };
    }).toList(growable: false);
  }

  static ({int width, int height}) uprightDimensions(
    int bufferWidth,
    int bufferHeight,
    int rotationDegrees,
  ) {
    if (rotationDegrees == 90 || rotationDegrees == 270) {
      return (width: bufferHeight, height: bufferWidth);
    }
    return (width: bufferWidth, height: bufferHeight);
  }

  static ({double dx, double dy}) _rotateClockwise(
    double x,
    double y,
    int width,
    int height,
    int degrees,
  ) {
    switch (degrees % 360) {
      case 90:
        return (dx: y, dy: width - x);
      case 180:
        return (dx: width - x, dy: height - y);
      case 270:
        return (dx: height - y, dy: x);
      default:
        return (dx: x, dy: y);
    }
  }
}
