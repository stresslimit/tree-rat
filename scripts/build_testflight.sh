#!/bin/bash
set -e

# Tree Rat - TestFlight Build & Upload Script
# This script builds and uploads the iOS app to TestFlight

echo "🐿️ Tree Rat - TestFlight Deployment"
echo "===================================="
echo ""

# Check for required environment variables
if [ -z "$ASC_ISSUER_ID" ] || [ -z "$ASC_KEY_ID" ] || [ -z "$ASC_KEY_PATH" ]; then
    echo "❌ Error: Required environment variables not set"
    echo ""
    echo "Please set:"
    echo "  ASC_ISSUER_ID     - App Store Connect Issuer ID"
    echo "  ASC_KEY_ID        - App Store Connect Key ID"
    echo "  ASC_KEY_PATH      - Path to .p8 key file"
    echo "  BUNDLE_ID         - App Bundle ID (optional)"
    echo ""
    echo "Example:"
    echo "  source ~/tree_rat_secrets.env"
    echo "  ./scripts/build_testflight.sh"
    exit 1
fi

# Set bundle ID if provided
BUNDLE_ID="${BUNDLE_ID:-com.treerat.tree-rat}"
echo "📦 Bundle ID: $BUNDLE_ID"
echo ""

# Verify .p8 key file exists
if [ ! -f "$ASC_KEY_PATH" ]; then
    echo "❌ Error: API key file not found at: $ASC_KEY_PATH"
    exit 1
fi

echo "✅ Credentials verified"
echo ""

# Step 1: Update Bundle ID in project
echo "🔧 Step 1: Updating Bundle ID..."
cd "$(dirname "$0")/.."

# Update bundle ID in project.pbxproj
if [ -f "ios/Runner.xcodeproj/project.pbxproj" ]; then
    # Backup original
    cp ios/Runner.xcodeproj/project.pbxproj ios/Runner.xcodeproj/project.pbxproj.backup
    
    # Replace bundle ID (careful - only in PRODUCT_BUNDLE_IDENTIFIER lines)
    sed -i.tmp "s/PRODUCT_BUNDLE_IDENTIFIER = .*;/PRODUCT_BUNDLE_IDENTIFIER = $BUNDLE_ID;/" ios/Runner.xcodeproj/project.pbxproj
    rm ios/Runner.xcodeproj/project.pbxproj.tmp
    
    echo "✅ Bundle ID updated"
else
    echo "⚠️  Warning: Could not find project.pbxproj"
fi
echo ""

# Step 2: Clean previous builds
echo "🧹 Step 2: Cleaning previous builds..."
flutter clean
echo "✅ Clean complete"
echo ""

# Step 3: Get dependencies
echo "📦 Step 3: Getting dependencies..."
flutter pub get
echo "✅ Dependencies ready"
echo ""

# Step 4: Build release IPA
echo "🔨 Step 4: Building iOS release IPA..."
echo "This may take 5-10 minutes..."
echo ""

flutter build ipa --release --export-options-plist=ios/ExportOptions.plist

if [ $? -ne 0 ]; then
    echo "❌ Build failed!"
    exit 1
fi

IPA_PATH="build/ios/ipa/tree_rat.ipa"

if [ ! -f "$IPA_PATH" ]; then
    echo "❌ IPA file not found at: $IPA_PATH"
    exit 1
fi

echo "✅ Build complete: $IPA_PATH"
echo ""

# Step 5: Validate IPA
echo "🔍 Step 5: Validating IPA..."
IPA_SIZE=$(du -h "$IPA_PATH" | cut -f1)
echo "   IPA size: $IPA_SIZE"

# Check if IPA is reasonable size (should be > 20MB, < 500MB)
IPA_SIZE_BYTES=$(stat -f%z "$IPA_PATH" 2>/dev/null || stat -c%s "$IPA_PATH" 2>/dev/null)
if [ "$IPA_SIZE_BYTES" -lt 20000000 ]; then
    echo "⚠️  Warning: IPA seems very small ($IPA_SIZE). Build may be incomplete."
fi
echo "✅ Validation passed"
echo ""

# Step 6: Upload to App Store Connect
echo "📤 Step 6: Uploading to App Store Connect..."
echo "This may take 5-10 minutes depending on connection..."
echo ""

# Use xcrun altool to upload
xcrun altool --upload-app \
    --type ios \
    --file "$IPA_PATH" \
    --apiKey "$ASC_KEY_ID" \
    --apiIssuer "$ASC_ISSUER_ID" \
    --verbose

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Upload successful!"
    echo ""
    echo "🎉 Build uploaded to App Store Connect"
    echo ""
    echo "Next steps:"
    echo "1. Wait 10-30 minutes for Apple to process the build"
    echo "2. Check App Store Connect → TestFlight"
    echo "3. Build will appear as 'Processing' then 'Ready to Test'"
    echo "4. Add testers in TestFlight → Internal Testing"
    echo "5. Testers receive invite email"
    echo ""
    echo "🔗 App Store Connect: https://appstoreconnect.apple.com/"
else
    echo ""
    echo "❌ Upload failed!"
    echo ""
    echo "Troubleshooting:"
    echo "- Verify credentials are correct"
    echo "- Check API key has App Manager or Admin access"
    echo "- Ensure Bundle ID matches App Store Connect"
    echo "- Check network connection"
    exit 1
fi
