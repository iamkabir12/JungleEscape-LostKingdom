# Test report

## Verified

- Godot 4.4.1 headless project import and launch.
- Automated smoke tests cover menu startup, start, lane/jump/slide input handlers, pause/resume, coin collection, shield consumption, character purchase, shop purchase, game over, restart, purchased supplies and 100 segment recycling iterations.
- Android debug export completed and APK signing verified with Android apksigner v1, v2 and v3.
- APK manifest inspection confirmed package `com.jungleescape.lostkingdom`, portrait orientation, ARM64 native code, target SDK 34 and no requested permissions.

## Limitations

The automated input tests invoke gesture handling directly. Physical touchscreen gestures, installation, rendering quality, audio output, real-device frame rate, thermal behavior and memory use have not been verified on Android hardware. Headless tests cannot assess visual quality or performance. The build is debug-signed for personal installation.
