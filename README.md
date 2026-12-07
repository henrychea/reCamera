<p align="center">
  <img src="docs/reCamera-icon-preview.png" width="128" height="128" alt="re:Camera app icon: dark obsidian camera lens with electric-blue optical arc and viewfinder brackets">
</p>

<h1 align="center">re:Camera</h1>

<p align="center">A native macOS menu bar studio utility for tuning USB (UVC) webcam settings with a live viewfinder, tactile controls, and automatic reapply on connect.</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-15.0%2B-0A0A0A?style=flat-square&logo=apple&logoColor=F0F0F2" alt="Requires macOS 15 Sequoia or later">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-4DA8FF?style=flat-square" alt="MIT license"></a>
  <img src="https://img.shields.io/badge/Swift-6.0-FFB800?style=flat-square&logo=swift&logoColor=0A0A0A" alt="Swift 6.0">
</p>

---

## Features

- **Adaptive studio layout**: Switch seamlessly between a compact vertical window and a side-by-side Studio Split layout (`≥ 820pt` wide).
- **Live viewfinder hero**: Dark cinema preview with a floating camera picker pill, Rule-of-Thirds grid overlay, mirror preview toggle, active resolution badge, and a transient live adjustment HUD toast.
- **Tactile, domain-specific controls**:
  - **Precision scrubbers** (Brightness, Contrast, Saturation, Sharpness, Gain) with `GET_DEF` default notches, double-click per-control reset, `Shift`-drag fine precision (`0.25×`), and Force Touch trackpad alignment haptics.
  - **White Balance Kelvin spectrum bar** with blackbody color gradient, live swatch dot, and inline `Auto` toggle.
  - **Logarithmic Exposure shutter ruler** with major stop ticks and inline `Auto` toggle.
  - **2D Pan/Tilt XY pad** with 4-way nudge buttons and one-click Center (falls back cleanly to a single-axis slider if only one axis is supported).
  - **Rotary Zoom lens dial** with vertical drag and quick-detent presets.
- **Reapply on connect**: Per-camera profiles autosave once adjustments settle and reapply automatically over USB whenever the camera is plugged in, even while running in the menu bar with no window open.
- **Native macOS menu bar & settings**: Dynamic Dock presence, menu bar status summary with quick `Reapply on Connect` toggle, and Settings for Launch at Login, Trackpad haptics, and hover-only viewfinder HUD.

## Limitations

- Only USB Video Class (UVC) cameras can be adjusted. Built-in MacBook cameras and Continuity Camera show the live preview with no adjustable settings.
- Unsupported controls and empty sections are hidden automatically per camera.
- Profiles are keyed by vendor ID, product ID, and serial number; identical cameras without unique serial numbers share one profile.
- Settings reapply only while re:Camera is running (enable **Launch at Login** in Settings to keep it active after restart).

## Building from Source

Prerequisites:

- macOS 15 Sequoia or later
- Xcode 26 or later (for the layered `.icon` app icon)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen):

  ```bash
  brew install xcodegen
  ```

Clone and generate the Xcode project:

```bash
git clone https://github.com/henrychea/reCamera.git
cd reCamera
xcodegen generate
```

### Build and Install Locally (Ad-Hoc Signed)

```bash
xcodebuild -project CamControl.xcodeproj -scheme CamControl -configuration Release \
    -destination 'platform=macOS' -derivedDataPath build/release \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="-" DEVELOPMENT_TEAM="" build

rm -rf /Applications/reCamera.app
ditto build/release/Build/Products/Release/reCamera.app /Applications/reCamera.app
```

### Run Unit Tests

```bash
xcodebuild test -project CamControl.xcodeproj -scheme CamControlTests \
    -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO
```

Tests run headlessly without camera hardware.

## Based On

re:Camera is a hard fork of [CamControl](https://github.com/manuelbl/CamControl) by **Manuel Bleichenbacher**, licensed under the MIT License. The core USB/UVC control engine (`CamControl/UVC`), persistence model (`ProfileStore`, `ReapplyService`), and unit test foundation originate from CamControl; re:Camera redesigns the UI/UX, iconography, and studio controls.

## Documentation

- [docs/design.md](docs/design.md): studio UI/UX redesign specification
- [docs/spec.md](docs/spec.md): functional specification and UVC design decisions
- [CONTEXT.md](CONTEXT.md): domain glossary
- [docs/adr/](docs/adr/): architecture decision records
- [RELEASING.md](RELEASING.md): signed, notarized DMG release workflow

## License

[MIT](LICENSE)
