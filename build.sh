#!/bin/bash

echo "What would you like to do?"
echo "1) Flutter Clean + Pub Get"
echo "2) Flutter Clean + Pub Get + Build Release AppBundle (Next-Gen SDK)"
echo "3) Flutter Clean + Pub Get + Build Release APK (Next-Gen SDK)"
echo "4) Exit"
read -p "Enter your choice (1, 2, 3, or 4): " choice

case $choice in
  1)
    echo "🧹 Cleaning project..."
    flutter clean
    echo "📦 Getting packages..."
    flutter pub get
    echo "✅ Done!"
    ;;
  2)
    echo "🧹 Cleaning project..."
    flutter clean
    echo "📦 Getting packages..."
    flutter pub get
    echo "🚀 Building release appbundle (Next-Gen SDK)..."
    flutter build appbundle --release --dart-define=USE_NEXT_GEN_SDK=true
    if [ $? -eq 0 ]; then
      AAB_PATH="build/app/outputs/bundle/release/app-release.aab"
      CERT_INFO=$(keytool -printcert -jarfile "$AAB_PATH" 2>&1)
      if echo "$CERT_INFO" | grep -q "CN=Android Debug"; then
        echo "❌ ERROR: $AAB_PATH is signed with the Android Debug key!"
        exit 1
      fi
      echo "✅ Build complete!"
      echo "📦 AppBundle location: $AAB_PATH"
      echo "🔐 Release signing verified:"
      echo "$CERT_INFO" | grep -E "Owner:|SHA1:|SHA256:"
    else
      echo "❌ Build failed!"
      exit 1
    fi
    ;;
  3)
    echo "🧹 Cleaning project..."
    flutter clean
    echo "📦 Getting packages..."
    flutter pub get
    echo "🚀 Building release APK (Next-Gen SDK)..."
    flutter build apk --release --dart-define=USE_NEXT_GEN_SDK=true
    if [ $? -eq 0 ]; then
      APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
      CERT_INFO=$(keytool -printcert -jarfile "$APK_PATH" 2>&1)
      if echo "$CERT_INFO" | grep -q "CN=Android Debug"; then
        echo "❌ ERROR: $APK_PATH is signed with the Android Debug key!"
        exit 1
      fi
      echo "✅ Build complete!"
      echo "📦 APK location: $APK_PATH"
      echo "🔐 Release signing verified:"
      echo "$CERT_INFO" | grep -E "Owner:|SHA1:|SHA256:"
    else
      echo "❌ Build failed!"
      exit 1
    fi
    ;;
  4)
    echo "Exiting..."
    exit 0
    ;;
  *)
    echo "❌ Invalid choice! Please enter 1, 2, 3, or 4."
    ;;
esac
