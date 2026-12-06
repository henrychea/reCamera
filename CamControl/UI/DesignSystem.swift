//
//  DesignSystem.swift
//  Color tokens, material surfaces, SF Symbol mappings and the haptics helper shared by the
//  redesigned UI. Colors are literal design tokens (not semantic system colors) so the dark
//  cinema viewfinder and the blackbody Kelvin track stay identical in light and dark mode.
//

import AppKit
import SwiftUI

// MARK: - Color tokens

enum StudioColor {
    /// Pure dark cinema surface behind the live feed, in both appearances.
    static let viewfinder = Color(hex: 0x0D0D0F)
    /// Live, controllable camera status dot.
    static let live = Color(hex: 0x30D158)
    /// Blackbody warm end of the Kelvin spectrum.
    static let kelvinWarm = Color(hex: 0xFFB35C)
    /// Blackbody neutral midpoint.
    static let kelvinNeutral = Color(hex: 0xFFF5E4)
    /// Blackbody cool end of the Kelvin spectrum.
    static let kelvinCool = Color(hex: 0x9EC5FF)
    /// Amber exposure/gain accent.
    static let exposureAmber = Color(hex: 0xFF9F43)
    /// Active-control blue: the design token pair, resolved per appearance so a user-picked
    /// system accent (red, graphite) never overrides the studio palette.
    static let accent = Color(nsColor: NSColor(name: nil) { appearance in
        let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        return dark ? NSColor(srgbRed: 0xAA / 255, green: 0xC7 / 255, blue: 0xFF / 255, alpha: 1)
                    : NSColor(srgbRed: 0x00 / 255, green: 0x5A / 255, blue: 0xB3 / 255, alpha: 1)
    })

    /// Approximate blackbody color at a Kelvin temperature, interpolated through the three
    /// spectrum tokens across the supplied range.
    static func kelvin(_ value: Int64, in range: ControlRange) -> Color {
        let span = Double(range.maximum - range.minimum)
        let fraction = span > 0 ? Double(value - range.minimum) / span : 0.5
        let clamped = min(max(fraction, 0), 1)
        if clamped < 0.5 {
            return kelvinWarm.mix(kelvinNeutral, amount: clamped * 2)
        }
        return kelvinNeutral.mix(kelvinCool, amount: (clamped - 0.5) * 2)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1)
    }

    /// Linear RGB interpolation toward `other`; `amount` 0 keeps self, 1 returns `other`.
    func mix(_ other: Color, amount: Double) -> Color {
        let a = NSColor(self).usingColorSpace(.sRGB) ?? .black
        let b = NSColor(other).usingColorSpace(.sRGB) ?? .black
        let t = min(max(amount, 0), 1)
        return Color(
            .sRGB,
            red: a.redComponent + (b.redComponent - a.redComponent) * t,
            green: a.greenComponent + (b.greenComponent - a.greenComponent) * t,
            blue: a.blueComponent + (b.blueComponent - a.blueComponent) * t,
            opacity: a.alphaComponent + (b.alphaComponent - a.alphaComponent) * t)
    }
}

// MARK: - Surfaces

/// Elevated inspector card: regular material with a hairline border, or an opaque semantic
/// surface when the user has enabled Reduce Transparency.
private struct StudioCard: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        content
            .background {
                if reduceTransparency {
                    shape.fill(Color(nsColor: .controlBackgroundColor))
                } else {
                    shape.fill(.regularMaterial)
                }
            }
            .overlay {
                shape.strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            }
    }
}

extension View {
    func studioCard() -> some View { modifier(StudioCard()) }
}

// MARK: - SF Symbols

extension ControlGroup {
    var systemImage: String {
        switch self {
        case .exposureColor: "camera.aperture"
        case .image:         "slider.horizontal.below.sun.max"
        case .framing:       "viewfinder"
        }
    }
}

extension ControlID {
    var systemImage: String {
        switch self {
        case .exposureAuto, .exposureTime: "timer"
        case .gain:           "dial.medium"
        case .backlight:      "sun.haze.fill"
        case .antiFlicker:    "waveform.path"
        case .whiteBalanceAuto, .whiteBalanceTemp: "thermometer.sun"
        case .brightness:     "sun.max.fill"
        case .contrast:       "circle.lefthalf.filled"
        case .saturation:     "drop.halffull"
        case .sharpness:      "triangle.lefthalf.filled"
        case .zoom:           "plus.magnifyingglass"
        case .pan:            "arrow.left.and.right"
        case .tilt:           "arrow.up.and.down"
        }
    }
}

// MARK: - Haptics

enum StudioHaptics {
    /// Force Touch alignment detent, gated by the user's Settings preference.
    static func alignment() {
        let enabled = UserDefaults.standard.object(forKey: "hapticDetentsEnabled") as? Bool ?? true
        guard enabled else { return }
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }
}

/// True when the move from `previous` to `fraction` straddled a detent (a track endpoint or
/// the default notch). `nil` notch (no default) is ignored.
func crossesDetent(from previous: Double, to fraction: Double, notch: Double?) -> Bool {
    var detents: [Double] = [0, 1]
    if let notch { detents.append(notch) }
    return detents.contains { (previous - $0) * (fraction - $0) < 0 || (fraction == $0 && previous != $0) }
}

extension ControlUIState {
    /// Native value one keyboard step away from the current fraction of travel. `shift`
    /// widens the step fivefold.
    func value(stepFrom fraction: Double, by direction: Double, shift: Bool) -> Int64 {
        guard let bounds = sliderBounds else { return value }
        let step = (shift ? 0.05 : 0.01) * direction
        let next = min(max(fraction + step, 0), 1)
        return value(atSliderPosition: bounds.lowerBound + next * (bounds.upperBound - bounds.lowerBound))
    }
}

