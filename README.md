# QWR XR Technical Test

Unity OpenXR navigation scene with a Flutter companion app connected over BLE.

## Repository Structure

```text
QWRXRTechnicalTest-LakshayKumar/
  unity/    Unity XR application
  flutter/  Flutter companion application
```

## Implemented Features

- Unity OpenXR scene with XR Origin, player, grid, and obstacles.
- Custom A* pathfinding in Unity.
- Flutter companion app scans for the Unity BLE peripheral named `QWR XR`.
- Flutter sends tapped destination cells to Unity.
- Unity moves the player along the computed path.
- Unity streams live player position back to Flutter.
- Unity sends grid obstacle data to Flutter, so the minimap reflects the Unity scene.
- Flutter displays the selected destination, computed path, obstacles, and live player marker.

## Device Setup

Use two Android devices:

- Unity app device: BLE peripheral/server, advertises as `QWR XR`.
- Flutter app device: BLE central/client, scans, connects, and sends destination commands.

Bluetooth must be enabled on both devices. On Android 12+, allow the Bluetooth permissions requested by both apps.

## Unity Setup

1. Open Unity Hub.
2. Add/open the project at:

```text
unity/
```

3. Open the main scene:

```text
unity/Assets/QWR/Scenes/MainScene.unity
```

4. Confirm Android is the active build target.
5. Build and install the Unity app on the XR/player Android device.

## Flutter Setup

From the Flutter app folder:

```powershell
cd flutter
flutter pub get
flutter build apk --debug
```

Install the generated APK on the companion Android phone:

```text
flutter/build/app/outputs/flutter-apk/app-debug.apk
```

## Demo Checklist

1. Start the Unity app on the Unity device.
2. Start the Flutter app on the companion phone.
3. Tap the filtered scan button in Flutter.
4. Select `QWR XR`.
5. Confirm Unity obstacles appear on the Flutter minimap.
6. Tap a destination cell on the minimap.
7. Press `Send Destination`.
8. Confirm Flutter shows the path and Unity moves the player.
9. Confirm the blue player marker updates live as the Unity player moves.

## Notes

- Flutter grid rows are displayed top-down, while Unity grid coordinates are bottom-up. The app converts Y coordinates at the BLE boundary.
- A single Unity cube can mark multiple minimap cells because obstacle cells are detected from collider coverage over the pathfinding grid.
- If the selected destination is blocked or unreachable, Flutter shows the latest path status from Unity.

