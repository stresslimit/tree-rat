# Tree Rat 🐿️ → 🐀

A Flutter app that transforms squirrels into "tree rats" by detecting squirrels in real-time camera feed and replacing their fluffy tails with hairless rat tails.

## What It Does

Tree Rat is a camera overlay app that:
1. **Detects squirrels** in live camera feed using TensorFlow Lite
2. **Segments the squirrel's tail** from the detected animal
3. **Composites a rat-tail texture** over the fluffy tail in real-time
4. Works **cross-platform** via Flutter (iOS, Android, Web)

## Features

- Real-time camera feed processing
- On-device ML inference with TensorFlow Lite
- Live tail segmentation and texture replacement
- Cross-platform support

## Architecture

### Core Components

1. **Camera Screen** (`lib/screens/camera_screen.dart`)
   - Manages camera feed and preview
   - Orchestrates detection and rendering pipeline
   - Displays detection overlay

2. **Detector Service** (`lib/services/detector_service.dart`)
   - Handles TensorFlow Lite model loading and inference
   - Processes camera frames for squirrel detection
   - Estimates tail position from body bounding box

3. **Detection Result Model** (`lib/models/detection_result.dart`)
   - Data structure for detection output
   - Contains bounding box, confidence, and tail segment info

### Tech Stack

- **Flutter**: Cross-platform UI framework
- **Camera Plugin**: Access device camera
- **TensorFlow Lite**: On-device machine learning inference
- **Custom Painter**: Real-time canvas drawing for overlays

## Setup

### Prerequisites

- Flutter SDK 3.14.0 or higher
- Dart 3.14.0 or higher
- For iOS: Xcode 14+
- For Android: Android Studio with SDK 21+

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd tree_rat
```

2. Install dependencies:
```bash
flutter pub get
```

3. Run the app:
```bash
flutter run
```

### Permissions

The app requires camera permissions:

**iOS**: Add to `ios/Runner/Info.plist`:
```xml
<key>NSCameraUsageDescription</key>
<string>Tree Rat needs camera access to detect squirrels</string>
```

**Android**: Permissions are automatically handled via the camera plugin.

## MVP Status

This is a Minimum Viable Product (MVP) demonstrating the core concept:

✅ Camera feed integration  
✅ Real-time frame processing pipeline  
✅ Detection overlay rendering  
✅ Tail texture compositing  
⚠️  Simulated detection (needs production ML model)  
⚠️  Estimated tail segmentation (needs segmentation model)  

### Next Steps for Production

1. **Train/Integrate Detection Model**
   - Train a custom YOLO or SSD model on squirrel dataset
   - Convert to TensorFlow Lite format
   - Replace simulated detector with real inference

2. **Implement Tail Segmentation**
   - Train segmentation model (e.g., U-Net, DeepLab)
   - Segment tail specifically from detected squirrel
   - Improve tail boundary accuracy

3. **Enhance Texture Compositing**
   - Add realistic rat tail texture assets
   - Implement better blending algorithms
   - Add tail animation/movement tracking

4. **Optimize Performance**
   - Profile frame processing time
   - Implement frame skipping if needed
   - Optimize model size and inference speed

## Project Structure

```
tree_rat/
├── lib/
│   ├── main.dart                    # App entry point
│   ├── screens/
│   │   └── camera_screen.dart       # Main camera UI
│   ├── services/
│   │   └── detector_service.dart    # ML detection service
│   └── models/
│       └── detection_result.dart    # Detection data model
├── assets/
│   ├── models/                      # TFLite models (to be added)
│   └── images/                      # Texture assets
├── android/                         # Android-specific code
├── ios/                            # iOS-specific code
└── pubspec.yaml                    # Dependencies

```

## Contributing

This is a proof-of-concept project. To contribute:
1. Fork the repository
2. Create a feature branch
3. Submit a pull request

## License

MIT License - feel free to use this for your own squirrel-transforming needs!

## Disclaimer

No actual squirrels were harmed in the making of this app. Tree Rat is a fun AR experiment and not intended to cause distress to any wildlife. 🐿️❤️
