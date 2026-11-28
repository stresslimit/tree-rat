import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;
import 'package:video_player/video_player.dart';
import '../services/detector_service.dart';
import '../models/detection_result.dart';

class MediaViewerScreen extends StatefulWidget {
  final File mediaFile;
  final bool isVideo;

  const MediaViewerScreen({
    super.key,
    required this.mediaFile,
    required this.isVideo,
  });

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  DetectorService? _detectorService;
  List<DetectionResult> _detections = [];
  ui.Image? _ratTailTexture;
  ui.Image? _processedImage;
  VideoPlayerController? _videoController;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initializeDetector();
    _loadRatTailTexture();
    if (widget.isVideo) {
      _initializeVideo();
    } else {
      _processImage();
    }
  }

  Future<void> _initializeDetector() async {
    _detectorService = DetectorService();
    await _detectorService!.initialize();
  }

  Future<void> _loadRatTailTexture() async {
    // Same rat tail texture as camera screen
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    
    const tailWidth = 60.0;
    const tailLength = 400.0;
    
    final basePaint = Paint()
      ..color = const Color(0xFFE8B4B8)
      ..style = PaintingStyle.fill;
    
    final tailPath = Path();
    tailPath.moveTo(tailWidth / 2, 0);
    
    for (double i = 0; i <= tailLength; i += 2) {
      final progress = i / tailLength;
      final width = tailWidth * (1 - progress * 0.85);
      final curve = 10 * math.sin(progress * 3.14159);
      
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
    canvas.drawPath(tailPath, basePaint);
    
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
    
    final picture = recorder.endRecording();
    _ratTailTexture = await picture.toImage(100, 400);
  }

  Future<void> _initializeVideo() async {
    _videoController = VideoPlayerController.file(widget.mediaFile);
    await _videoController!.initialize();
    setState(() {});
  }

  Future<void> _processImage() async {
    if (_isProcessing) return;
    
    setState(() => _isProcessing = true);
    
    try {
      // Load image file
      final bytes = await widget.mediaFile.readAsBytes();
      final image = img.decodeImage(bytes);
      
      if (image == null) {
        print('Failed to decode image');
        setState(() => _isProcessing = false);
        return;
      }

      // Convert to camera-like format for detection
      final detections = await _detectSquirrelsInImage(image);
      
      // Create processed image with overlays
      final processedImg = await _createProcessedImage(image, detections);
      
      setState(() {
        _detections = detections;
        _processedImage = processedImg;
        _isProcessing = false;
      });
    } catch (e) {
      print('Error processing image: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<List<DetectionResult>> _detectSquirrelsInImage(img.Image image) async {
    if (_detectorService == null) return [];
    
    // Use the same detection logic but on a static image
    return await _detectorService!.detectSquirrelsInStaticImage(image);
  }

  Future<ui.Image> _createProcessedImage(img.Image sourceImage, List<DetectionResult> detections) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    
    // Convert img.Image to ui.Image
    final ui.Image uiImage = await _convertToUiImage(sourceImage);
    
    // Draw original image
    canvas.drawImage(uiImage, Offset.zero, Paint());
    
    // Draw detections and rat tails
    final size = Size(sourceImage.width.toDouble(), sourceImage.height.toDouble());
    _drawDetections(canvas, size, detections);
    
    final picture = recorder.endRecording();
    return await picture.toImage(sourceImage.width, sourceImage.height);
  }

  Future<ui.Image> _convertToUiImage(img.Image image) async {
    final rgba = image.convert(numChannels: 4);
    final buffer = rgba.buffer;
    
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      buffer.asUint8List(),
      rgba.width,
      rgba.height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    
    return completer.future;
  }

  void _drawDetections(Canvas canvas, Size size, List<DetectionResult> detections) {
    final paint = Paint()
      ..color = Colors.green.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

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
            fontSize: 24,
            fontWeight: FontWeight.bold,
            backgroundColor: Colors.black54,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(rect.left, rect.top - 30));

      if (_ratTailTexture != null && detection.tailSegment != null) {
        final tailRect = Rect.fromLTWH(
          detection.tailSegment!.left * size.width,
          detection.tailSegment!.top * size.height,
          detection.tailSegment!.width * size.width,
          detection.tailSegment!.height * size.height,
        );

        canvas.drawImageRect(
          _ratTailTexture!,
          Rect.fromLTWH(0, 0, _ratTailTexture!.width.toDouble(), 
                       _ratTailTexture!.height.toDouble()),
          tailRect,
          Paint()
            ..filterQuality = FilterQuality.high
            ..blendMode = BlendMode.srcOver,
        );
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _detectorService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.isVideo ? 'Video' : 'Photo'),
        backgroundColor: Colors.black,
      ),
      body: Center(
        child: _isProcessing
            ? const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 20),
                  Text(
                    'Detecting squirrels...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              )
            : widget.isVideo
                ? _buildVideoPlayer()
                : _buildImageViewer(),
      ),
      bottomNavigationBar: Container(
        color: Colors.black87,
        padding: const EdgeInsets.all(16),
        child: Text(
          _detections.isEmpty
              ? 'No squirrels detected'
              : 'Found ${_detections.length} squirrel${_detections.length == 1 ? '' : 's'}!',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildImageViewer() {
    if (_processedImage == null) {
      return const CircularProgressIndicator();
    }

    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 4.0,
      child: RawImage(image: _processedImage),
    );
  }

  Widget _buildVideoPlayer() {
    if (_videoController == null || !_videoController!.value.isInitialized) {
      return const CircularProgressIndicator();
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AspectRatio(
          aspectRatio: _videoController!.value.aspectRatio,
          child: VideoPlayer(_videoController!),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: Icon(
                _videoController!.value.isPlaying
                    ? Icons.pause
                    : Icons.play_arrow,
                color: Colors.white,
                size: 40,
              ),
              onPressed: () {
                setState(() {
                  _videoController!.value.isPlaying
                      ? _videoController!.pause()
                      : _videoController!.play();
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Note: Video detection coming soon!',
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
      ],
    );
  }
}
