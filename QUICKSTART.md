# Tree Rat - Quick Start for Device Testing

## Fastest Path to Your Phone (5 Minutes)

### Prerequisites
- Flutter installed ([flutter.dev/docs/get-started/install](https://docs.flutter.dev/get-started/install))
- iOS: Mac with Xcode, or Android: USB cable

### 1. Get the Code

**If GitHub repo exists:**
```bash
git clone https://github.com/stresslimit/tree-rat.git
cd tree-rat
```

**If using downloaded archive:**
```bash
tar -xzf tree_rat.tar.gz
cd tree_rat
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Connect Device
- **iOS**: Plug in iPhone, unlock, trust computer
- **Android**: Enable USB debugging in Developer Options, plug in

### 4. Run!
```bash
flutter run
```

That's it! The app will build, install, and launch on your device.

## First Launch

1. **Camera Permission** → Tap "Allow"
2. Point at anything (squirrels optional for MVP!)
3. Watch for green detection boxes and pink rat tail overlays

## Troubleshooting

**No devices found?**
```bash
flutter devices
```

**Build errors?**
```bash
flutter clean && flutter pub get && flutter run
```

**iOS signing issues?**
- Open `ios/Runner.xcworkspace` in Xcode
- Change bundle ID to `com.yourname.treerat`
- Select your Apple ID team in Signing & Capabilities

**Android permission issues?**
- Settings → Apps → Tree Rat → Permissions → Enable Camera

## What You're Seeing (MVP)

- ✅ Live camera feed
- ✅ Real-time detection overlay (simulated ~10%)
- ✅ Rat tail texture compositing
- ⚠️ Not detecting actual squirrels yet (needs ML model)

This demonstrates the full pipeline. Next phase: integrate real squirrel detection model!

---

**Full guide**: See `docs/device-testing-guide.md` in the agent store
