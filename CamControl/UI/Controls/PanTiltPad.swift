//
//  PanTiltPad.swift
//  A 2D XY framing pad replacing the two separate Pan and Tilt rows when both axes exist.
//  The puck position is normalized travel of each axis; writes go through `setPanTilt` so both
//  halves of the UVC PanTiltAbsolute tuple move in one gesture.
//

import SwiftUI

struct PanTiltPad: View {
    let model: AppModel
    let panID: ControlID
    let tiltID: ControlID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false
    @State private var isDragging = false
    @State private var lastPan: Double?
    @State private var lastTilt: Double?

    private static let padHeight: CGFloat = 150

    var body: some View {
        if let pan = model.state(panID), let tilt = model.state(tiltID),
           pan.supported, tilt.supported {
            VStack(spacing: 8) {
                pad(pan, tilt)
                footer(pan, tilt)
            }
        }
    }

    // MARK: - Pad

    private func pad(_ pan: ControlUIState, _ tilt: ControlUIState) -> some View {
        GeometryReader { geo in
            let size = geo.size
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let puck = point(for: pan, tilt: tilt, in: size)
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(.primary.opacity(0.06))
                grid(size: size)
                crosshair(center: center, size: size)
                if isDragging {
                    Path { path in
                        path.move(to: center)
                        path.addLine(to: puck)
                    }
                    .stroke(StudioColor.accent.opacity(0.4), lineWidth: 1)
                }
                Circle()
                    .fill(StudioColor.accent)
                    .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: 1.5))
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
                    .frame(width: 16, height: 16)
                    .position(clamped(puck, in: size))
                nudgeButtons
            }
            .contentShape(Rectangle())
            .gesture(drag(pan, tilt, size: size), including: .all)
            .onTapGesture(count: 2) { reset(pan, tilt) }
        }
        .frame(height: Self.padHeight)
        .onHover { isHovering = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Pan and Tilt"))
        .accessibilityValue("\(pan.displayText) · \(tilt.displayText)")
    }

    private func grid(size: CGSize) -> some View {
        Canvas { context, _ in
            for step in 1..<3 {
                let fraction = CGFloat(step) / 3
                var vertical = Path()
                vertical.move(to: CGPoint(x: size.width * fraction, y: 0))
                vertical.addLine(to: CGPoint(x: size.width * fraction, y: size.height))
                context.stroke(vertical, with: .color(.primary.opacity(0.10)), lineWidth: 0.5)
                var horizontal = Path()
                horizontal.move(to: CGPoint(x: 0, y: size.height * fraction))
                horizontal.addLine(to: CGPoint(x: size.width, y: size.height * fraction))
                context.stroke(horizontal, with: .color(.primary.opacity(0.10)), lineWidth: 0.5)
            }
        }
        .allowsHitTesting(false)
    }

    private func crosshair(center: CGPoint, size: CGSize) -> some View {
        Canvas { context, _ in
            var lines = Path()
            lines.move(to: CGPoint(x: center.x - 8, y: center.y))
            lines.addLine(to: CGPoint(x: center.x + 8, y: center.y))
            lines.move(to: CGPoint(x: center.x, y: center.y - 8))
            lines.addLine(to: CGPoint(x: center.x, y: center.y + 8))
            context.stroke(lines, with: .color(.primary.opacity(0.30)), lineWidth: 1)
        }
        .allowsHitTesting(false)
    }

    /// 4-way micro-nudge buttons pinned to the pad's edges; only shown while hovering.
    private var nudgeButtons: some View {
        ZStack {
            VStack {
                nudge("chevron.up", dx: 0, dy: 1)
                Spacer()
                nudge("chevron.down", dx: 0, dy: -1)
            }
            HStack {
                nudge("chevron.left", dx: -1, dy: 0)
                Spacer()
                nudge("chevron.right", dx: 1, dy: 0)
            }
        }
        .padding(6)
        .opacity(isHovering ? 1 : 0)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isHovering)
    }

    private func nudge(_ symbol: String, dx: Double, dy: Double) -> some View {
        Button {
            let pan = model.state(panID)
            let tilt = model.state(tiltID)
            var next = (pan: pan?.value ?? 0, tilt: tilt?.value ?? 0)
            if let pan, let step = nudgeStep(pan, dx) { next.pan = step }
            if let tilt, let step = nudgeStep(tilt, dy) { next.tilt = step }
            model.setPanTilt(pan: next.pan, tilt: next.tilt)
            model.beginAdjustment(panID)
        } label: {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .frame(width: 22, height: 22)
                .background(Circle().fill(.regularMaterial))
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
    }

    /// One nudge step along an axis: 1% of travel, snapped to the resolution grid.
    private func nudgeStep(_ state: ControlUIState, _ direction: Double) -> Int64? {
        guard direction != 0, state.sliderBounds != nil else { return nil }
        return state.value(stepFrom: state.normalizedPosition, by: direction, shift: false)
    }

    // MARK: - Footer

    private func footer(_ pan: ControlUIState, _ tilt: ControlUIState) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "move.3d")
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
            Text("Pan \(pan.displayText) · Tilt \(tilt.displayText)")
                .font(.caption.monospacedDigit())
                .fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            Button {
                reset(pan, tilt)
            } label: {
                Image(systemName: "scope")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .fixedSize()
            .help("Center Pan and Tilt")
            .accessibilityLabel("Center")
            .disabled(pan.isAtDefault && tilt.isAtDefault)
        }
    }

    // MARK: - Geometry

    private func point(for pan: ControlUIState, tilt: ControlUIState, in size: CGSize) -> CGPoint {
        CGPoint(x: size.width * pan.normalizedPosition,
                y: size.height * (1 - tilt.normalizedPosition))
    }

    private func clamped(_ point: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: min(max(point.x, 8), size.width - 8),
                y: min(max(point.y, 8), size.height - 8))
    }

    // MARK: - Interaction

    private func drag(_ pan: ControlUIState, _ tilt: ControlUIState, size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard size.width > 0, size.height > 0 else { return }
                isDragging = true
                model.beginAdjustment(panID)
                let panFraction = min(max(value.location.x / size.width, 0), 1)
                let tiltFraction = min(max(1 - value.location.y / size.height, 0), 1)
                let previousPan = lastPan ?? pan.normalizedPosition
                let previousTilt = lastTilt ?? tilt.normalizedPosition
                // Haptic detent when the puck crosses either axis (0° pan / 0° tilt).
                if crossesDetent(from: previousPan, to: panFraction, notch: pan.normalizedDefaultPosition)
                    || crossesDetent(from: previousTilt, to: tiltFraction, notch: tilt.normalizedDefaultPosition) {
                    StudioHaptics.alignment()
                }
                lastPan = panFraction
                lastTilt = tiltFraction
                model.setPanTilt(
                    pan: pan.value(atNormalized: panFraction),
                    tilt: tilt.value(atNormalized: tiltFraction))
            }
            .onEnded { _ in
                isDragging = false
                lastPan = nil
                lastTilt = nil
                model.endAdjustment(panID)
            }
    }

    private func reset(_ pan: ControlUIState, _ tilt: ControlUIState) {
        model.resetControl(pan.id)
        model.resetControl(tilt.id)
        model.beginAdjustment(pan.id)
    }
}

#if DEBUG
#Preview("Pan / Tilt pad") {
    PanTiltPad(model: .preview(), panID: .pan, tiltID: .tilt)
        .padding()
        .frame(width: 420)
}
#endif
