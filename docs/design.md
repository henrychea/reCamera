# CamControl — Modern Apple UI/UX Redesign Specification

## 1. Design Vision & Principles

CamControl transitions from a basic macOS System Settings form into a **native macOS Studio Utility** inspired by Apple’s modern visual language (macOS 15 Sequoia + macOS 26 Liquid Glass readiness, Control Center, Final Cut Pro, and iOS Camera Pro controls).

### Core Principles
1. **Viewfinder First**: The live camera feed is the hero. Chrome stays translucent and quiet; adjustments surface transient HUD feedback so the user watches the video, not the sliders.
2. **Tactile, Domain-Specific Controls**: Replace generic `NSSlider` bars and checkboxes with purpose-built controls — a blackbody Kelvin spectrum bar for White Balance, a logarithmic shutter ruler for Exposure, a 2D Pan/Tilt XY pad, a rotary lens dial for Zoom, and precision detent scrubbers for image tone.
3. **Hardware Truth Preserved**: Every visual upgrade honors CamControl’s existing UVC architecture — native integer ranges (`GET_MIN`/`GET_MAX`/`GET_RES`/`GET_DEF`), coalesced FIFO writes, 500ms settle read-back, no numeric text entry fields, and strict hide-unsupported behavior.
4. **Native Apple Craft**: Use SF Symbols 6, system semantic materials, continuous corner radii, tabular monospaced digits with `.contentTransition(.numericText())`, Force Touch trackpad haptic detents, and full Light/Dark mode parity.
5. **Zero Bloat**: No fake presets, no custom color themes, no non-Apple skeuomorphism. Every pixel serves fast, accurate camera tuning.

---

## 2. Visual Language & Design Tokens

### 2.1 Surfaces & Materials
| Element | Light Mode | Dark Mode | Material / Styling |
| :--- | :--- | :--- | :--- |
| Window canvas | `NSColor.windowBackgroundColor` | `NSColor.windowBackgroundColor` | `.ultraThinMaterial` backdrop with unified titlebar |
| Inspector cards | Elevated translucent card | Elevated translucent card | `.regularMaterial` (macOS 15) / `.glassEffect(.regular, in: .rect(cornerRadius: 14))` (macOS 26+) + `0.5pt` `.primary.opacity(0.08)` inner stroke |
| Viewfinder frame | Pure dark cinema surface `#0D0D0F` | Pure dark cinema surface `#0D0D0F` | Always dark (`colorScheme(.dark)`), `12pt` continuous corner radius, `1pt` `.white.opacity(0.10)` inner hairline |
| Floating viewfinder pills | Frosted dark glass | Frosted dark glass | `.ultraThinMaterial` with `.environment(\.colorScheme, .dark)`, `Capsule()` shape |
| Control track (inactive) | `.primary.opacity(0.08)` | `.primary.opacity(0.12)` | `Capsule()` or `RoundedRectangle(cornerRadius: 8, style: .continuous)` |
| Control fill (active) | `.accentColor` (or semantic tint) | `.accentColor` (or semantic tint) | Smooth gradient or solid semantic fill |
| Default-value notch | `.primary.opacity(0.35)` | `.white.opacity(0.45)` | `2pt × 8pt` capsule tick at `GET_DEF` position |

### 2.2 Typography
- **Section Headers**: `.subheadline.weight(.semibold)` with leading SF Symbol, `.secondary` foreground (12pt).
- **Control Labels**: `.body.weight(.medium)` (13pt), single line, left-aligned.
- **Live Readouts**: `.callout.monospacedDigit()` with `.fontDesign(.rounded)` (12.5pt), right-aligned, `.contentTransition(.numericText())`.
- **HUD Toast Readout**: `.title3.weight(.semibold).monospacedDigit().fontDesign(.rounded)` (17pt) over frosted dark glass.
- **Metadata Badges** (resolution, aspect, status): `.caption2.weight(.medium).monospacedDigit()` (10.5pt).

### 2.3 Spacing & Corner Radii
- **Outer window padding**: `14pt`
- **Card spacing**: `12pt` vertical gap between section cards
- **Card internal padding**: `12pt` horizontal, `10pt` vertical
- **Row spacing inside cards**: `10pt` with subtle `0.5pt` inset hairlines (`leading: 36pt`)
- **Corner radii (all `.continuous`)**:
  - Viewfinder: `12pt`
  - Section cards: `14pt`
  - Scrubber tracks & 2D pad: `8pt` / `10pt`
  - Pills / Auto toggles: `Capsule()`

---

## 3. Complete SF Symbols 6 Map

All icons use `.symbolRenderingMode(.hierarchical)` by default unless noted.

### 3.1 Section Headers
| Group (`ControlGroup`) | SF Symbol | Rendering |
| :--- | :--- | :--- |
| Exposure & Color | `camera.aperture` | Hierarchical, `.orange` / `.primary` |
| Image | `slider.horizontal.below.sun.max` | Hierarchical |
| Framing | `viewfinder` | Hierarchical |

### 3.2 Individual Controls (`ControlID`)
| Control | SF Symbol | Active / Semantic Accent |
| :--- | :--- | :--- |
| Exposure (Auto / Time) | `timer` (manual) / `a.circle.fill` (auto badge) | `.orange` |
| Gain | `dial.medium` | `.yellow` |
| Backlight Compensation | `sun.haze.fill` | `.amber` / `.orange` |
| Anti-flicker | `waveform.path` | `.accentColor` |
| White Balance (Auto / Temp) | `thermometer.sun` | Physical Kelvin gradient (`#FF9F43` → `#FFFFFF` → `#74B9FF`) |
| Brightness | `sun.max.fill` | `.accentColor` |
| Contrast | `circle.lefthalf.filled` | `.accentColor` |
| Saturation | `drop.halffull` | `.pink` / `.accentColor` |
| Sharpness | `triangle.lefthalf.filled` | `.accentColor` |
| Zoom | `plus.magnifyingglass` | `.accentColor` |
| Pan / Tilt (2D Pad) | `move.3d` (or `arrow.up.and.down.and.arrow.left.and.right`) | `.accentColor` |
| Pan (single axis fallback) | `arrow.left.and.right` | `.accentColor` |
| Tilt (single axis fallback) | `arrow.up.and.down` | `.accentColor` |

### 3.3 Chrome, Viewfinder HUD, Empty States & Footer
| Element | SF Symbol | Notes |
| :--- | :--- | :--- |
| USB Camera (controllable) | `web.camera.fill` | Green status dot when live |
| Built-in / Unsupported Camera | `laptopcomputer` or `video.fill` | Neutral gray dot |
| Camera Picker Chevron | `chevron.up.chevron.down` | Inside floating glass pill |
| Rule-of-Thirds Grid Toggle | `grid` | Viewfinder HUD |
| Mirror Preview Toggle | `arrow.left.and.right.righttriangle.left.righttriangle.right` | Preview-only horizontal flip |
| Reapply on Connect | `arrow.trianglehead.2.clockwise.rotate.90` | Animates `.symbolEffect(.rotate)` briefly when toggled on |
| Reset to Defaults | `arrow.counterclockwise` | Footer action |
| Per-Control Reset Hint | `arrow.uturn.backward` | Subtle hover button on modified controls |
| No Camera Connected | `video.slash.fill` | Empty preview |
| Camera Access Denied/Restricted | `lock.shield.fill` | Empty preview |
| No Adjustable Settings | `slider.horizontal.3` | Centered `ContentUnavailableView` |
| Menu Bar Icon | `web.camera` (or existing `StatusIcon`) | Template monochrome |

---

## 4. Window Architecture & Adaptive Layout

### 4.1 Window Chrome
- Use `.windowStyle(.hiddenTitleBar)` or `.windowToolbarStyle(.unifiedCompact)` so the top chrome merges cleanly with the window surface.
- Retain `WindowAccessor` frame autosave (`CamControlMain`) and `DockPresence` dynamic regular/accessory switching.

### 4.2 Two Responsive Layout Modes
Instead of a rigid 560pt-only column, support smooth resizing across two layouts:

1. **Compact Vertical Mode** (`width: 560pt ..< 820pt`, default `580pt × 780pt`, min `520pt × 580pt`):
   - **Top (Pinned)**: Live Viewfinder Hero with floating Camera Picker pill and HUD toggles.
   - **Middle (Scrollable)**: Glass section cards (`Exposure & Color`, `Image`, `Framing`), or centered `ContentUnavailableView` when `emptyState != nil`.
   - **Bottom (Pinned)**: Translucent footer bar with Reapply toggle, autosave status, and Reset button.

2. **Wide Studio Split Mode** (`width: 820pt ... 1280pt`):
   - **Left Pane (Flexible, min 460pt)**: Full-height cinema canvas with centered aspect-fitted Live Viewfinder + floating HUD pills.
   - **Right Pane (Fixed `340pt` width)**: Scrollable glass inspector cards + pinned translucent footer at the bottom of the inspector column.
   - Benefit: Users with large monitors can see a large live preview side-by-side with all controls visible at once without vertical scrolling.

```
┌────────────────────────────────────────────────────────┐
│ ● ● ●                                        CamControl│
├────────────────────────────────────────────────────────┤
│ ┌────────────────────────────────────────────────────┐ │
│ │ [● Dell Webcam WB7022 ⌄]       [⊞] [⇄] [1080p]    │ │
│ │                                                    │ │
│ │                 LIVE VIDEO FEED                    │ │
│ │                                                    │ │
│ │              ┌────────────────────┐                │ │
│ │              │ ☀ Brightness  64%  │  ← HUD Toast   │ │
│ │              └────────────────────┘                │ │
│ └────────────────────────────────────────────────────┘ │
│                                                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │ ◉ Exposure & Color                               │  │
│  │  Exposure       [Auto | Manual]   1/120 s        │  │
│  │  | · · · | · · · | · ▲ · | · · · |               │  │
│  │  White Balance  [Auto | Manual]   4,200 K  ●     │  │
│  │  [═══════ warm ────●──── cool ═══════════]       │  │
│  │  Gain           [██████████░░░|░░░░]  62%        │  │
│  │  Backlight Comp.                         ( ◉)    │  │
│  │  Anti-flicker               [Off|50Hz|60Hz]      │  │
│  └──────────────────────────────────────────────────┘  │
│                                                        │
│  ┌──────────────────────────────────────────────────┐  │
│  │ ◧ Framing                                        │  │
│  │  ┌──────────────┐   ┌─────────────────────────┐  │  │
│  │  │      ╭─╮     │   │      +   │   ↑          │  │  │
│  │  │     │1.4×│   │   │    ──┼───●───┼──        │  │  │
│  │  │      ╰─╯     │   │      -   │   ↓          │  │  │
│  │  │  [1×][1.5×]  │   │  Pan +12° · Tilt -4°  ↺ │  │  │
│  │  └──────────────┘   └─────────────────────────┘  │  │
│  └──────────────────────────────────────────────────┘  │
├────────────────────────────────────────────────────────┤
│  ( ◉) ↻ Reapply on connect · Saved    [↺ Reset All]   │
└────────────────────────────────────────────────────────┘
```

---

## 5. Viewfinder Hero & Floating HUD

### 5.1 Camera Picker Pill (Top-Left)
- Replaces the standalone `LabeledContent("Camera")` form row, saving ~48pt of vertical height and tying camera selection directly to the video feed.
- Styled as a frosted dark `Menu` capsule:
  - Leading status dot: green (`#30D158`) if live & controllable, gray if built-in/unsupported, red/amber if access denied.
  - Camera name (`.callout.weight(.medium)`, truncated middle if long).
  - Trailing `chevron.up.chevron.down` icon.
- Menu lists all `model.cameras` with SF Symbol badges distinguishing USB controllable cameras (`web.camera.fill`) from built-in/unsupported cameras (`laptopcomputer`).

### 5.2 Viewfinder Utility Cluster (Top-Right)
- Appears cleanly on hover (always subtly visible at `0.65` opacity when active, `1.0` on hover):
  - **Rule-of-Thirds Grid** (`grid`): Toggles a subtle `0.5pt` white 3×3 framing overlay (`opacity: 0.30`) for aligning webcam composition. View-only, not persisted to hardware.
  - **Mirror Preview** (`arrow.left.and.right.righttriangle.left.righttriangle.right`): Flips the `CameraPreview` horizontally (`scaleEffect(x: -1, y: 1)`) for natural mirror-like self-framing. View-only.
  - **Resolution / Aspect Badge**: Non-interactive glass pill displaying active format dimensions (e.g., `1920×1080`) read from `AVCaptureDevice.Format`.

### 5.3 Live Adjustment HUD Toast (Bottom-Center)
- Appears while the user actively drags any slider, dial, or XY pad, and fades out `650ms` after pointer release.
- Displays: `[SF Symbol] [Control Name]  [Formatted Value]` (e.g., `thermometer.sun White Balance  4,800 K`).
- Lets the user watch their face/scene in the viewfinder while adjusting exposure, color, or framing.

---

## 6. Modern Knobs & Custom Controls Specification

All custom controls are pure SwiftUI (`Canvas` / `GeometryReader` + `DragGesture(minimumDistance: 0)`) with full accessibility (`accessibilityAdjustableAction`, `accessibilityValue`, keyboard focus). Every control still writes native `Int64` values via `AppModel.setValue(_:for:)`.

### 6.1 `PrecisionSlider` (Brightness, Contrast, Saturation, Sharpness, Gain)
Replaces standard `Slider` with a tactile Control Center-style capsule scrubber.

- **Anatomy**:
  - **Header line** (or compact single-row inline): SF Symbol + Control label on left; modified-dot / hover per-control reset button (`arrow.uturn.backward`) + tabular readout (`50%`) on right.
  - **Track (`26pt` tall capsule)**:
    - Background fill: subtle translucent groove.
    - Active fill: smooth capsule fill from left edge (or from center for signed/bipolar controls) to current thumb position.
    - **Default notch**: a `2pt × 10pt` vertical marker placed at `sliderPosition(of: range.default)`.
    - **Thumb**: crisp `20pt` circular knob (or `4pt × 16pt` pill handle inside the bar) with soft drop shadow; scales subtly (`1.06×`) on press.
- **Interactions**:
  - **Click or drag** anywhere on the track to scrub immediately.
  - **Shift-drag** (or Option-drag): engages **Fine Precision Mode** (`0.25×` delta scaling) with a subtle `FINE` micro-badge next to the readout.
  - **Double-click** on the track or readout: resets that single control to `range.default`.
  - **Haptic feedback**: Fires `NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)` when crossing `range.default` or track endpoints.
  - **Keyboard**: Focusable; Left/Right arrows step by `max(range.resolution, 1)` (or 1% of range if resolution is tiny); Shift+Arrow steps by `5×`.

### 6.2 `KelvinSpectrumSlider` (White Balance Auto Pair)
Replaces the plain checkbox + gray slider with a purpose-built color-temperature control.

- **Auto/Manual Switch**:
  - Inline compact **Segmented Pill** (`Auto` | `Manual`) or a modern tintable `Auto` capsule toggle (`a.circle.fill` + `"Auto"`) on the control header row.
  - When `Auto` is ON:
    - Spectrum track dims to `0.40` opacity and becomes non-interactive (preserving the spec’s "disabled but visible" rule).
    - Readout displays the last-read Kelvin value with a subtle `AUTO` pill tag.
- **Spectrum Track**:
  - Horizontal `LinearGradient` mapped to approximate blackbody temperatures across the camera’s `range.minimum...range.maximum` (e.g., `2800K` warm amber `#FFB35C` → `4500K` soft neutral `#FFF5E4` → `5600K` daylight white `#FFFFFF` → `6500K+` cool sky `#9EC5FF`).
  - Crisp ringed circular thumb filled with the interpolated color at the current Kelvin value.
  - Default-value (`GET_DEF`) tick notch + double-click to reset to default Kelvin.
  - Live `8pt` color-swatch dot beside the `4,200 K` readout.

### 6.3 `ExposureDialControl` (Exposure Auto Pair)
Replaces the logarithmic plain slider with an Apple Camera-inspired **Logarithmic Shutter Ruler**.

- **Auto/Manual Switch**: Same modern `Auto` capsule toggle as White Balance.
- **Logarithmic Ruler Track (`36pt` tall)**:
  - Drawn with SwiftUI `Canvas`: vertical tick marks spaced logarithmically across `sliderBounds` (major ticks at standard shutter stops like `1/1000`, `1/250`, `1/60`, `1/30`, `1/15`, minor ticks between).
  - Highlighted amber/orange needle indicator at current position + subtle fill behind it.
  - Small stop labels beneath major ticks (`1/500`, `1/60`, `1/15`) in `9pt` `.tertiary` monospaced text.
  - Default notch (`GET_DEF`) marked with a small triangle above the ruler.
  - Drag anywhere on the ruler to scrub smoothly along the logarithmic curve, snapping to `GET_RES` via `ControlUIState.value(atSliderPosition:)`.
  - Shift-drag for fine precision; double-click to reset to default; haptic detent on major shutter stops and `GET_DEF`.

### 6.4 `PanTiltPad` (2D Framing Joystick)
When a camera supports **both** `pan` and `tilt`, collapse the two separate rows into a single interactive 2D framing pad inside the `Framing` card (side-by-side with the Zoom Rotary Dial when Zoom is also supported!).

- **Anatomy**:
  - `16:10` or square translucent pad (`150pt` height) with subtle grid lines, center crosshair (`0°, 0°`), and soft radial vignette.
  - Draggable glowing puck showing the current `(pan, tilt)` vector, with a faint tether line from center to puck.
  - **4-way micro-nudge buttons** (`chevron.up/down/left/right`) on hover at the pad edges for precise step adjustments.
  - **Footer strip under pad**: `Pan +12° · Tilt -4°` tabular readout + compact `Center` (`scope`) button that resets both axes to `GET_DEF` (or `0°`).
- **Hardware Mapping**:
  - Dragging updates both `.pan` and `.tilt` via `AppModel.setValue` (existing `USBCameraService` coalescing handles the `PanTiltAbsolute` SInt32 tuple cleanly; optionally add a combined `setPanTilt(pan:tilt:)` method on `AppModel` to send one tuple write instead of two sequential read-modify-writes).
  - Double-click on pad snaps to center/default.
  - Haptic `.alignment` detent when crossing the horizontal (`Tilt = 0°`) or vertical (`Pan = 0°`) axis.
- **Fallback**: If a camera exposes only Pan or only Tilt (not both), render a standard center-origin `PrecisionSlider`.

### 6.5 `ZoomKnobControl` (Rotary Lens Dial)
For `ControlID.zoom`, provide a tactile **Rotary Lens Knob** inspired by camera lens rings and macOS Pro Audio knobs.

- **Anatomy**:
  - Circular `84pt` brushed/frosted glass dial with a `270°` outer progress arc (`-135°` to `+135°`), tick marks around the perimeter, and a crisp indicator dot on the rotating bezel.
  - Center readout shows percentage (`100%` or `0%–100%` per existing `DisplayUnit.percent`) in bold rounded monospaced digits.
  - Below the knob: **3 quick-detent pills** mapped to `Min`, `50%`, and `Max` (or `Default`, `Mid`, `Max`) for one-click framing jumps.
- **Interaction**:
  - **Vertical drag** (standard pro-audio/video knob ergonomics: drag up to zoom in, drag down to zoom out — far easier with a trackpad/mouse than tracing a circle!) plus optional scroll-wheel support when hovered.
  - Shift-drag for fine precision; double-click knob to reset to `GET_DEF`.
  - Pairs naturally in a 2-column horizontal tile inside the **Framing** card: `[ZoomKnobControl | PanTiltPad]`. If only Zoom is supported (no Pan/Tilt), `ZoomKnobControl` can render in a compact horizontal strip with its rotary dial on the left and a linear zoom track + quick-detent pills on the right.

### 6.6 Modern Toggles & Segmented Controls
- **Backlight Compensation (`ToggleControlRow`)**:
  - Leading SF Symbol (`sun.haze.fill`), title, and native macOS `.switch` toggle (`.controlSize(.small)`).
- **Anti-flicker (`SegmentedControlRow`)**:
  - Leading SF Symbol (`waveform.path`), title, and a custom or native pill segmented control (`Off` · `50 Hz` · `60 Hz` · optional `Auto`) with animated selection background (`matchedGeometryEffect`).

---

## 7. Footer, Autosave Feedback & Menu Bar

### 7.1 Translucent Footer Bar
- **Left**:
  - Compact `.switch` toggle (replacing the old checkbox) with `arrow.trianglehead.2.clockwise.rotate.90` icon and `"Reapply on connect"` label.
  - Subtle inline status pill when enabled:
    - Shows `"Saved"` (with green checkmark `checkmark.circle.fill` in `.secondary`) once settled.
    - Briefly transitions to `"Saving…"` while the 500ms settle timer is pending.
- **Right**:
  - `"Reset All"` button (`arrow.counterclockwise`, `.bordered` / `.glass` style).
  - Disabled automatically when `!model.showsControls` OR when every supported control is already at its hardware default (`!model.hasModifiedControls`), giving instant visual feedback on whether settings are customized.
  - Retains the existing destructive confirmation `.alert` before resetting hardware.

### 7.2 Menu Bar Extra Enhancement
- Keep `MenuBarExtra` lightweight and native:
  - Header showing active camera name + Reapply status (`Dell Webcam WB7022 · Auto-reapply On`).
  - Quick actions with SF Symbols:
    - `Show CamControl` (`macwindow`)
    - `Reapply on Connect` toggle (for active controllable camera)
    - `Settings…` (`gearshape`)
    - `About CamControl` (`info.circle`)
    - `Quit CamControl` (`power`)

### 7.3 Settings Window (`SettingsView.swift`)
- Keep the clean grouped `Form`, adding a leading SF Symbol (`power.circle.fill` / `arrow.up.forward.app`) to the Launch at Login row and an optional **"Haptic detents on Trackpad"** toggle (on by default) and **"Show viewfinder HUD on hover only"** toggle.

---

## 8. Accessibility & Keyboard Ergonomics

- **Full Keyboard Control**:
  - Every custom scrubber, ruler, knob, and 2D pad implements `.focusable()`, `.accessibilityElement()`, `.accessibilityLabel(...)`, `.accessibilityValue(state.displayText)`, and `.accessibilityAdjustableAction`.
  - Arrow keys adjust focused controls by `GET_RES`; `Shift + Arrow` steps by `5×`; `Delete` / `Backspace` resets focused control to `GET_DEF`.
- **System Preferences Compliance**:
  - `@Environment(\.accessibilityReduceMotion)`: disables spring/bounce transitions and `.symbolEffect` animations.
  - `@Environment(\.accessibilityReduceTransparency)`: replaces `.ultraThinMaterial` / glass cards with opaque semantic `NSColor.controlBackgroundColor` surfaces.
  - Dynamic Type: layouts expand gracefully without clipping readouts.

---

## 9. Codebase Impact & Implementation Plan

The redesign preserves all existing UVC, `ProfileStore`, `ReapplyService`, and `CamControlTests` contracts. Only small, additive UI-facing helpers are needed in the model layer.

### 9.1 Minimal Model Additions
1. **`CamControl/Model/ControlUIState.swift`**:
   - Add `var defaultSliderPosition: Double?` (maps `range.default` through `sliderPosition(of:)`).
   - Add `var isAtDefault: Bool` (`range.map { value == $0.default } ?? true`).
2. **`CamControl/App/AppModel.swift`**:
   - Add `var hasModifiedControls: Bool` (true if any supported control has `!isAtDefault`).
   - Add `var isSavingPending: Bool` (reflects `settleTask != nil && reapplyOnConnect` for the subtle `"Saving…"` footer indicator).
   - Add `func resetControl(_ id: ControlID)` (writes `range.default` via `setValue` for single-control double-click reset).
   - Add `func setPanTilt(pan: Int64, tilt: Int64)` (optional optimization for smooth 2D pad dragging).
   - Add `var activeAdjustment: ControlID?` (transient state driving the Viewfinder HUD Toast while dragging).
3. **`CamControl/Preview/CameraPreview.swift`**:
   - Expose `private(set) var dimensions: CGSize?` alongside `aspectRatio` on `PreviewSession` so the viewfinder badge can display `1920×1080` or `1080p`.

### 9.2 Proposed File Structure (`CamControl/UI/`)
```
CamControl/UI/
├── DesignSystem.swift          # Color tokens, glass/material modifiers, Haptics helper, SF Symbol mapping
├── WindowChrome.swift          # Updated WindowMetrics (compact + wide split breakpoints)
├── ViewfinderView.swift        # Hero preview, floating camera pill, grid/mirror toggles, live HUD toast
├── ControlSectionsView.swift   # Glass section cards + adaptive Framing layout (Zoom + Pan/Tilt)
├── Controls/
│   ├── PrecisionSlider.swift       # Control Center capsule scrubber + default notch + Shift fine mode
│   ├── KelvinSpectrumSlider.swift  # Blackbody gradient White Balance bar + Auto pill
│   ├── ExposureDialControl.swift   # Logarithmic shutter speed ruler + Auto pill
│   ├── PanTiltPad.swift            # 2D XY framing pad + 4-way nudge + center button
│   ├── ZoomKnobControl.swift       # Vertical-drag rotary lens dial + quick detents
│   └── ToggleAndSegmentedRows.swift # Backlight switch + animated pill segmented control
├── FooterBar.swift             # Translucent bottom bar, Reapply switch, Saved status, Reset All
└── SettingsView.swift          # Updated Settings scene with SF Symbols & UI preferences
```

### 9.3 Phased Rollout
1. **Phase 1 — Foundation & Chrome**: Add `DesignSystem.swift`, SF Symbol mappings, model helpers (`isAtDefault`, `defaultSliderPosition`, `resetControl`), translucent cards, and updated `WindowChrome` with compact/wide adaptive layout.
2. **Phase 2 — Viewfinder Hero**: Build `ViewfinderView.swift` with floating camera picker pill, grid/mirror overlays, resolution badge, and live HUD toast.
3. **Phase 3 — Custom Controls**: Implement `PrecisionSlider`, `KelvinSpectrumSlider`, `ExposureDialControl`, `PanTiltPad`, and `ZoomKnobControl` with Shift fine-tuning, double-click reset, and Force Touch haptics.
4. **Phase 4 — Footer, Menu Bar & Polish**: Upgrade `FooterBar`, `MenuBarExtra`, `SettingsView`, VoiceOver/keyboard navigation, Reduce Motion/Transparency checks, and SwiftUI `#Preview` coverage across all 7 existing preview states.
