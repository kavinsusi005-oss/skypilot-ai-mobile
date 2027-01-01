# Build & Install Guide (Android APK & iOS)

## Prerequisites (Windows 11)

1. **Install Flutter SDK (stable):**
   - Download from https://docs.flutter.dev/get-started/install/windows/mobile
   - Extract to `C:\flutter` and add `C:\flutter\bin` to your Windows `PATH`.
2. **Verify toolchain:**
   ```powershell
   flutter doctor
   ```
   *(Android Studio & Android SDK were already detected on this laptop at `%LOCALAPPDATA%\Android\Sdk`.)*
   Accept licenses if prompted:
   ```powershell
   flutter doctor --android-licenses
   ```

## Build & Install Android APK

```powershell
cd "D:\Mini Proj\skypilot-ai-mobile"
flutter pub get
flutter analyze
flutter test

# Debug APK (quick install)
flutter build apk --debug

# Release APK (smaller & faster)
flutter build apk --release
```

Output path: `build\app\outputs\flutter-apk\app-release.apk`

Install onto a connected Android phone (USB debugging enabled):
```powershell
flutter install
# or
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

### Play Store Release Signing (Optional)
Create `android/key.properties` (git-ignored) and reference your upload keystore in `android/app/build.gradle.kts` before publishing.

## Build iOS App / IPA (Requires macOS + Xcode)

Flutter iOS builds must run on macOS with Xcode installed:

```bash
git clone https://github.com/kavinsusi005-oss/skypilot-ai-mobile.git
cd skypilot-ai-mobile
flutter pub get
cd ios && pod install && cd ..
flutter test

# Run on iOS Simulator
flutter run

# Build signed IPA for TestFlight / App Store
flutter build ipa --release
```

## Notes on Cleartext LAN Connections
- By default, Android allows HTTPS/WSS everywhere and HTTP/WS only to `localhost` / `10.0.2.2`.
- When pairing over home Wi-Fi without TLS yet, either enable **TLS/Tailscale HTTPS** (recommended) or add your PC's local IP inside `android/app/src/main/res/xml/network_security_config.xml`.
