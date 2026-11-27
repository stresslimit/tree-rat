import 'dart:ui';

class DetectionResult {
  final Rect boundingBox;
  final double confidence;
  final String label;
  final Rect? tailSegment;

  DetectionResult({
    required this.boundingBox,
    required this.confidence,
    required this.label,
    this.tailSegment,
  });
}
