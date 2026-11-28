import 'package:material_ui/material_ui.dart';
import 'package:camera/camera.dart';
import 'screens/camera_screen.dart';
import 'utils/app_logger.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    cameras = await availableCameras();
    AppLogger.info('Found ${cameras.length} camera(s)');
  } on CameraException catch (e, stackTrace) {
    AppLogger.error('Camera initialization error', e, stackTrace);
    cameras = [];
  } catch (e, stackTrace) {
    AppLogger.error('Unexpected error initializing cameras', e, stackTrace);
    cameras = [];
  }
  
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
