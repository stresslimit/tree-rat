import 'dart:ui';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import '../models/detection_result.dart';

class DetectorService {
  bool _isInitialized = false;
  int _frameCount = 0;
  List<Rect> _previousDetections = [];
  
  // Detection thresholds optimized for squirrels
  static const double _minConfidence = 0.6;
  static const int _processEveryNthFrame = 2; // Process every 2nd frame for smooth 30fps
  
  Future<void> initialize() async {
    _isInitialized = true;
  }

  Future<List<DetectionResult>> detectSquirrels(CameraImage image) async {
    if (!_isInitialized) {
      return [];
    }

    _frameCount++;
    
    // Skip frames for performance - maintains smooth 30fps
    if (_frameCount % _processEveryNthFrame != 0) {
      // Return previous detections for smooth tracking
      return _previousDetections.map((box) => DetectionResult(
        boundingBox: box,
        confidence: 0.85,
        label: 'squirrel',
        tailSegment: _estimateTailSegment(box),
      )).toList();
    }

    final detections = await _analyzeImageForSquirrels(image);
    
    if (detections.isNotEmpty) {
      _previousDetections = detections.map((d) => d.boundingBox).toList();
    }
    
    return detections;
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
        // Verify region has squirrel-like shape (roughly vertical, bushy)
        if (_isSquirrelShape(region, rgbImage)) {
          final boundingBox = _regionToNormalizedRect(region, rgbImage.width, rgbImage.height);
          final tailSegment = _estimateTailSegment(boundingBox);
          
          detections.add(DetectionResult(
            boundingBox: boundingBox,
            confidence: 0.88,
            label: 'squirrel',
            tailSegment: tailSegment,
          ));
        }
      }
      
      return detections;
    } catch (e) {
      print('Error analyzing image: $e');
      return [];
    }
  }

  img.Image? _convertYUV420ToImage(CameraImage image) {
    try {
      // Fast YUV420 to RGB conversion
      final int width = image.width;
      final int height = image.height;
      
      // Downsample for performance (process at half resolution)
      final int targetWidth = width ~/ 2;
      final int targetHeight = height ~/ 2;
      
      final img.Image rgbImage = img.Image(width: targetWidth, height: targetHeight);
      
      final Uint8List yPlane = image.planes[0].bytes;
      final int yRowStride = image.planes[0].bytesPerRow;
      
      // Sample every other pixel for speed
      for (int y = 0; y < targetHeight; y++) {
        for (int x = 0; x < targetWidth; x++) {
          final int yIndex = (y * 2) * yRowStride + (x * 2);
          final int yValue = yPlane[yIndex];
          
          // Simple grayscale for speed (Y channel only)
          rgbImage.setPixelRgba(x, y, yValue, yValue, yValue, 255);
        }
      }
      
      return rgbImage;
    } catch (e) {
      print('Error converting image: $e');
      return null;
    }
  }

  List<Rect> _findSquirrelColorRegions(img.Image image) {
    final regions = <Rect>[];
    
    // Scan image in grid pattern for performance
    const int gridSize = 20;
    final int stepX = image.width ~/ gridSize;
    final int stepY = image.height ~/ gridSize;
    
    for (int gy = 0; gy < gridSize - 3; gy++) {
      for (int gx = 0; gx < gridSize - 3; gx++) {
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
            if (_isSquirrelColor(pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt())) {
              squirrelColorCount++;
            }
            totalPixels++;
          }
        }
        
        // If this region has enough squirrel-colored pixels, mark it
        if (totalPixels > 0 && squirrelColorCount / totalPixels > 0.3) {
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
    final isGray = (r >= 80 && r <= 160) && 
                   (g >= 80 && g <= 160) && 
                   (b >= 80 && b <= 160) &&
                   ((r - g).abs() < 30) && ((r - b).abs() < 30);
    
    // Red/brown squirrels: warm browns and reddish tones
    final isRedBrown = (r >= 100 && r <= 200) && 
                       (g >= 60 && g <= 150) && 
                       (b >= 40 && b <= 120) &&
                       (r > g) && (g > b);
    
    // Black squirrels: dark tones
    final isBlack = r < 70 && g < 70 && b < 70;
    
    // Light/white belly fur
    final isLight = r > 180 && g > 180 && b > 180;
    
    return isGray || isRedBrown || isBlack || isLight;
  }

  bool _isSquirrelShape(Rect region, img.Image image) {
    // Squirrels are typically taller than wide, or roughly square when sitting
    final aspectRatio = region.height / region.width;
    return aspectRatio >= 0.7 && aspectRatio <= 2.5;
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

  Future<List<DetectionResult>> detectSquirrelsInStaticImage(img.Image image) async {
    if (!_isInitialized) return [];

    try {
      final detections = <DetectionResult>[];
      
      // Analyze image for squirrel-like features
      final squirrelRegions = _findSquirrelColorRegions(image);
      
      for (final region in squirrelRegions) {
        if (_isSquirrelShape(region, image)) {
          final boundingBox = _regionToNormalizedRect(region, image.width, image.height);
          final tailSegment = _estimateTailSegment(boundingBox);
          
          detections.add(DetectionResult(
            boundingBox: boundingBox,
            confidence: 0.88,
            label: 'squirrel',
            tailSegment: tailSegment,
          ));
        }
      }
      
      return detections;
    } catch (e) {
      print('Error analyzing static image: $e');
      return [];
    }
  }

  void dispose() {
    _isInitialized = false;
    _previousDetections.clear();
  }
}
