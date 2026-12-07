import SwiftUI

struct ZoomKnobControl: View {
    let model: AppModel
    let id: ControlID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rockerDirection: RockerDirection = .neutral
    @State private var holdTask: Task<Void, Never>?
    @State private var isHovering = false

    private enum RockerDirection: Equatable {
        case zoomIn
        case neutral
        case zoomOut

        var sign: Double {
            switch self {
            case .zoomIn:  1
            case .neutral: 0
            case .zoomOut: -1
            }
        }
    }

    private static let rockerWidth: CGFloat = 56
    private static let rockerHeight: CGFloat = 112
    private static let meterWidth: CGFloat = 10

    var body: some View {
        if let state = model.state(id), state.supported {
            VStack(spacing: 10) {
                header(state)
                HStack(spacing: 12) {
                    levelMeter(state)
                    rockerSwitch(state)
                }
                detents(state)
            }
            .frame(maxWidth: .infinity)
            .onHover { isHovering = $0 }
            .onDisappear { stopHold() }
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
    }

    private func header(_ state: ControlUIState) -> some View {
        HStack(spacing: 6) {
            Text(state.displayText)
                .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.primary)
                .contentTransition(.numericText())
            if isHovering && !state.isAtDefault {
                Button {
                    reset()
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Reset Zoom to default")
            }
        }
        .onTapGesture(count: 2) { reset() }
    }

    private func levelMeter(_ state: ControlUIState) -> some View {
        GeometryReader { geo in
            let height = geo.size.height
            let fillHeight = max(Self.meterWidth, height * state.normalizedPosition)

            ZStack(alignment: .bottom) {
                Capsule()
                    .fill(.primary.opacity(0.10))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [StudioColor.accent.opacity(0.75), StudioColor.accent],
                            startPoint: .bottom,
                            endPoint: .top)
                    )
                    .frame(height: fillHeight)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: state.normalizedPosition)

                if let notch = state.normalizedDefaultPosition {
                    Capsule()
                        .fill(.primary.opacity(0.45))
                        .frame(width: Self.meterWidth + 4, height: 2)
                        .offset(y: -height * notch + 1)
                }
            }
            .frame(width: Self.meterWidth, height: height)
            .frame(maxWidth: .infinity)
        }
        .frame(width: Self.meterWidth + 6, height: Self.rockerHeight)
        .onTapGesture(count: 2) { reset() }
    }

    private func rockerSwitch(_ state: ControlUIState) -> some View {
        let tiltAngle: Double = switch rockerDirection {
        case .zoomIn:  14
        case .neutral: 0
        case .zoomOut: -14
        }
        let yShift: CGFloat = switch rockerDirection {
        case .zoomIn:  -4.5
        case .neutral: 0
        case .zoomOut: 4.5
        }
        let atMax = state.normalizedPosition >= 0.999
        let atMin = state.normalizedPosition <= 0.001

        return ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.primary.opacity(0.08))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(.primary.opacity(0.12), lineWidth: 0.5)
                }

            VStack(spacing: 0) {
                rockerEnd(
                    letter: "T",
                    symbol: "plus",
                    active: rockerDirection == .zoomIn,
                    atLimit: atMax,
                    top: true
                )
                gripRidges
                rockerEnd(
                    letter: "W",
                    symbol: "minus",
                    active: rockerDirection == .zoomOut,
                    atLimit: atMin,
                    top: false
                )
            }
            .frame(width: Self.rockerWidth - 8, height: Self.rockerHeight - 10)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(.regularMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(rockerHighlight)
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(.primary.opacity(0.16), lineWidth: 0.75)
                    }
                    .shadow(color: .black.opacity(0.22), radius: 3, y: rockerDirection == .zoomOut ? 3 : 1)
            }
            .offset(y: reduceMotion ? 0 : yShift)
            .rotation3DEffect(
                .degrees(reduceMotion ? 0 : tiltAngle),
                axis: (x: 1, y: 0, z: 0),
                perspective: 0.6
            )
            .animation(
                reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.68),
                value: rockerDirection
            )
        }
        .frame(width: Self.rockerWidth, height: Self.rockerHeight)
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .gesture(rockerGesture)
        .help("Press and hold T to zoom in, W to zoom out (Shift for fine speed)")
    }

    private var rockerHighlight: LinearGradient {
        switch rockerDirection {
        case .zoomIn:
            LinearGradient(
                colors: [StudioColor.accent.opacity(0.28), .clear, .black.opacity(0.08)],
                startPoint: .top,
                endPoint: .bottom)
        case .zoomOut:
            LinearGradient(
                colors: [.black.opacity(0.08), .clear, StudioColor.accent.opacity(0.28)],
                startPoint: .top,
                endPoint: .bottom)
        case .neutral:
            LinearGradient(
                colors: [.white.opacity(0.08), .clear, .black.opacity(0.06)],
                startPoint: .top,
                endPoint: .bottom)
        }
    }

    private func rockerEnd(
        letter: String,
        symbol: String,
        active: Bool,
        atLimit: Bool,
        top: Bool
    ) -> some View {
        VStack(spacing: 1) {
            if top {
                Image(systemName: symbol)
                    .font(.system(size: 8, weight: .bold))
                Text(verbatim: letter)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            } else {
                Text(verbatim: letter)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                Image(systemName: symbol)
                    .font(.system(size: 8, weight: .bold))
            }
        }
        .foregroundStyle(active ? StudioColor.accent : .secondary.opacity(atLimit ? 0.35 : 0.9))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var gripRidges: some View {
        VStack(spacing: 2.5) {
            ForEach(0..<3, id: \.self) { _ in
                Capsule()
                    .fill(.primary.opacity(0.18))
                    .frame(width: 22, height: 1.5)
            }
        }
        .padding(.vertical, 2)
    }

    private var rockerGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let half = Self.rockerHeight / 2
                let deadZone: CGFloat = 6
                let target: RockerDirection
                if value.location.y < half - deadZone {
                    target = .zoomIn
                } else if value.location.y > half + deadZone {
                    target = .zoomOut
                } else {
                    target = .neutral
                }
                if target != rockerDirection {
                    startHold(direction: target)
                }
            }
            .onEnded { _ in
                stopHold()
            }
    }

    private func startHold(direction: RockerDirection) {
        holdTask?.cancel()
        holdTask = nil
        rockerDirection = direction

        guard direction != .neutral else {
            model.endAdjustment(id)
            return
        }

        model.beginAdjustment(id)
        StudioHaptics.alignment()
        applyStep(direction: direction, elapsed: 0)

        holdTask = Task { @MainActor in
            let start = ContinuousClock.now
            try? await Task.sleep(for: .milliseconds(140))
            while !Task.isCancelled {
                let elapsed = ContinuousClock.now - start
                let seconds = Double(elapsed.components.seconds) +
                    Double(elapsed.components.attoseconds) / 1e18
                applyStep(direction: direction, elapsed: seconds)
                try? await Task.sleep(for: .milliseconds(33))
            }
        }
    }

    private func stopHold() {
        holdTask?.cancel()
        holdTask = nil
        if rockerDirection != .neutral {
            rockerDirection = .neutral
            model.endAdjustment(id)
        }
    }

    private func applyStep(direction: RockerDirection, elapsed: Double) {
        guard let state = model.state(id), state.sliderBounds != nil else { return }
        let fine = NSEvent.modifierFlags.contains(.shift)
        let current = state.normalizedPosition

        let next: Double
        if elapsed == 0 {
            let nudge = fine ? 0.01 : 0.03
            next = min(max(current + direction.sign * nudge, 0), 1)
        } else {
            let ramp = min(1.0, 0.45 + elapsed * 0.85)
            let speed = (fine ? 0.14 : 0.48) * ramp
            let delta = direction.sign * speed * 0.033
            next = min(max(current + delta, 0), 1)
        }

        if crossesDetent(from: current, to: next, notch: state.normalizedDefaultPosition) {
            StudioHaptics.alignment()
        }

        let targetValue = state.value(atNormalized: next)
        if targetValue != state.value {
            model.setValue(targetValue, for: id)
        } else if next != current, let r = state.range {
            let step = max(r.resolution, 1) * Int64(direction.sign)
            let clamped = min(max(state.value + step, r.minimum), r.maximum)
            if clamped != state.value {
                model.setValue(clamped, for: id)
            }
        }
    }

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

    private func reset() {
        model.resetControl(id)
        model.beginAdjustment(id)
    }
}

#if DEBUG
#Preview("Zoom rocker") {
    ZoomKnobControl(model: .preview(), id: .zoom)
        .padding()
        .frame(width: 220)
}
#endif
