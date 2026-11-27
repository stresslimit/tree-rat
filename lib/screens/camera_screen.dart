import 'dart:async';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:camera/camera.dart';
import '../main.dart';
import '../services/detector_service.dart';
import '../models/detection_result.dart';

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
      ResolutionPreset.medium,
      enableAudio: false,
    );

    try {
      await _cameraController!.initialize();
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
    // Load the rat tail texture
    // For MVP, we'll generate a simple texture programmatically
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()
      ..color = const Color(0xFFFFB6C1) // Pink/flesh color
      ..style = PaintingStyle.fill;

    // Draw a simple tail shape
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 100, 300),
      paint,
    );

    final picture = recorder.endRecording();
    _ratTailTexture = await picture.toImage(100, 300);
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
      body: Stack(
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
                ],
              ),
            ),
          ),
        ],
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
      // Scale detection box to canvas size
      final rect = Rect.fromLTWH(
        detection.boundingBox.left * size.width,
        detection.boundingBox.top * size.height,
        detection.boundingBox.width * size.width,
        detection.boundingBox.height * size.height,
      );

      // Draw bounding box
      canvas.drawRect(rect, fillPaint);
      canvas.drawRect(rect, paint);

      // Draw confidence label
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

      // Draw rat tail overlay on estimated tail position
      if (ratTailTexture != null && detection.tailSegment != null) {
        final tailRect = Rect.fromLTWH(
          detection.tailSegment!.left * size.width,
          detection.tailSegment!.top * size.height,
          detection.tailSegment!.width * size.width,
          detection.tailSegment!.height * size.height,
        );

        // Draw the rat tail texture over the squirrel tail
        canvas.drawImageRect(
          ratTailTexture!,
          Rect.fromLTWH(0, 0, ratTailTexture!.width.toDouble(), 
                       ratTailTexture!.height.toDouble()),
          tailRect,
          Paint()..colorFilter = ColorFilter.mode(
            Colors.pink.withValues(alpha: 0.7),
            BlendMode.multiply,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(DetectionOverlayPainter oldDelegate) {
    return detections != oldDelegate.detections;
  }
}
