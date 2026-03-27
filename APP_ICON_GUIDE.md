# App Icon Setup Guide

## Quick Setup (Option 1: Use Online Icon Generator)

1. **Go to an icon generator**:
   - https://www.appicon.co/
   - https://icon.kitchen/
   - Or search "Flutter app icon generator"

2. **Create your icon**:
   - Use a red emergency/alert icon design
   - Recommended: Red circle with white cross/alert symbol
   - Size: 1024x1024 pixels

3. **Download the icon** and save as:
   - `assets/icon/app_icon.png` (1024x1024)
   - `assets/icon/app_icon_foreground.png` (1024x1024, transparent background)

4. **Generate icons**:
   ```bash
   flutter pub get
   flutter pub run flutter_launcher_icons
   ```

## Manual Setup (Option 2: Use Existing Icons)

If you already have icon files, place them in:
- `assets/icon/app_icon.png` (1024x1024)
- `assets/icon/app_icon_foreground.png` (1024x1024)

Then run:
```bash
flutter pub get
flutter pub run flutter_launcher_icons
```

## Simple Icon Design

For a Disaster SOS app, the icon should be:
- **Color**: Red (#D32F2F or #B71C1C)
- **Symbol**: Emergency cross, alert triangle, or SOS text
- **Style**: Simple, recognizable, works at small sizes

## After Adding Icons

1. Run: `flutter pub get`
2. Run: `flutter pub run flutter_launcher_icons`
3. Build: `flutter build apk --release`

---

**Note**: If you don't have an icon file yet, the app will use the default Flutter icon. You can add a custom icon later and rebuild.


