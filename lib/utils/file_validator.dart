import 'dart:io';
import '../config/app_constants.dart';
import 'app_logger.dart';

/// Result of file validation
class ValidationResult {
  final bool isValid;
  final String? errorMessage;

  const ValidationResult.valid() : isValid = true, errorMessage = null;
  const ValidationResult.invalid(this.errorMessage) : isValid = false;
}

/// Utility class for validating file inputs
class FileValidator {
  /// Validates an image file for size and format
  static Future<ValidationResult> validateImage(File file) async {
    try {
      // Check if file exists
      if (!await file.exists()) {
        return const ValidationResult.invalid('File does not exist');
      }

      // Check file size
      final fileSize = await file.length();
      if (fileSize > AppConstants.maxFileSizeBytes) {
        final sizeMB = (AppConstants.maxFileSizeBytes / (1024 * 1024)).round();
        return ValidationResult.invalid('Image too large (max $sizeMB MB)');
      }

      if (fileSize == 0) {
        return const ValidationResult.invalid('File is empty');
      }

      // Check file extension
      final extension = file.path.split('.').last.toLowerCase();
      if (!AppConstants.supportedImageFormats.contains(extension)) {
        return ValidationResult.invalid(
          'Unsupported format. Supported: ${AppConstants.supportedImageFormats.join(", ")}'
        );
      }

      return const ValidationResult.valid();
    } catch (e, stackTrace) {
      AppLogger.error('Error validating image file', e, stackTrace);
      return const ValidationResult.invalid('Unable to validate file');
    }
  }

  /// Validates a video file for size and format
  static Future<ValidationResult> validateVideo(File file) async {
    try {
      // Check if file exists
      if (!await file.exists()) {
        return const ValidationResult.invalid('File does not exist');
      }

      // Check file size
      final fileSize = await file.length();
      if (fileSize > AppConstants.maxFileSizeBytes * 2) { // Allow larger videos
        final sizeMB = ((AppConstants.maxFileSizeBytes * 2) / (1024 * 1024)).round();
        return ValidationResult.invalid('Video too large (max $sizeMB MB)');
      }

      if (fileSize == 0) {
        return const ValidationResult.invalid('File is empty');
      }

      // Check file extension
      final extension = file.path.split('.').last.toLowerCase();
      if (!AppConstants.supportedVideoFormats.contains(extension)) {
        return ValidationResult.invalid(
          'Unsupported format. Supported: ${AppConstants.supportedVideoFormats.join(", ")}'
        );
      }

      return const ValidationResult.valid();
    } catch (e, stackTrace) {
      AppLogger.error('Error validating video file', e, stackTrace);
      return const ValidationResult.invalid('Unable to validate file');
    }
  }
}
