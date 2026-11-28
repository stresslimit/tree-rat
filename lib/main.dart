import 'package:material_ui/material_ui.dart';
import 'package:camera/camera.dart';
import 'screens/camera_screen.dart';
import 'utils/app_logger.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Safe camera initialization with comprehensive error handling
  try {
    cameras = await availableCameras();
    try {
      AppLogger.info('Found ${cameras.length} camera(s)');
    } catch (logError) {
      // Logger failed - continue without logging
      print('Logger initialization issue: $logError');
    }
  } on CameraException catch (e, stackTrace) {
    try {
      AppLogger.error('Camera initialization error', e, stackTrace);
    } catch (logError) {
      print('Camera error: $e');
    }
    cameras = [];
  } catch (e, stackTrace) {
    try {
      AppLogger.error('Unexpected error initializing cameras', e, stackTrace);
    } catch (logError) {
      print('Unexpected error: $e');
    }
    cameras = [];
  }
  
  // Always run the app, even if camera initialization failed
  runApp(const TreeRatApp());
}

class TreeRatApp extends StatelessWidget {
  const TreeRatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tree Rat',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
        useMaterial3: true,
      ),
      home: const CameraScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
