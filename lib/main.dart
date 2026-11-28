import 'package:material_ui/material_ui.dart';
import 'package:camera/camera.dart';
import 'screens/camera_screen.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  debugPrint('=== TREE RAT DEBUG v1.0.8 START ===');
  debugPrint('[MAIN] Initializing Flutter bindings...');
  
  try {
    WidgetsFlutterBinding.ensureInitialized();
    debugPrint('[MAIN] ✓ Flutter bindings initialized');
  } catch (e, stack) {
    debugPrint('[MAIN] ✗ FATAL: Flutter bindings failed: $e');
    debugPrint('[MAIN] Stack: $stack');
    rethrow;
  }
  
  // Get available cameras
  debugPrint('[MAIN] Requesting available cameras...');
  try {
    cameras = await availableCameras();
    debugPrint('[MAIN] ✓ Found ${cameras.length} camera(s)');
    for (var i = 0; i < cameras.length; i++) {
      debugPrint('[MAIN]   Camera $i: ${cameras[i].name} (${cameras[i].lensDirection})');
    }
  } catch (e, stack) {
    debugPrint('[MAIN] ✗ Camera initialization failed: $e');
    debugPrint('[MAIN] Stack: $stack');
    cameras = [];
  }
  
  debugPrint('[MAIN] Starting app...');
  try {
    runApp(const TreeRatApp());
    debugPrint('[MAIN] ✓ App started');
  } catch (e, stack) {
    debugPrint('[MAIN] ✗ FATAL: runApp failed: $e');
    debugPrint('[MAIN] Stack: $stack');
    rethrow;
  }
}

class TreeRatApp extends StatelessWidget {
  const TreeRatApp({super.key});

  @override
  Widget build(BuildContext context) {
    debugPrint('[APP] Building MaterialApp...');
    
    try {
      return MaterialApp(
        title: 'Tree Rat',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
          useMaterial3: true,
        ),
        home: const CameraScreen(),
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          debugPrint('[APP] ✓ MaterialApp built successfully');
          return child!;
        },
      );
    } catch (e, stack) {
      debugPrint('[APP] ✗ FATAL: MaterialApp build failed: $e');
      debugPrint('[APP] Stack: $stack');
      rethrow;
    }
  }
}
