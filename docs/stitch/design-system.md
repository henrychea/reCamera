---
name: "CamControl Studio"
description: "Native macOS Studio Utility design system for precision UVC camera control with a dark cinema viewfinder, translucent glass inspector cards, and tactile domain-specific controls."
---

## Overview

CamControl transitions from a basic macOS System Settings form into a native macOS Studio Utility inspired by Apple’s modern visual language (macOS 15 Sequoia, Control Center, Final Cut Pro, and iOS Camera Pro controls). The interface puts the live camera viewfinder first: chrome stays translucent and quiet while adjustments surface transient HUD feedback so users watch the video rather than the sliders. Generic sliders and checkboxes are replaced by tactile, domain-specific controls—a blackbody Kelvin spectrum bar for White Balance, a logarithmic shutter ruler for Exposure, a 2D Pan/Tilt XY pad, a rotary lens dial for Zoom, and precision detent scrubbers for image tone.

## Colors

The palette pairs a pure dark cinema viewfinder surface (`#0D0D0F`) with translucent macOS studio materials and crisp Apple-aligned semantic accents. Primary blue (`#005AB3` light / `#AAC7FF` dark) anchors active controls, while warm studio amber (`#8F4E00` light / `#FFB77A` dark) highlights Exposure and Gain. Physical blackbody Kelvin stops (`#FFB35C` warm → `#FFF5E4` neutral → `#9EC5FF` cool) drive the White Balance spectrum track, and live camera green (`#30D158`) signals an active UVC stream.

```yaml
colors:
  viewfinder-surface: "#0D0D0F"
  status-live: "#30D158"
  kelvin-warm: "#FFB35C"
  kelvin-neutral: "#FFF5E4"
  kelvin-cool: "#9EC5FF"
  light:
    primary: "#005AB3"
    on-primary: "#FFFFFF"
    primary-container: "#0073E0"
    on-primary-container: "#FEFCFF"
    secondary: "#8F4E00"
    on-secondary: "#FFFFFF"
    secondary-container: "#FC9D41"
    on-secondary-container: "#6B3900"
    tertiary: "#9A4100"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#C25300"
    on-tertiary-container: "#FFFBFF"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#FCF8FB"
    on-background: "#1B1B1D"
    surface: "#FCF8FB"
    surface-dim: "#DCD9DC"
    surface-bright: "#FCF8FB"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F6F3F5"
    surface-container: "#F0EDEF"
    surface-container-high: "#EAE7EA"
    surface-container-highest: "#E4E2E4"
    on-surface: "#1B1B1D"
    surface-variant: "#DDE2F3"
    on-surface-variant: "#414754"
    outline: "#717786"
    outline-variant: "#C0C6D6"
    inverse-surface: "#303032"
    inverse-on-surface: "#F3F0F2"
    inverse-primary: "#AAC7FF"
  dark:
    primary: "#AAC7FF"
    on-primary: "#003064"
    primary-container: "#3E90FF"
    on-primary-container: "#001E43"
    secondary: "#FFB77A"
    on-secondary: "#4C2700"
    secondary-container: "#D37B20"
    on-secondary-container: "#170800"
    tertiary: "#FFB691"
    on-tertiary: "#552000"
    tertiary-container: "#EB6A12"
    on-tertiary-container: "#391300"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#131315"
    on-background: "#E4E2E4"
    surface: "#131315"
    surface-dim: "#131315"
    surface-bright: "#39393B"
    surface-container-lowest: "#0E0E10"
    surface-container-low: "#1B1B1D"
    surface-container: "#1F1F21"
    surface-container-high: "#2A2A2C"
    surface-container-highest: "#353437"
    on-surface: "#E4E2E4"
    surface-variant: "#414754"
    on-surface-variant: "#C0C6D6"
    outline: "#8B91A0"
    outline-variant: "#414754"
    inverse-surface: "#E4E2E4"
    inverse-on-surface: "#303032"
    inverse-primary: "#005DB8"
```

## Typography

Typography prioritizes instant scannability and numeric precision. **Wix Madefor Display** handles window and HUD readout titles, **Instrument Sans** serves control labels and section headers, and **Red Hat Mono** with tabular numerals (`tabular-nums`) renders live Kelvin, shutter speed, percentage, and pan/tilt degree readouts without layout jitter.

```yaml
typography:
  hud-title:
    fontFamily: "Wix Madefor Display"
    fontSize: 17px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: -0.2px
  title-md:
    fontFamily: "Wix Madefor Display"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: -0.1px
  section-header:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.1px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
  readout-md:
    fontFamily: "Red Hat Mono"
    fontSize: 12.5px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Red Hat Mono"
    fontSize: 10.5px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0.2px
  tick-micro:
    fontFamily: "Red Hat Mono"
    fontSize: 9px
    fontWeight: 500
    lineHeight: 12px
    letterSpacing: 0.1px
```

## Layout & Spacing

CamControl adapts smoothly between two desktop window modes: **Wide Studio Split Mode** (820px–1280px+, with a flexible left cinema viewfinder pane and a fixed 340px right inspector column) and **Compact Vertical Mode** (560px–819px, with a pinned top viewfinder, scrollable inspector cards, and a pinned footer bar). Outer window padding is `14px`, card-to-card vertical spacing is `12px`, card internal padding is `12px` horizontal by `10px` vertical, and control rows sit on a `10px` vertical rhythm.

```yaml
spacing:
  micro: 4px
  row-gap: 10px
  card-gap: 12px
  card-px: 12px
  card-py: 10px
  window-pad: 14px
  pane-gap: 16px
  section: 24px
```

## Elevation & Depth

Visual hierarchy relies on layered translucent macOS studio surfaces rather than heavy drop shadows. The window canvas uses an ultra-thin backdrop, inspector cards sit on elevated translucent containers (`surface-container` / `surface-container-high`) with a `0.5px` inner hairline stroke, and the viewfinder frame anchors the left or top zone on a pure dark `#0D0D0F` cinema surface with a subtle `1px` inner rim. Floating HUD pills and the live adjustment toast use frosted dark glass (`backdrop-blur`) over the live video feed.

## Shapes

All rectangular surfaces use continuous-feel corner radii calibrated to their nesting depth: `14px` for inspector section cards, `12px` for the cinema viewfinder frame, `8px`–`10px` for scrubber tracks and the 2D Pan/Tilt XY pad, and full capsules (`9999px`) for floating viewfinder pills, Auto/Manual toggles, and `PrecisionSlider` tracks.

```yaml
rounded:
  xs: 4px
  sm: 8px
  md: 10px
  lg: 12px
  xl: 14px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp, tactile, and understated. Interactive state changes on pills, toggles, and thumb press scale (`1.06×`) resolve within `100ms`, while the live adjustment HUD toast enters smoothly and fades out `650ms` after pointer release. All animations respect `prefers-reduced-motion` and animate only `transform`, `opacity`, and color.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  hud-enter:
    duration: 180ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  hud-exit:
    duration: 240ms
    delay: 650ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

Copy is direct, technical, and free of marketing fluff. Control labels use concise nouns (`Exposure`, `White Balance`, `Gain`, `Backlight Comp.`, `Anti-flicker`, `Brightness`, `Contrast`, `Saturation`, `Sharpness`, `Zoom`, `Pan / Tilt`). Readouts always display native hardware units (`1/120 s`, `4,200 K`, `62%`, `Pan +12° · Tilt -4°`). Destructive or global actions use clear verb phrases (`Reset All`, `Center`) and autosave status stays brief (`Saved`, `Saving…`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Slider** → `@components/slider.html` — `slider-continuous`, `slider-discrete`, `slider-range`
- **Toggle** → `@components/toggle.html` — `toggle-standard`, `toggle-label`, `toggle-description`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
