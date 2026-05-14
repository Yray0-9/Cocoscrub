# COCOSCRUB App Icon Customization Guide

## Current Status
✅ App name changed to "COCOSCRUB" (shows on home screen)
✅ Launch screen uses COCOSCRUB green color (#2D6A4F)
✅ App keeps the tractor/agriculture icon in UI screens

## To Customize the App Icon (Home Screen Icon)

### Option 1: Quick Online Generator (Recommended)
1. Go to: https://icon.kitchen/ or https://appicon.co/
2. Upload a 1024x1024 image with:
   - Green background (#2D6A4F)
   - White tractor or "A" symbol
   - Text: "COCOSCRUB"
3. Download the generated Android icons
4. Replace files in: `android/app/src/main/res/mipmap-*/ic_launcher.png`

### Option 2: Manual Creation
1. Create icon images at these sizes:
   - mipmap-mdpi: 48x48
   - mipmap-hdpi: 72x72
   - mipmap-xhdpi: 96x96
   - mipmap-xxhdpi: 144x144
   - mipmap-xxxhdpi: 192x192

2. Name them `ic_launcher.png`

3. Place in respective folders:
   ```
   android/app/src/main/res/mipmap-mdpi/ic_launcher.png
   android/app/src/main/res/mipmap-hdpi/ic_launcher.png
   android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
   android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
   android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
   ```

### Option 3: Use Flutter Launcher Icons Package
1. Create your icon image: `assets/icons/app_icon.png` (1024x1024)

2. Add to `pubspec.yaml`:
```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icons/app_icon.png"
  adaptive_icon_background: "#2D6A4F"
```

3. Run: `flutter pub run flutter_launcher_icons`

## Design Recommendations
- Background: COCOSCRUB Green (#2D6A4F)
- Foreground: White or Orange (#FF6B35)
- Symbol: Tractor, Leaf, or stylized "A"
- Keep it simple and recognizable at small sizes

## After Changes
Run: `flutter clean && flutter run` to see the new icon
