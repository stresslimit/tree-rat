import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../config/app_constants.dart';
import 'app_logger.dart';

/// Utility class for generating texture assets
class TextureGenerator {
  /// Generates a realistic hairless rat tail texture
  /// 
  /// Returns a [ui.Image] that can be drawn on a canvas.
  /// The texture features:
  /// - Tapered shape (thick at base, thin at tip)
  /// - Slight S-curve for realism
  /// - Segmentation rings (visible vertebrae)
  /// - Shadow effects for depth
  static Future<ui.Image?> generateRatTailTexture() async {
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      
      const tailWidth = AppConstants.tailWidth;
      const tailLength = AppConstants.tailLength;
      
      // Base flesh color (pinkish-gray, like real hairless rat)
      final basePaint = Paint()
        ..color = const Color(0xFFE8B4B8)
        ..style = PaintingStyle.fill;
      
      // Draw tapered tail shape
      final tailPath = Path();
      tailPath.moveTo(tailWidth / 2, 0);
      
      // Forward pass - left side of tail
      for (double i = 0; i <= tailLength; i += 2) {
        final progress = i / tailLength;
        final width = tailWidth * (1 - progress * AppConstants.tailTaperRatio);
        final curve = AppConstants.tailCurveFactor * math.sin(progress * math.pi);
        
        if (i == 0) {
          tailPath.lineTo(-width / 2 + curve, i);
        } else {
          tailPath.lineTo(-width / 2 + curve, i);
        }
      }
      
      // Backward pass - right side of tail
      for (double i = tailLength; i >= 0; i -= 2) {
        final progress = i / tailLength;
        final width = tailWidth * (1 - progress * AppConstants.tailTaperRatio);
        final curve = AppConstants.tailCurveFactor * math.sin(progress * math.pi);
        tailPath.lineTo(width / 2 + curve, i);
      }
      
      tailPath.close();
      canvas.drawPath(tailPath, basePaint);
      
      // Add segmentation rings (rat tails have visible segments)
      final ringPaint = Paint()
        ..color = const Color(0xFFD09098)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      
      for (double i = 20; i < tailLength; i += AppConstants.tailSegmentSpacing) {
        final progress = i / tailLength;
        final width = tailWidth * (1 - progress * AppConstants.tailTaperRatio);
        final curve = AppConstants.tailCurveFactor * math.sin(progress * math.pi);
        
        canvas.drawLine(
          Offset(-width / 2 + curve + tailWidth / 2, i),
          Offset(width / 2 + curve + tailWidth / 2, i),
          ringPaint,
        );
      }
      
      final picture = recorder.endRecording();
      return await picture.toImage(100, 400);
    } catch (e, stackTrace) {
      AppLogger.error('Failed to generate rat tail texture', e, stackTrace);
      return null;
    }
  }
}
