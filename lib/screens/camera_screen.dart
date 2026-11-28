import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart';
import '../services/detector_service.dart';
import '../models/detection_result.dart';
import 'media_viewer_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _cameraController;
  DetectorService? _detectorService;
  bool _isDetecting = false;
  List<DetectionResult> _detections = [];
  ui.Image? _ratTailTexture;
  final ImagePicker _imagePicker = ImagePicker();
  
  // Camera controls
  double _currentZoom = 2.5; // Start zoomed in for better squirrel spotting
  double _minZoom = 1.0;
  double _maxZoom = 8.0;
  double _baseZoom = 2.5;
  double _currentExposure = 0.0;
  double _minExposure = -4.0;
  double _maxExposure = 4.0;
  bool _isRecording = false;
  bool _isCapturing = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeDetector();
    _loadRatTailTexture();
  }

  Future<void> _initializeCamera() async {
    if (cameras.isEmpty) {
      print('No cameras available');
      return;
    }

    _cameraController = CameraController(
      cameras[0],
      ResolutionPreset.high,
      enableAudio: true,
      imageFormatGroup: ImageFormatGroup.yuv420, // Best for ML processing
    );

    try {
      await _cameraController!.initialize();
      
      // Get zoom range
      _minZoom = await _cameraController!.getMinZoomLevel();
      _maxZoom = await _cameraController!.getMaxZoomLevel();
      
      // Set default zoom (zoomed in for squirrel spotting)
      await _cameraController!.setZoomLevel(_currentZoom);
      
      // Get exposure range
      _minExposure = await _cameraController!.getMinExposureOffset();
      _maxExposure = await _cameraController!.getMaxExposureOffset();
      
      // Optimize for smooth frame rate
      await _cameraController!.setFocusMode(FocusMode.auto);
      await _cameraController!.setExposureMode(ExposureMode.auto);
      
      if (!mounted) return;
      
      setState(() {});
      
      // Start image stream for detection
      _cameraController!.startImageStream(_processCameraImage);
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  Future<void> _initializeDetector() async {
    _detectorService = DetectorService();
    await _detectorService!.initialize();
  }

  Future<void> _loadRatTailTexture() async {
    // Create realistic hairless rat tail texture
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    
    const tailWidth = 60.0;
    const tailLength = 400.0;
    
    // Base flesh color (pinkish-gray, like real hairless rat)
    final basePaint = Paint()
      ..color = const Color(0xFFE8B4B8)
      ..style = PaintingStyle.fill;
    
    // Draw tapered tail shape (thicker at base, thin at tip)
    final tailPath = Path();
    tailPath.moveTo(tailWidth / 2, 0);
    
    // Curve the tail slightly for realism
    for (double i = 0; i <= tailLength; i += 2) {
      final progress = i / tailLength;
      final width = tailWidth * (1 - progress * 0.85); // Taper to 15% at tip
      final curve = 10 * math.sin(progress * 3.14159); // Slight S-curve
      
      if (i == 0) {
        tailPath.lineTo(-width / 2 + curve, i);
      } else {
        tailPath.lineTo(-width / 2 + curve, i);
      }
    }
    
    for (double i = tailLength; i >= 0; i -= 2) {
      final progress = i / tailLength;
      final width = tailWidth * (1 - progress * 0.85);
      final curve = 10 * math.sin(progress * 3.14159);
      tailPath.lineTo(width / 2 + curve, i);
    }
    
    tailPath.close();
    
    // Draw base tail
    canvas.drawPath(tailPath, basePaint);
    
    // Add segmentation rings (rat tails have visible segments)
    final ringPaint = Paint()
      ..color = const Color(0xFFD09098)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    
    for (double i = 20; i < tailLength; i += 15) {
      final progress = i / tailLength;
      final width = tailWidth * (1 - progress * 0.85);
      final curve = 10 * math.sin(progress * 3.14159);
      
      canvas.drawLine(
        Offset(-width / 2 + curve + tailWidth / 2, i),
        Offset(width / 2 + curve + tailWidth / 2, i),
        ringPaint,
      );
    }
    
    // Add slight shadows for depth
    final shadowPaint = Paint()
      ..color = const Color(0xFFC89098).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    
    for (double i = 0; i < tailLength; i += 1.5) {
      final progress = i / tailLength;
      final width = tailWidth * (1 - progress * 0.85);
      final curve = 10 * math.sin(progress * 3.14159);
      
      canvas.drawLine(
        Offset(width / 2 + curve + tailWidth / 2 - 1, i),
        Offset(width / 2 + curve + tailWidth / 2 - 1, i + 1),
        shadowPaint,
      );
    }
    
    final picture = recorder.endRecording();
    _ratTailTexture = await picture.toImage(100, 400);
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isDetecting) return;
    if (_detectorService == null) return;

    _isDetecting = true;

    try {
      final detections = await _detectorService!.detectSquirrels(image);
      
      if (mounted) {
        setState(() {
          _detections = detections;
        });
      }
    } catch (e) {
      print('Error processing image: $e');
    } finally {
      _isDetecting = false;
    }
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _baseZoom = _currentZoom;
  }

  Future<void> _handleScaleUpdate(ScaleUpdateDetails details) async {
    final newZoom = (_baseZoom * details.scale).clamp(_minZoom, _maxZoom);
    
    if ((newZoom - _currentZoom).abs() > 0.1) {
      await _cameraController?.setZoomLevel(newZoom);
      setState(() {
        _currentZoom = newZoom;
      });
    }
  }

  void _handleExposureDragStart(DragStartDetails details) {
    // Start drag, current exposure stays
  }

  Future<void> _handleExposureDragUpdate(DragUpdateDetails details) async {
    // Swipe up increases exposure, swipe down decreases
    final delta = -details.delta.dy / 100; // Negative because y increases downward
    final newExposure = (_currentExposure + delta).clamp(_minExposure, _maxExposure);
    
    if ((newExposure - _currentExposure).abs() > 0.1) {
      await _cameraController?.setExposureOffset(newExposure);
      setState(() {
        _currentExposure = newExposure;
      });
    }
  }

  Future<void> _takePicture() async {
    if (_isCapturing || _cameraController == null) return;
    
    setState(() => _isCapturing = true);
    
    try {
      // Stop image stream temporarily
      await _cameraController!.stopImageStream();
      
      final image = await _cameraController!.takePicture();
      
      // Show snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Photo saved: ${image.path}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
      
      // Restart image stream
      await _cameraController!.startImageStream(_processCameraImage);
    } catch (e) {
      print('Error taking picture: $e');
    } finally {
      setState(() => _isCapturing = false);
    }
  }

  Future<void> _toggleRecording() async {
    if (_cameraController == null) return;
    
    if (_isRecording) {
      // Stop recording
      try {
        final video = await _cameraController!.stopVideoRecording();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Video saved: ${video.path}'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        
        // Restart image stream
        await _cameraController!.startImageStream(_processCameraImage);
        
        setState(() => _isRecording = false);
      } catch (e) {
        print('Error stopping recording: $e');
      }
    } else {
      // Start recording
      try {
        // Stop image stream during recording
        await _cameraController!.stopImageStream();
        
        await _cameraController!.startVideoRecording();
        setState(() => _isRecording = true);
      } catch (e) {
        print('Error starting recording: $e');
      }
    }
  }

  Future<void> _pickFromGallery() async {
    // Show options to pick image or video
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Media'),
        content: const Text('What would you like to pick from your gallery?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'image'),
            child: const Text('Photo'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'video'),
            child: const Text('Video'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (result == null) return;

    try {
      XFile? pickedFile;
      
      if (result == 'image') {
        pickedFile = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1920,
          maxHeight: 1080,
        );
      } else {
        pickedFile = await _imagePicker.pickVideo(
          source: ImageSource.gallery,
        );
      }

      if (pickedFile != null && mounted) {
        // Navigate to media viewer
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MediaViewerScreen(
              mediaFile: File(pickedFile!.path),
              isVideo: result == 'video',
            ),
          ),
        );
      }
    } catch (e) {
      print('Error picking from gallery: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _detectorService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onScaleStart: _handleScaleStart,
        onScaleUpdate: _handleScaleUpdate,
        onVerticalDragStart: _handleExposureDragStart,
        onVerticalDragUpdate: _handleExposureDragUpdate,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Camera preview
            CameraPreview(_cameraController!),
            
            // Detection overlay
            CustomPaint(
              painter: DetectionOverlayPainter(
                detections: _detections,
                ratTailTexture: _ratTailTexture,
              ),
            ),
            
            // Info overlay
            Positioned(
              top: 50,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Tree Rat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _detections.isEmpty
                          ? 'Looking for squirrels...'
                          : 'Squirrels detected: ${_detections.length}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Zoom: ${_currentZoom.toStringAsFixed(1)}x | Exposure: ${_currentExposure.toStringAsFixed(1)}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Camera controls
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Video button
                  GestureDetector(
                    onTap: _toggleRecording,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isRecording ? Colors.red : Colors.white24,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: Icon(
                        _isRecording ? Icons.stop : Icons.videocam,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                  
                  // Photo button
                  GestureDetector(
                    onTap: _isRecording ? null : _takePicture,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isCapturing ? Colors.grey : Colors.white,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      child: _isCapturing
                          ? const Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                valueColor: AlwaysStoppedAnimation(Colors.black),
                              ),
                            )
                          : const Icon(
                              Icons.camera_alt,
                              color: Colors.black,
                              size: 40,
                            ),
                    ),
                  ),
                  
                  // Gallery button
                  GestureDetector(
                    onTap: _isRecording ? null : _pickFromGallery,
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white24,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(
                        Icons.photo_library,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Zoom hint
            if (_currentZoom != _minZoom)
              Positioned(
                top: 150,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_currentZoom.toStringAsFixed(1)}x',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DetectionOverlayPainter extends CustomPainter {
  final List<DetectionResult> detections;
  final ui.Image? ratTailTexture;

  DetectionOverlayPainter({
    required this.detections,
    this.ratTailTexture,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.green.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final fillPaint = Paint()
      ..color = Colors.green.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    for (final detection in detections) {
      final rect = Rect.fromLTWH(
        detection.boundingBox.left * size.width,
        detection.boundingBox.top * size.height,
        detection.boundingBox.width * size.width,
        detection.boundingBox.height * size.height,
      );

      canvas.drawRect(rect, fillPaint);
      canvas.drawRect(rect, paint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${(detection.confidence * 100).toStringAsFixed(0)}%',
          style: const TextStyle(
            color: Colors.green,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            backgroundColor: Colors.black54,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(rect.left, rect.top - 20),
      );

      if (ratTailTexture != null && detection.tailSegment != null) {
        final tailRect = Rect.fromLTWH(
          detection.tailSegment!.left * size.width,
          detection.tailSegment!.top * size.height,
          detection.tailSegment!.width * size.width,
          detection.tailSegment!.height * size.height,
        );

        // Draw with better blending for seamless replacement
        canvas.drawImageRect(
          ratTailTexture!,
          Rect.fromLTWH(0, 0, ratTailTexture!.width.toDouble(), 
                       ratTailTexture!.height.toDouble()),
          tailRect,
          Paint()
            ..filterQuality = FilterQuality.high
            ..blendMode = BlendMode.srcOver,
        );
      }
    }
  }

  @override
  bool shouldRepaint(DetectionOverlayPainter oldDelegate) {
    return detections != oldDelegate.detections;
  }
}
