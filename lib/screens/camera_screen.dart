import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart';
import '../services/detector_service.dart';
import '../models/detection_result.dart';
import '../config/app_constants.dart';
import '../utils/app_logger.dart';
import '../utils/texture_generator.dart';
import '../utils/permission_handler.dart';
import '../utils/file_validator.dart';
import 'media_viewer_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  CameraController? _cameraController;
  DetectorService? _detectorService;
  bool _isDetecting = false;
  List<DetectionResult> _detections = [];
  ui.Image? _ratTailTexture;
  final ImagePicker _imagePicker = ImagePicker();
  
  // Initialization state
  bool _isInitializing = true;
  String? _initializationError;
  
  // Camera controls
  double _currentZoom = AppConstants.defaultZoom;
  double _minZoom = AppConstants.minZoom;
  double _maxZoom = AppConstants.maxZoom;
  double _baseZoom = AppConstants.defaultZoom;
  double _currentExposure = 0.0;
  double _minExposure = AppConstants.minExposure;
  double _maxExposure = AppConstants.maxExposure;
  bool _isRecording = false;
  bool _isCapturing = false;
  bool _isPickerOpen = false;

  @override
  void initState() {
    debugPrint('[CAMERA_SCREEN] initState called');
    super.initState();
    
    debugPrint('[CAMERA_SCREEN] Adding lifecycle observer...');
    try {
      WidgetsBinding.instance.addObserver(this);
      debugPrint('[CAMERA_SCREEN] ✓ Lifecycle observer added');
    } catch (e, stack) {
      debugPrint('[CAMERA_SCREEN] ✗ Failed to add observer: $e');
      debugPrint('[CAMERA_SCREEN] Stack: $stack');
    }
    
    debugPrint('[CAMERA_SCREEN] Starting initialization...');
    try {
      _initialize();
      debugPrint('[CAMERA_SCREEN] ✓ Initialization started');
    } catch (e, stack) {
      debugPrint('[CAMERA_SCREEN] ✗ FATAL: Initialization failed: $e');
      debugPrint('[CAMERA_SCREEN] Stack: $stack');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Handle app lifecycle changes
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      _stopCameraStream();
    } else if (state == AppLifecycleState.resumed) {
      _restartCameraStream();
    }
  }

  Future<void> _initialize() async {
    debugPrint('[CAMERA_SCREEN._initialize] Starting async initialization');
    
    if (!mounted) {
      debugPrint('[CAMERA_SCREEN._initialize] ✗ Widget not mounted, aborting');
      return;
    }
    
    debugPrint('[CAMERA_SCREEN._initialize] Setting initializing state...');
    try {
      setState(() {
        _isInitializing = true;
        _initializationError = null;
      });
      debugPrint('[CAMERA_SCREEN._initialize] ✓ State set to initializing');
    } catch (e, stack) {
      debugPrint('[CAMERA_SCREEN._initialize] ✗ setState failed: $e');
      debugPrint('[CAMERA_SCREEN._initialize] Stack: $stack');
      return;
    }

    try {
      // Request camera permission first
      debugPrint('[CAMERA_SCREEN._initialize] Requesting camera permission...');
      final permissionResult = await AppPermissionHandler.requestCameraPermission();
      debugPrint('[CAMERA_SCREEN._initialize] Permission result: granted=${permissionResult.isGranted}');
      
      if (!permissionResult.isGranted) {
        debugPrint('[CAMERA_SCREEN._initialize] ✗ Camera permission denied: ${permissionResult.message}');
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _initializationError = permissionResult.message ?? 'Camera permission required';
        });
        return;
      }
      debugPrint('[CAMERA_SCREEN._initialize] ✓ Camera permission granted');

      debugPrint('[CAMERA_SCREEN._initialize] Starting parallel initialization...');
      await Future.wait([
        _initializeCamera(),
        _initializeDetector(),
        _loadRatTailTexture(),
      ]);
      debugPrint('[CAMERA_SCREEN._initialize] ✓ All components initialized');

      if (!mounted) {
        debugPrint('[CAMERA_SCREEN._initialize] ✗ Widget unmounted after init');
        return;
      }
      
      debugPrint('[CAMERA_SCREEN._initialize] Setting initialized state...');
      setState(() {
        _isInitializing = false;
      });
      debugPrint('[CAMERA_SCREEN._initialize] ✓ Initialization complete');
      
    } catch (e, stackTrace) {
      debugPrint('[CAMERA_SCREEN._initialize] ✗ FATAL: Initialization failed: $e');
      debugPrint('[CAMERA_SCREEN._initialize] Stack: $stackTrace');
      AppLogger.error('Initialization failed', e, stackTrace);
      
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _initializationError = 'Failed to initialize camera';
      });
    }
  }

  Future<void> _initializeCamera() async {
    if (cameras.isEmpty) {
      throw Exception('No cameras available');
    }

    _cameraController = CameraController(
      cameras[0],
      ResolutionPreset.high,
      enableAudio: true,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    try {
      await _cameraController!.initialize();
      
      // Get actual camera capabilities
      _minZoom = await _cameraController!.getMinZoomLevel();
      _maxZoom = await _cameraController!.getMaxZoomLevel();
      _minExposure = await _cameraController!.getMinExposureOffset();
      _maxExposure = await _cameraController!.getMaxExposureOffset();
      
      // Set default zoom
      await _cameraController!.setZoomLevel(_currentZoom);
      
      // Optimize for smooth frame rate
      await _cameraController!.setFocusMode(FocusMode.auto);
      await _cameraController!.setExposureMode(ExposureMode.auto);
      
      if (!mounted) return;
      
      // Start image stream for detection
      await _cameraController!.startImageStream(_processCameraImage);
      
      AppLogger.info('Camera initialized successfully');
    } on CameraException catch (e, stackTrace) {
      AppLogger.error('Camera initialization error', e, stackTrace);
      rethrow;
    }
  }

  Future<void> _initializeDetector() async {
    debugPrint('[CAMERA_SCREEN._initializeDetector] Initializing detector service');
    try {
      _detectorService = DetectorService();
      debugPrint('[CAMERA_SCREEN._initializeDetector] Detector service created, initializing...');
      await _detectorService!.initialize();
      debugPrint('[CAMERA_SCREEN._initializeDetector] ✓ Detector service initialized');
    } catch (e, stack) {
      debugPrint('[CAMERA_SCREEN._initializeDetector] ✗ FATAL: Detector init failed: $e');
      debugPrint('[CAMERA_SCREEN._initializeDetector] Stack: $stack');
      rethrow;
    }
  }

  Future<void> _loadRatTailTexture() async {
    debugPrint('[CAMERA_SCREEN._loadRatTailTexture] Generating rat tail texture');
    try {
      _ratTailTexture = await TextureGenerator.generateRatTailTexture();
      if (_ratTailTexture == null) {
        debugPrint('[CAMERA_SCREEN._loadRatTailTexture] ✗ Texture generation returned null');
        AppLogger.warning('Failed to generate rat tail texture');
      } else {
        debugPrint('[CAMERA_SCREEN._loadRatTailTexture] ✓ Texture generated: ${_ratTailTexture!.width}x${_ratTailTexture!.height}');
      }
    } catch (e, stack) {
      debugPrint('[CAMERA_SCREEN._loadRatTailTexture] ✗ Texture generation failed: $e');
      debugPrint('[CAMERA_SCREEN._loadRatTailTexture] Stack: $stack');
      rethrow;
    }
  }

  Future<void> _stopCameraStream() async {
    try {
      if (_cameraController?.value.isStreamingImages ?? false) {
        await _cameraController!.stopImageStream();
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error stopping camera stream', e, stackTrace);
    }
  }

  Future<void> _restartCameraStream() async {
    try {
      if (_cameraController?.value.isInitialized ?? false) {
        if (!(_cameraController!.value.isStreamingImages)) {
          await _cameraController!.startImageStream(_processCameraImage);
        }
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error restarting camera stream', e, stackTrace);
    }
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
    } catch (e, stackTrace) {
      AppLogger.error('Error processing camera image', e, stackTrace);
    } finally {
      _isDetecting = false;
    }
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _baseZoom = _currentZoom;
  }

  Future<void> _handleScaleUpdate(ScaleUpdateDetails details) async {
    final newZoom = (_baseZoom * details.scale).clamp(_minZoom, _maxZoom);
    
    if ((newZoom - _currentZoom).abs() > AppConstants.zoomThreshold) {
      try {
        await _cameraController?.setZoomLevel(newZoom);
        setState(() {
          _currentZoom = newZoom;
        });
      } catch (e, stackTrace) {
        AppLogger.error('Error setting zoom level', e, stackTrace);
      }
    }
  }

  void _handleExposureDragStart(DragStartDetails details) {
    // Exposure drag started
  }

  Future<void> _handleExposureDragUpdate(DragUpdateDetails details) async {
    // Swipe up increases exposure, swipe down decreases
    final delta = -details.delta.dy / AppConstants.exposureDeltaDivisor;
    final newExposure = (_currentExposure + delta).clamp(_minExposure, _maxExposure);
    
    if ((newExposure - _currentExposure).abs() > AppConstants.exposureThreshold) {
      try {
        await _cameraController?.setExposureOffset(newExposure);
        setState(() {
          _currentExposure = newExposure;
        });
      } catch (e, stackTrace) {
        AppLogger.error('Error setting exposure', e, stackTrace);
      }
    }
  }

  Future<void> _takePicture() async {
    if (_isCapturing || _cameraController == null) return;
    
    if (!mounted) return;
    setState(() => _isCapturing = true);
    
    try {
      await _stopCameraStream();
      
      await _cameraController!.takePicture();
      
      AppLogger.info('Photo captured successfully');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo saved'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      
      await _restartCameraStream();
    } catch (e, stackTrace) {
      AppLogger.error('Error taking picture', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to capture photo'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCapturing = false);
      }
    }
  }

  Future<void> _toggleRecording() async {
    if (_cameraController == null) return;
    
    if (_isRecording) {
      try {
        await _cameraController!.stopVideoRecording();
        
        AppLogger.info('Video recording stopped');
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Video saved'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        
        await _restartCameraStream();
        
        if (mounted) {
          setState(() => _isRecording = false);
        }
      } catch (e, stackTrace) {
        AppLogger.error('Error stopping recording', e, stackTrace);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to stop recording'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      try {
        await _stopCameraStream();
        
        await _cameraController!.startVideoRecording();
        
        if (mounted) {
          setState(() => _isRecording = true);
        }
        
        AppLogger.info('Video recording started');
      } catch (e, stackTrace) {
        AppLogger.error('Error starting recording', e, stackTrace);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to start recording'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isPickerOpen) return; // Prevent multiple pickers
    _isPickerOpen = true;

    try {
      // Request permission
      final permissionResult = await AppPermissionHandler.requestPhotoLibraryPermission();
      if (!permissionResult.isGranted) {
        if (mounted) {
          _showPermissionDialog(
            'Photo Library Access Required',
            permissionResult.message ?? 'Please grant photo library access',
            permissionResult.isPermanentlyDenied,
          );
        }
        return;
      }

      // Show media type selection
      if (!mounted) return;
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

      XFile? pickedFile;
      
      if (result == 'image') {
        pickedFile = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          maxWidth: AppConstants.maxImageWidth,
          maxHeight: AppConstants.maxImageHeight,
        );
      } else {
        pickedFile = await _imagePicker.pickVideo(
          source: ImageSource.gallery,
        );
      }

      if (pickedFile == null) return;

      // Validate file
      final file = File(pickedFile.path);
      final validation = result == 'image'
          ? await FileValidator.validateImage(file)
          : await FileValidator.validateVideo(file);

      if (!validation.isValid && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validation.errorMessage ?? 'Invalid file'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MediaViewerScreen(
              mediaFile: file,
              isVideo: result == 'video',
            ),
          ),
        );
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error picking from gallery', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to open gallery'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _isPickerOpen = false;
    }
  }

  void _showPermissionDialog(String title, String message, bool isPermanent) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          if (isPermanent)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                AppPermissionHandler.openSettings();
              },
              child: const Text('Open Settings'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isPermanent ? 'Cancel' : 'OK'),
          ),
        ],
      ),
    );
  }

  void _retryInitialization() {
    _initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    
    // Stop camera stream before disposal (synchronous - don't await)
    try {
      if (_cameraController?.value.isStreamingImages ?? false) {
        _cameraController!.stopImageStream();
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error stopping camera stream in dispose', e, stackTrace);
    }
    
    // Dispose resources properly (memory leak fix)
    _ratTailTexture?.dispose();
    _cameraController?.dispose();
    _detectorService?.dispose();
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show loading state
    if (_isInitializing) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              const Text(
                'Initializing camera...',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );
    }

    // Show error state with retry
    if (_initializationError != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 64,
                ),
                const SizedBox(height: 20),
                Text(
                  _initializationError!,
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _retryInitialization,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Show camera view
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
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
            CameraPreview(_cameraController!),
            
            CustomPaint(
              key: ValueKey(_detections.length),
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
                  _buildVideoButton(),
                  _buildPhotoButton(),
                  _buildGalleryButton(),
                ],
              ),
            ),
            
            // Zoom indicator
            if (_currentZoom != _minZoom)
              Positioned(
                top: 150,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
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

  Widget _buildVideoButton() {
    return GestureDetector(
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
    );
  }

  Widget _buildPhotoButton() {
    return GestureDetector(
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
    );
  }

  Widget _buildGalleryButton() {
    return GestureDetector(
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
      textPainter.paint(canvas, Offset(rect.left, rect.top - 20));

      if (ratTailTexture != null && detection.tailSegment != null) {
        final tailRect = Rect.fromLTWH(
          detection.tailSegment!.left * size.width,
          detection.tailSegment!.top * size.height,
          detection.tailSegment!.width * size.width,
          detection.tailSegment!.height * size.height,
        );

        canvas.drawImageRect(
          ratTailTexture!,
          Rect.fromLTWH(
            0,
            0,
            ratTailTexture!.width.toDouble(),
            ratTailTexture!.height.toDouble(),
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
  bool shouldRepaint(DetectionOverlayPainter oldDelegate) {
    return detections != oldDelegate.detections;
  }
}
