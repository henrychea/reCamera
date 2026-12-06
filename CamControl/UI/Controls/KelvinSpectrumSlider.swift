//
//  KelvinSpectrumSlider.swift
//  White Balance temperature control: a blackbody spectrum track with an inline Auto capsule.
//  While Auto is on the track dims to 0.40 and stops accepting input, but the last-read Kelvin
//  value stays visible (the "disabled but visible" rule for auto pairs).
//

import SwiftUI

struct KelvinSpectrumSlider: View {
    let model: AppModel
    let pair: AutoPair

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false
    @State private var isPressed = false
    @State private var isFineMode = false
    @State private var lastFraction: Double?

    private static let trackHeight: CGFloat = 26

    var body: some View {
        if let manual = model.state(pair.manualID), manual.supported {
            let auto = model.state(pair.autoID)
            let autoSupported = auto?.supported ?? false
            let autoOn = autoSupported && (auto?.isToggledOn ?? false)
            VStack(alignment: .leading, spacing: 6) {
                header(manual, autoOn: autoOn, autoSupported: autoSupported)
                track(manual, autoOn: autoOn)
            }
            .onHover { isHovering = $0 }
        }
    }

    // MARK: - Header

    private func header(_ manual: ControlUIState, autoOn: Bool, autoSupported: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: manual.id.systemImage)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
                .frame(width: 16)
            Text(pair.label)
                .font(.body.weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .layoutPriority(1)
            if autoSupported { autoToggle(autoOn) }
            if isFineMode {
                Text(verbatim: "FINE")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(.quaternary))
            }
            Spacer(minLength: 6)
            if isHovering && !autoOn && !manual.isAtDefault {
                Button { reset() } label: {
                    Image(systemName: "arrow.uturn.backward").font(.caption.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            Circle()
                .fill(swatch(manual))
                .overlay(Circle().strokeBorder(.primary.opacity(0.15), lineWidth: 0.5))
                .frame(width: 8, height: 8)
            Text(manual.displayText)
                .font(.callout.monospacedDigit())
                .fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .fixedSize()

        }
    }

    private func autoToggle(_ on: Bool) -> some View {
        Button {
            guard let range = model.state(pair.autoID)?.range else { return }
            model.setValue(on ? range.minimum : range.maximum, for: pair.autoID)
        } label: {
            Label("Auto", systemImage: on ? "a.circle.fill" : "a.circle")
                .labelStyle(.titleAndIcon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(on ? Color.primary : Color.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(on ? StudioColor.accent.opacity(0.18) : Color.primary.opacity(0.08)))
                
                .lineLimit(1)
                .fixedSize()
        }
        .buttonStyle(.plain)
    }

    private func swatch(_ manual: ControlUIState) -> Color {
        guard let range = manual.range else { return StudioColor.kelvinNeutral }
        return StudioColor.kelvin(manual.value, in: range)
    }

    // MARK: - Track

    private func track(_ manual: ControlUIState, autoOn: Bool) -> some View {
        GeometryReader { geo in
            let width = geo.size.width
            let fraction = manual.normalizedPosition
            let thumbX = max(width * fraction, 9)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(
                        colors: [StudioColor.kelvinWarm, StudioColor.kelvinNeutral, StudioColor.kelvinCool],
                        startPoint: .leading, endPoint: .trailing))
                    .frame(height: Self.trackHeight)
                if manual.range != nil {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(.white.opacity(0.12), lineWidth: 1)
                        .frame(height: Self.trackHeight)
                }
                if let notch = manual.normalizedDefaultPosition {
                    Rectangle()
                        .fill(.black.opacity(0.45))
                        .frame(width: 2, height: 10)
                        .clipShape(Capsule())
                        .offset(x: width * notch - 1)
                }
                Circle()
                    .fill(swatch(manual))
                    .frame(width: 18, height: 18)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2.5))
                    .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                    .scaleEffect(isPressed ? 1.06 : 1)
                    .offset(x: thumbX - 9)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: isPressed)
            }
            .frame(height: Self.trackHeight)
            .contentShape(Rectangle())
            .opacity(autoOn ? 0.40 : 1)
            .allowsHitTesting(!autoOn)
            .gesture(drag(manual, width: width), including: autoOn ? .none : .all)
            .onTapGesture(count: 2) { if !autoOn { reset() } }
        }
        .frame(height: Self.trackHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(pair.label))
        .accessibilityValue(manual.displayText)
        .accessibilityAdjustableAction { direction in
            guard !autoOn else { return }
            let step: Double = direction == .increment ? 1 : -1
            model.setValue(
                manual.value(stepFrom: manual.normalizedPosition, by: step,
                             shift: NSEvent.modifierFlags.contains(.shift)),
                for: manual.id)
        }
    }

    private func drag(_ manual: ControlUIState, width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard width > 0, manual.sliderBounds != nil else { return }
                isPressed = true
                isFineMode = NSEvent.modifierFlags.contains(.shift)
                model.beginAdjustment(manual.id)
                let fraction = min(max(value.location.x / width, 0), 1)
                let previous = lastFraction ?? manual.normalizedPosition
                if crossesDetent(from: previous, to: fraction, notch: manual.normalizedDefaultPosition) {
                    StudioHaptics.alignment()
                }
                let target = isFineMode
                    ? min(max(previous + (fraction - previous) * 0.25, 0), 1)
                    : fraction
                lastFraction = target
                model.setValue(
                    manual.value(atNormalized: target),
                    for: manual.id)
            }
            .onEnded { _ in
                isPressed = false
                isFineMode = false
                lastFraction = nil
                model.endAdjustment(manual.id)
            }
    }

    private func reset() {
        model.resetControl(pair.manualID)
        model.beginAdjustment(pair.manualID)
    }
}

#if DEBUG
#Preview("Kelvin spectrum") {
    KelvinSpectrumSlider(model: .preview(), pair: ControlCatalog.autoPairs[1])
        .padding()
        .frame(width: 420)
}
#endif
