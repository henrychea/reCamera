//
//  PrecisionSlider.swift
//  A Control Center-style capsule scrubber for the linear image controls. Writes native values
//  through `AppModel.setValue`; the default notch, Shift fine mode and double-click reset all
//  go through `ControlUIState`'s slider mapping so hardware truth is preserved.
//

import SwiftUI

struct PrecisionSlider: View {
    let model: AppModel
    let id: ControlID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false
    @State private var isPressed = false
    @State private var isFineMode = false
    @State private var lastFraction: Double?

    private static let trackHeight: CGFloat = 26
    private static let thumbDiameter: CGFloat = 20

    var body: some View {
        if let state = model.state(id), state.supported {
            VStack(alignment: .leading, spacing: 6) {
                header(state)
                track(state)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(state.descriptor.displayName))
            .accessibilityValue(state.displayText)
            .accessibilityAdjustableAction(adjust(state))
            .focusable()
            .focusEffectDisabled()
            .onKeyPress { press in handleKey(press, state: state) }
            .onHover { isHovering = $0 }
            .onChange(of: model.activeAdjustment) { _, active in
                if active != id { isPressed = false; isFineMode = false; lastFraction = nil }
            }
        }
    }

    // MARK: - Header

    private func header(_ state: ControlUIState) -> some View {
        HStack(spacing: 6) {
            Image(systemName: id.systemImage)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
                .frame(width: 16)
            Text(state.descriptor.displayName)
                .font(.body.weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            if isFineMode {
                Text(verbatim: "FINE")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(.quaternary))
            }
            Spacer(minLength: 6)
            if isHovering && !state.isAtDefault {
                Button {
                    reset()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Reset \(Text(state.descriptor.displayName)) to default")
            }
            Text(state.displayText)
                .font(.callout.monospacedDigit())
                .fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .fixedSize()
                .contentShape(Rectangle())
                .onTapGesture(count: 2) { reset() }
        }
    }

    // MARK: - Track

    private func track(_ state: ControlUIState) -> some View {
        GeometryReader { geo in
            let width = geo.size.width
            let fraction = state.normalizedPosition
            let thumbX = max(Self.thumbDiameter / 2 + 2,
                             min(width - Self.thumbDiameter / 2 - 2, width * fraction))
            ZStack(alignment: .leading) {
                Capsule().fill(.primary.opacity(0.09))
                Capsule()
                    .fill(StudioColor.accent)
                    .frame(width: max(0, thumbX))
                    .opacity(fraction <= 0.001 ? 0 : 1)
                if let notch = state.normalizedDefaultPosition {
                    notches(at: notch, width: width)
                }
                Circle()
                    .fill(.white)
                    .shadow(color: .black.opacity(0.28), radius: 2, y: 1)
                    .overlay(Circle().strokeBorder(.black.opacity(0.10), lineWidth: 0.5))
                    .frame(width: Self.thumbDiameter, height: Self.thumbDiameter)
                    .scaleEffect(isPressed ? 1.06 : 1)
                    .offset(x: thumbX - Self.thumbDiameter / 2)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: isPressed)
            }
            .frame(height: Self.trackHeight)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in scrub(value, state: state, width: width) }
                    .onEnded { _ in
                        isPressed = false
                        isFineMode = false
                        lastFraction = nil
                        model.endAdjustment(id)
                    })
            .onTapGesture(count: 2) { reset() }
        }
        .frame(height: Self.trackHeight)
    }

    private func notches(at fraction: Double, width: CGFloat) -> some View {
        Rectangle()
            .fill(.primary.opacity(0.35))
            .frame(width: 2, height: 10)
            .clipShape(Capsule())
            .offset(x: width * fraction - 1)
            .allowsHitTesting(false)
    }

    // MARK: - Interaction

    private func scrub(_ value: DragGesture.Value, state: ControlUIState, width: CGFloat) {
        guard width > 0, state.sliderBounds != nil else { return }
        isPressed = true
        isFineMode = NSEvent.modifierFlags.contains(.shift)
        model.beginAdjustment(id)

        let fraction = min(max(value.location.x / width, 0), 1)
        let previous = lastFraction ?? state.normalizedPosition
        if crossesDetent(from: previous, to: fraction, notch: state.normalizedDefaultPosition) {
            StudioHaptics.alignment()
        }
        // Fine mode scales the *delta* so a slow shift-drag stays precise even across a long track.
        let target: Double
        if isFineMode {
            let delta = (fraction - previous) * 0.25
            target = min(max(previous + delta, 0), 1)
        } else {
            target = fraction
        }
        lastFraction = target
        model.setValue(
            state.value(atNormalized: target),
            for: id)
    }

    private func adjust(_ state: ControlUIState) -> (AccessibilityAdjustmentDirection) -> Void {
        { direction in
            let step: Double = direction == .increment ? 1 : -1
            model.setValue(
                state.value(stepFrom: state.normalizedPosition, by: step,
                            shift: NSEvent.modifierFlags.contains(.shift)),
                for: id)
        }
    }

    private func handleKey(_ press: KeyPress, state: ControlUIState) -> KeyPress.Result {
        switch press.key {
        case .leftArrow, .rightArrow:
            let step: Double = press.key == .rightArrow ? 1 : -1
            model.setValue(
                state.value(stepFrom: state.normalizedPosition, by: step, shift: press.modifiers.contains(.shift)),
                for: id)
            return .handled
        case .delete, .deleteForward:
            reset()
            return .handled
        default:
            return .ignored
        }
    }

    private func reset() {
        model.resetControl(id)
        model.beginAdjustment(id)
    }
}

#if DEBUG
#Preview("Precision slider") {
    let model = AppModel.preview()
    VStack(spacing: 18) {
        PrecisionSlider(model: model, id: .brightness)
        PrecisionSlider(model: model, id: .contrast)
    }
    .padding()
    .frame(width: 420)
}
#endif
