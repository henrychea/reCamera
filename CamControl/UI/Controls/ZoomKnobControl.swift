//
//  ZoomKnobControl.swift
//  A rotary lens dial for Zoom: 270° progress arc, perimeter ticks and a center readout, with
//  vertical-drag ergonomics and three quick-detent pills. Double-click resets to `GET_DEF`.
//

import SwiftUI

struct ZoomKnobControl: View {
    let model: AppModel
    let id: ControlID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPressed = false
    @State private var isFineMode = false
    @State private var lastFraction: Double?

    private static let diameter: CGFloat = 84
    private static let sweep: Double = 270

    var body: some View {
        if let state = model.state(id), state.supported {
            VStack(spacing: 10) {
                knob(state)
                detents(state)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Dial

    private func knob(_ state: ControlUIState) -> some View {
        ZStack {
            Circle()
                .fill(.regularMaterial)
            Circle()
                .strokeBorder(.primary.opacity(0.10), lineWidth: 0.5)
            Canvas { context, size in
                draw(state, in: &context, size: size)
            }
            VStack(spacing: 0) {
                Image(systemName: "plus.magnifyingglass")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(state.displayText)
                    .font(.system(size: 17, weight: .semibold, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
            }
        }
        .frame(width: Self.diameter, height: Self.diameter)
        .contentShape(Circle())
        .scaleEffect(isPressed ? 1.02 : 1)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: isPressed)
        .gesture(drag(state))
        .onTapGesture(count: 2) { reset() }
        .help("Drag up to zoom in, down to zoom out")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(state.descriptor.displayName))
        .accessibilityValue(state.displayText)
        .accessibilityAdjustableAction { direction in
            let step: Double = direction == .increment ? 1 : -1
            model.setValue(
                state.value(stepFrom: state.normalizedPosition, by: step,
                            shift: NSEvent.modifierFlags.contains(.shift)),
                for: id)
        }
    }

    private func draw(_ state: ControlUIState, in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let radius = min(size.width, size.height) / 2 - 6
        let start = Angle(degrees: -135)
        let sweep = Angle(degrees: Self.sweep)

        // Track arc.
        var track = Path()
        track.addArc(center: center, radius: radius, startAngle: start,
                     endAngle: start + sweep, clockwise: false)
        context.stroke(track, with: .color(.primary.opacity(0.12)),
                       style: StrokeStyle(lineWidth: 4, lineCap: .round))

        // Perimeter ticks.
        for step in 0...20 {
            let fraction = Double(step) / 20
            let angle = Angle(degrees: -135 + 270 * fraction).radians
            let outer = CGPoint(x: center.x + cos(angle) * (radius - 5),
                                y: center.y + sin(angle) * (radius - 5))
            let inner = CGPoint(x: center.x + cos(angle) * (radius - (step % 5 == 0 ? 10 : 8)),
                                y: center.y + sin(angle) * (radius - (step % 5 == 0 ? 10 : 8)))
            var tick = Path()
            tick.move(to: outer)
            tick.addLine(to: inner)
            context.stroke(tick, with: .color(.primary.opacity(step % 5 == 0 ? 0.28 : 0.14)),
                           lineWidth: step % 5 == 0 ? 1 : 0.5)
        }

        // Active progress arc.
        var progress = Path()
        progress.addArc(center: center, radius: radius, startAngle: start,
                        endAngle: start + Angle(degrees: Self.sweep * state.normalizedPosition),
                        clockwise: false)
        context.stroke(progress, with: .color(StudioColor.accent),
                       style: StrokeStyle(lineWidth: 4, lineCap: .round))

        // GET_DEF index dot.
        if let notch = state.normalizedDefaultPosition {
            let angle = Angle(degrees: -135 + 270 * notch).radians
            let point = CGPoint(x: center.x + cos(angle) * radius,
                                y: center.y + sin(angle) * radius)
            context.fill(Path(ellipseIn: CGRect(x: point.x - 1.5, y: point.y - 1.5, width: 3, height: 3)),
                         with: .color(.primary.opacity(0.45)))
        }

        // Bezel indicator dot at the current value.
        let angle = Angle(degrees: -135 + 270 * state.normalizedPosition).radians
        let handle = CGPoint(x: center.x + cos(angle) * radius,
                             y: center.y + sin(angle) * radius)
        context.fill(Path(ellipseIn: CGRect(x: handle.x - 3.5, y: handle.y - 3.5, width: 7, height: 7)),
                     with: .color(.white))
    }

    // MARK: - Quick detents

    private func detents(_ state: ControlUIState) -> some View {
        HStack(spacing: 6) {
            detent("Min", fraction: 0, state: state)
            detent("50%", fraction: 0.5, state: state)
            detent("Max", fraction: 1, state: state)
        }
    }

    private func detent(_ label: LocalizedStringKey, fraction: Double, state: ControlUIState) -> some View {
        Button {
            model.setValue(state.value(atNormalized: fraction), for: id)
            model.beginAdjustment(id)
        } label: {
            Text(label)
                .font(.caption2.weight(.semibold).monospacedDigit())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(.quaternary))
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
    }

    // MARK: - Interaction

    /// Vertical drag: up zooms in, down zooms out. Fine mode scales the delta by 0.25.
    private func drag(_ state: ControlUIState) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard state.sliderBounds != nil else { return }
                isPressed = true
                isFineMode = NSEvent.modifierFlags.contains(.shift)
                model.beginAdjustment(id)
                let base = lastFraction ?? state.normalizedPosition
                // 200pt of vertical travel spans the whole range; the first sample anchors.
                let delta = -value.translation.height / 200 * (isFineMode ? 0.25 : 1)
                let target = min(max(base + delta, 0), 1)
                if crossesDetent(from: base, to: target, notch: state.normalizedDefaultPosition) {
                    StudioHaptics.alignment()
                }
                lastFraction = target
                model.setValue(state.value(atNormalized: target), for: id)
            }
            .onEnded { _ in
                isPressed = false
                isFineMode = false
                lastFraction = nil
                model.endAdjustment(id)
            }
    }

    private func reset() {
        model.resetControl(id)
        model.beginAdjustment(id)
    }
}

#if DEBUG
#Preview("Zoom knob") {
    ZoomKnobControl(model: .preview(), id: .zoom)
        .padding()
        .frame(width: 220)
}
#endif
