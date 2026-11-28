import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:image/image.dart' as img;
import 'package:video_player/video_player.dart';
import '../services/detector_service.dart';
import '../models/detection_result.dart';
import '../utils/app_logger.dart';
import '../utils/texture_generator.dart';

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
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await Future.wait([
        _initializeDetector(),
        _loadRatTailTexture(),
      ]);

      if (widget.isVideo) {
        await _initializeVideo();
      } else {
        await _processImage();
      }
    } catch (e, stackTrace) {
      AppLogger.error('Failed to initialize media viewer', e, stackTrace);
      if (mounted) {
        setState(() {
          _error = 'Failed to load media';
        });
      }
    }
  }

  Future<void> _initializeDetector() async {
    _detectorService = DetectorService();
    await _detectorService!.initialize();
  }

  Future<void> _loadRatTailTexture() async {
    _ratTailTexture = await TextureGenerator.generateRatTailTexture();
    if (_ratTailTexture == null) {
      AppLogger.warning('Failed to generate rat tail texture');
    }
  }

  Future<void> _initializeVideo() async {
    try {
      _videoController = VideoPlayerController.file(widget.mediaFile);
      await _videoController!.initialize();
      if (mounted) {
        setState(() {});
      }
      AppLogger.info('Video initialized successfully');
    } catch (e, stackTrace) {
      AppLogger.error('Error initializing video', e, stackTrace);
      if (mounted) {
        setState(() {
          _error = 'Failed to load video';
        });
      }
    }
  }

  Future<void> _processImage() async {
    if (_isProcessing) return;
    
    if (!mounted) return;
    setState(() {
      _isProcessing = true;
      _error = null;
    });
    
    try {
      // Load image file
      final bytes = await widget.mediaFile.readAsBytes();
      final image = img.decodeImage(bytes);
      
      if (image == null) {
        throw Exception('Failed to decode image');
      }

      // Detect squirrels
      final detections = await _detectSquirrelsInImage(image);
      
      // Create processed image with overlays
      final processedImg = await _createProcessedImage(image, detections);
      
      if (mounted) {
        setState(() {
          _detections = detections;
          _processedImage = processedImg;
          _isProcessing = false;
        });
      }
      
      AppLogger.info('Image processed: ${detections.length} detection(s)');
    } catch (e, stackTrace) {
      AppLogger.error('Error processing image', e, stackTrace);
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _error = 'Failed to process image';
        });
      }
    }
  }

  Future<List<DetectionResult>> _detectSquirrelsInImage(img.Image image) async {
    if (_detectorService == null) return [];
    
    try {
      return await _detectorService!.detectSquirrelsInStaticImage(image);
    } catch (e, stackTrace) {
      AppLogger.error('Error detecting squirrels in image', e, stackTrace);
      return [];
    }
  }

  Future<ui.Image> _createProcessedImage(
    img.Image sourceImage,
    List<DetectionResult> detections,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    
    // Convert img.Image to ui.Image
    final ui.Image uiImage = await _convertToUiImage(sourceImage);
    
    // Draw original image
    canvas.drawImage(uiImage, Offset.zero, Paint());
    
    // Draw detections and rat tails
    final size = Size(
      sourceImage.width.toDouble(),
      sourceImage.height.toDouble(),
    );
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

  void _drawDetections(
    Canvas canvas,
    Size size,
    List<DetectionResult> detections,
  ) {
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
          Rect.fromLTWH(
            0,
            0,
            _ratTailTexture!.width.toDouble(),
            _ratTailTexture!.height.toDouble(),
          ),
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
    // Proper memory management (fix memory leaks)
    _ratTailTexture?.dispose();
    _processedImage?.dispose();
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
        child: _buildBody(),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 64,
          ),
          const SizedBox(height: 20),
          Text(
            _error!,
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go Back'),
          ),
        ],
      );
    }

    if (_isProcessing) {
      return const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 20),
          Text(
            'Detecting squirrels...',
            style: TextStyle(color: Colors.white),
          ),
        ],
      );
    }

    if (widget.isVideo) {
      return _buildVideoPlayer();
    } else {
      return _buildImageViewer();
    }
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
                if (!mounted) return;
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

  Widget _buildBottomBar() {
    return Container(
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
    );
  }
}
