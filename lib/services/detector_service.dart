import 'dart:ui';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import '../models/detection_result.dart';
import '../config/app_constants.dart';
import '../utils/app_logger.dart';

class DetectorService {
  bool _isInitialized = false;
  int _frameCount = 0;
  List<Rect> _previousDetections = [];
  
  // Reusable buffer for image conversion (memory optimization)
  Uint8List? _conversionBuffer;
  
  Future<void> initialize() async {
    try {
      _isInitialized = true;
      AppLogger.info('Detector service initialized');
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize detector service', e, stackTrace);
      rethrow;
    }
  }

  Future<List<DetectionResult>> detectSquirrels(CameraImage image) async {
    if (!_isInitialized) {
      return [];
    }

    _frameCount++;
    
    // Skip frames for performance - maintains smooth 30fps
    if (_frameCount % AppConstants.frameSkipInterval != 0) {
      // Return previous detections for smooth tracking (optimization)
      if (_previousDetections.isEmpty) return [];
      
      return _previousDetections.map((box) => DetectionResult(
        boundingBox: box,
        confidence: AppConstants.defaultConfidence,
        label: 'squirrel',
        tailSegment: _estimateTailSegment(box),
      )).toList();
    }

    try {
      final detections = await _analyzeImageForSquirrels(image);
      
      if (detections.isNotEmpty) {
        _previousDetections = detections.map((d) => d.boundingBox).toList();
      }
      
      return detections;
    } catch (e, stackTrace) {
      AppLogger.error('Error detecting squirrels', e, stackTrace);
      return [];
    }
  }

  Future<List<DetectionResult>> _analyzeImageForSquirrels(CameraImage image) async {
    try {
      // Convert YUV camera image to RGB for analysis
      final img.Image? rgbImage = _convertYUV420ToImage(image);
      if (rgbImage == null) return [];

      final detections = <DetectionResult>[];
      
      // Analyze image for squirrel-like features
      final squirrelRegions = _findSquirrelColorRegions(rgbImage);
      
      for (final region in squirrelRegions) {
        // Verify region has squirrel-like shape
        if (_isSquirrelShape(region, rgbImage)) {
          final boundingBox = _regionToNormalizedRect(
            region,
            rgbImage.width,
            rgbImage.height,
          );
          final tailSegment = _estimateTailSegment(boundingBox);
          
          detections.add(DetectionResult(
            boundingBox: boundingBox,
            confidence: AppConstants.defaultConfidence,
            label: 'squirrel',
            tailSegment: tailSegment,
          ));
        }
      }
      
      return detections;
    } catch (e, stackTrace) {
      AppLogger.error('Error analyzing image', e, stackTrace);
      return [];
    }
  }

  img.Image? _convertYUV420ToImage(CameraImage image) {
    try {
      // Fast YUV420 to RGB conversion with buffer reuse
      final int width = image.width;
      final int height = image.height;
      
      // Downsample for performance (process at half resolution)
      final int targetWidth = width ~/ 2;
      final int targetHeight = height ~/ 2;
      final int bufferSize = targetWidth * targetHeight * 4; // RGBA
      
      // Reuse buffer to reduce GC pressure
      _conversionBuffer ??= Uint8List(bufferSize);
      
      // Ensure buffer is correct size
      if (_conversionBuffer!.length != bufferSize) {
        _conversionBuffer = Uint8List(bufferSize);
      }
      
      final Uint8List yPlane = image.planes[0].bytes;
      final int yRowStride = image.planes[0].bytesPerRow;
      
      // Direct byte manipulation for speed
      int bufferIndex = 0;
      for (int y = 0; y < targetHeight; y++) {
        final int yOffset = (y * 2) * yRowStride;
        for (int x = 0; x < targetWidth; x++) {
          final int yValue = yPlane[yOffset + (x * 2)];
          
          // Simple grayscale (Y channel only) for speed
          _conversionBuffer![bufferIndex++] = yValue; // R
          _conversionBuffer![bufferIndex++] = yValue; // G
          _conversionBuffer![bufferIndex++] = yValue; // B
          _conversionBuffer![bufferIndex++] = 255;    // A
        }
      }
      
      return img.Image.fromBytes(
        width: targetWidth,
        height: targetHeight,
        bytes: _conversionBuffer!.buffer,
        numChannels: 4,
      );
    } catch (e, stackTrace) {
      AppLogger.error('Error converting camera image', e, stackTrace);
      return null;
    }
  }

  List<Rect> _findSquirrelColorRegions(img.Image image) {
    final regions = <Rect>[];
    
    // Scan image in grid pattern for performance
    final int stepX = image.width ~/ AppConstants.detectionGridSize;
    final int stepY = image.height ~/ AppConstants.detectionGridSize;
    
    for (int gy = 0; gy < AppConstants.detectionGridSize - 3; gy++) {
      for (int gx = 0; gx < AppConstants.detectionGridSize - 3; gx++) {
        final int x = gx * stepX;
        final int y = gy * stepY;
        
        // Check 4x4 grid cell for squirrel colors
        int squirrelColorCount = 0;
        int totalPixels = 0;
        
        for (int dy = 0; dy < stepY * 4; dy += 3) {
          for (int dx = 0; dx < stepX * 4; dx += 3) {
            final px = x + dx;
            final py = y + dy;
            
            if (px >= image.width || py >= image.height) continue;
            
            final pixel = image.getPixel(px, py);
            if (_isSquirrelColor(
              pixel.r.toInt(),
              pixel.g.toInt(),
              pixel.b.toInt(),
            )) {
              squirrelColorCount++;
            }
            totalPixels++;
          }
        }
        
        // If this region has enough squirrel-colored pixels, mark it
        if (totalPixels > 0 &&
            squirrelColorCount / totalPixels > AppConstants.squirrelColorThreshold) {
          regions.add(Rect.fromLTWH(
            x.toDouble(),
            y.toDouble(),
            (stepX * 4).toDouble(),
            (stepY * 4).toDouble(),
          ));
        }
      }
    }
    
    // Merge overlapping regions
    return _mergeOverlappingRegions(regions);
  }

  bool _isSquirrelColor(int r, int g, int b) {
    // Gray squirrels: gray tones
    final isGray = (r >= AppConstants.grayMin && r <= AppConstants.grayMax) && 
                   (g >= AppConstants.grayMin && g <= AppConstants.grayMax) && 
                   (b >= AppConstants.grayMin && b <= AppConstants.grayMax) &&
                   ((r - g).abs() < AppConstants.grayTolerance) &&
                   ((r - b).abs() < AppConstants.grayTolerance);
    
    // Red/brown squirrels: warm browns and reddish tones
    final isRedBrown = (r >= AppConstants.brownRedMin && r <= AppConstants.brownRedMaxR) && 
                       (g >= AppConstants.brownRedMinG && g <= AppConstants.brownRedMaxG) && 
                       (b >= AppConstants.brownRedMinB && b <= AppConstants.brownRedMaxB) &&
                       (r > g) && (g > b);
    
    // Black squirrels: dark tones
    final isBlack = r < AppConstants.blackThreshold &&
                    g < AppConstants.blackThreshold &&
                    b < AppConstants.blackThreshold;
    
    // Light/white belly fur
    final isLight = r > AppConstants.whiteThreshold &&
                    g > AppConstants.whiteThreshold &&
                    b > AppConstants.whiteThreshold;
    
    return isGray || isRedBrown || isBlack || isLight;
  }

  bool _isSquirrelShape(Rect region, img.Image image) {
    // Squirrels are typically taller than wide, or roughly square when sitting
    final aspectRatio = region.height / region.width;
    return aspectRatio >= AppConstants.minAspectRatio &&
           aspectRatio <= AppConstants.maxAspectRatio;
  }

  List<Rect> _mergeOverlappingRegions(List<Rect> regions) {
    if (regions.isEmpty) return [];
    
    final merged = <Rect>[];
    final used = List.filled(regions.length, false);
    
    for (int i = 0; i < regions.length; i++) {
      if (used[i]) continue;
      
      Rect current = regions[i];
      used[i] = true;
      
      // Try to merge with other regions
      bool didMerge = true;
      while (didMerge) {
        didMerge = false;
        for (int j = 0; j < regions.length; j++) {
          if (used[j]) continue;
          
          if (_rectsOverlap(current, regions[j])) {
            current = _mergeRects(current, regions[j]);
            used[j] = true;
            didMerge = true;
          }
        }
      }
      
      merged.add(current);
    }
    
    return merged;
  }

  bool _rectsOverlap(Rect a, Rect b) {
    return a.left < b.right && a.right > b.left &&
           a.top < b.bottom && a.bottom > b.top;
  }

  Rect _mergeRects(Rect a, Rect b) {
    final left = a.left < b.left ? a.left : b.left;
    final top = a.top < b.top ? a.top : b.top;
    final right = a.right > b.right ? a.right : b.right;
    final bottom = a.bottom > b.bottom ? a.bottom : b.bottom;
    
    return Rect.fromLTRB(left, top, right, bottom);
  }

  Rect _regionToNormalizedRect(Rect region, int imageWidth, int imageHeight) {
    return Rect.fromLTWH(
      region.left / imageWidth,
      region.top / imageHeight,
      region.width / imageWidth,
      region.height / imageHeight,
    );
  }

  Rect? _estimateTailSegment(Rect boundingBox) {
    // Squirrel tails are typically bushy and curve up/back
    // Position tail segment at the rear-top of the detection
    final tailWidth = boundingBox.width * 0.6;
    final tailHeight = boundingBox.height * 0.8;
    
    // Tail starts from back-top of squirrel
    final tailX = boundingBox.right - (boundingBox.width * 0.35);
    final tailY = boundingBox.top - (boundingBox.height * 0.1);
    
    return Rect.fromLTWH(
      tailX,
      tailY,
      tailWidth,
      tailHeight,
    );
  }

  Future<List<DetectionResult>> detectSquirrelsInStaticImage(
    img.Image image,
  ) async {
    if (!_isInitialized) return [];

    try {
      final detections = <DetectionResult>[];
      
      // Analyze image for squirrel-like features
      final squirrelRegions = _findSquirrelColorRegions(image);
      
      for (final region in squirrelRegions) {
        if (_isSquirrelShape(region, image)) {
          final boundingBox = _regionToNormalizedRect(
            region,
            image.width,
            image.height,
          );
          final tailSegment = _estimateTailSegment(boundingBox);
          
          detections.add(DetectionResult(
            boundingBox: boundingBox,
            confidence: AppConstants.defaultConfidence,
            label: 'squirrel',
            tailSegment: tailSegment,
          ));
        }
      }
      
      return detections;
    } catch (e, stackTrace) {
      AppLogger.error('Error analyzing static image', e, stackTrace);
      return [];
    }
  }

  void dispose() {
    _isInitialized = false;
    _previousDetections.clear();
    _conversionBuffer = null; // Release buffer
    AppLogger.debug('Detector service disposed');
  }
}
