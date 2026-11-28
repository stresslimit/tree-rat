/// Application-wide constants and configuration values
class AppConstants {
  // Detection Configuration
  static const int frameSkipInterval = 2;
  static const int detectionGridSize = 20;
  static const double minConfidenceThreshold = 0.6;
  static const double defaultConfidence = 0.88;
  
  // Camera Configuration
  static const double defaultZoom = 2.5;
  static const double minZoom = 1.0;
  static const double maxZoom = 8.0;
  static const double minExposure = -4.0;
  static const double maxExposure = 4.0;
  
  // Tail Texture Configuration
  static const double tailWidth = 60.0;
  static const double tailLength = 400.0;
  static const double tailTaperRatio = 0.85;
  static const double tailCurveFactor = 10.0;
  static const double tailSegmentSpacing = 15.0;
  
  // Image Processing
  static const double maxImageWidth = 1920.0;
  static const double maxImageHeight = 1080.0;
  static const int maxFileSizeBytes = 50 * 1024 * 1024; // 50MB
  
  // UI Configuration
  static const double zoomThreshold = 0.1;
  static const double exposureThreshold = 0.1;
  static const double exposureDeltaDivisor = 100.0;
  
  // Detection Parameters
  static const double squirrelColorThreshold = 0.3;
  static const double minAspectRatio = 0.7;
  static const double maxAspectRatio = 2.5;
  
  // Color Ranges for Squirrel Detection
  static const int grayMin = 80;
  static const int grayMax = 160;
  static const int grayTolerance = 30;
  
  static const int brownRedMin = 100;
  static const int brownRedMaxR = 200;
  static const int brownRedMaxG = 150;
  static const int brownRedMaxB = 120;
  static const int brownRedMinG = 60;
  static const int brownRedMinB = 40;
  
  static const int blackThreshold = 70;
  static const int whiteThreshold = 180;
  
  // File Validation
  static const List<String> supportedImageFormats = ['jpg', 'jpeg', 'png', 'heic'];
  static const List<String> supportedVideoFormats = ['mp4', 'mov', 'm4v'];
}
