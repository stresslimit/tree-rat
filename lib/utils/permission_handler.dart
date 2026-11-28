import 'package:permission_handler/permission_handler.dart';
import 'app_logger.dart';

/// Result of permission request
class PermissionResult {
  final bool isGranted;
  final bool isPermanentlyDenied;
  final String? message;

  const PermissionResult({
    required this.isGranted,
    this.isPermanentlyDenied = false,
    this.message,
  });
}

/// Utility class for handling app permissions
class AppPermissionHandler {
  /// Requests camera permission
  static Future<PermissionResult> requestCameraPermission() async {
    try {
      final status = await Permission.camera.request();

      if (status.isGranted) {
        AppLogger.info('Camera permission granted');
        return const PermissionResult(isGranted: true);
      } else if (status.isPermanentlyDenied) {
        AppLogger.warning('Camera permission permanently denied');
        return const PermissionResult(
          isGranted: false,
          isPermanentlyDenied: true,
          message: 'Camera access permanently denied. Please enable in Settings.',
        );
      } else {
        AppLogger.warning('Camera permission denied');
        return const PermissionResult(
          isGranted: false,
          message: 'Camera access is required to detect squirrels',
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error requesting camera permission', e, stackTrace);
      return const PermissionResult(
        isGranted: false,
        message: 'Unable to request camera permission',
      );
    }
  }

  /// Checks if camera permission is granted
  static Future<bool> hasCameraPermission() async {
    try {
      return await Permission.camera.isGranted;
    } catch (e, stackTrace) {
      AppLogger.error('Error checking camera permission', e, stackTrace);
      return false;
    }
  }

  /// Requests photo library permission
  static Future<PermissionResult> requestPhotoLibraryPermission() async {
    try {
      final status = await Permission.photos.request();

      if (status.isGranted || status.isLimited) {
        AppLogger.info('Photo library permission granted');
        return const PermissionResult(isGranted: true);
      } else if (status.isPermanentlyDenied) {
        AppLogger.warning('Photo library permission permanently denied');
        return const PermissionResult(
          isGranted: false,
          isPermanentlyDenied: true,
          message: 'Photo library access permanently denied. Please enable in Settings.',
        );
      } else {
        AppLogger.warning('Photo library permission denied');
        return const PermissionResult(
          isGranted: false,
          message: 'Photo library access is required to pick images',
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error requesting photo library permission', e, stackTrace);
      return const PermissionResult(
        isGranted: false,
        message: 'Unable to request photo library permission',
      );
    }
  }

  /// Opens app settings
  static Future<bool> openSettings() async {
    try {
      return await openAppSettings();
    } catch (e, stackTrace) {
      AppLogger.error('Error opening app settings', e, stackTrace);
      return false;
    }
  }
}
