//
//  ExposureDialControl.swift
//  Exposure time as a logarithmic shutter ruler drawn with `Canvas`: logarithmic tick spacing,
//  stop labels, an amber needle and a `GET_DEF` marker. An inline Auto capsule mirrors the Kelvin
//  control; while Auto is on the ruler dims and stops accepting input.
//

import SwiftUI

struct ExposureDialControl: View {
    let model: AppModel
    let pair: AutoPair

    @State private var isFineMode = false
    @State private var lastFraction: Double?

    private static let rulerHeight: CGFloat = 46
    /// Standard shutter stops as "1/fraction of a second" denominators, used for major ticks
    /// and their labels. Only stops inside the camera's range are drawn.
    private static let stops: [Double] = [10000, 5000, 2500, 2000, 1000, 500, 250, 125, 60, 30, 15, 8, 4, 2, 1]

    var body: some View {
        if let manual = model.state(pair.manualID), manual.supported {
            let auto = model.state(pair.autoID)
            let autoSupported = auto?.supported ?? false
            let autoOn = autoSupported && (auto?.isToggledOn ?? false)
            VStack(alignment: .leading, spacing: 6) {
                header(manual, autoOn: autoOn, autoSupported: autoSupported)
                ruler(manual, autoOn: autoOn)
            }
        }
    }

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
            Text(manual.displayText)
                .font(.callout.monospacedDigit())
                .fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .fixedSize()
                .contentShape(Rectangle())
                .onTapGesture(count: 2) { if !autoOn { reset() } }
        }
    }

    private func autoToggle(_ on: Bool) -> some View {
        Button {
            guard let range = model.state(pair.autoID)?.range else { return }
            model.setValue(on ? range.minimum : range.maximum, for: pair.autoID)
        } label: {
            Label("Auto", systemImage: on ? "a.circle.fill" : "a.circle")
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

    // MARK: - Ruler

    private func ruler(_ manual: ControlUIState, autoOn: Bool) -> some View {
        GeometryReader { geo in
            Canvas { context, size in
                draw(manual, in: &context, size: size)
            }
            .contentShape(Rectangle())
            .gesture(drag(manual, width: geo.size.width), including: autoOn ? .none : .all)
            .onTapGesture(count: 2) { if !autoOn { reset() } }
        }
        .frame(height: Self.rulerHeight)
        .opacity(autoOn ? 0.40 : 1)
        .allowsHitTesting(!autoOn)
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

    private func draw(_ manual: ControlUIState, in context: inout GraphicsContext, size: CGSize) {
        let centerY: CGFloat = 16
        let labelY = size.height - 7
        context.fill(
            Capsule().path(in: CGRect(x: 0, y: centerY - 8, width: size.width, height: 16)),
            with: .color(.primary.opacity(0.09)))

        guard let bounds = manual.sliderBounds else { return }
        // Minor ticks every 1/20 of the travel, majors at the standard stops.
        for step in 0...40 {
            let fraction = Double(step) / 40
            let x = size.width * fraction
            let isMajor = step % 5 == 0
            let tick = Path(CGRect(x: x, y: centerY - (isMajor ? 9 : 4), width: 0.75, height: isMajor ? 18 : 8))
            context.fill(tick, with: .color(.primary.opacity(isMajor ? 0.42 : 0.18)))
        }
        // Stop labels beneath the major ticks, where a standard shutter stop maps inside the range.
        for label in Self.stopLabels(manual) {
            let x = size.width * label.fraction
            let text = context.resolve(Text(label.text)
                .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary))
            context.draw(text, at: CGPoint(x: x, y: labelY), anchor: .center)
        }
        // GET_DEF marker: a small triangle above the ruler.
        if let notch = manual.normalizedDefaultPosition {
            let x = size.width * notch
            var triangle = Path()
            triangle.move(to: CGPoint(x: x - 3.5, y: centerY - 12))
            triangle.addLine(to: CGPoint(x: x + 3.5, y: centerY - 12))
            triangle.addLine(to: CGPoint(x: x, y: centerY - 7))
            triangle.closeSubpath()
            context.fill(triangle, with: .color(.primary.opacity(0.45)))
        }
        // Amber needle, plus a soft fill behind it.
        let needleX = size.width * manual.normalizedPosition
        context.fill(
            Path(CGRect(x: 0, y: centerY - 7, width: needleX, height: 14)),
            with: .color(StudioColor.exposureAmber.opacity(0.18)))
        context.fill(
            Capsule().path(in: CGRect(x: needleX - 1.5, y: centerY - 12, width: 3, height: 24)),
            with: .color(StudioColor.exposureAmber))
    }

    /// The standard shutter stops that fall inside the camera's native range, with the fraction
    /// of slider travel each sits at (logarithmic, matching the slider). Native unit is 100 µs.
    /// Stops that land too close together or too near an edge to read are dropped.
    private static func stopLabels(_ manual: ControlUIState) -> [(text: String, fraction: Double)] {
        guard let range = manual.range else { return [] }
        var kept: [(text: String, fraction: Double)] = []
        for denominator in stops {
            let native = Int64(10_000 / denominator)
            guard native >= range.minimum, native <= range.maximum else { continue }
            let fraction = manual.normalizedPosition(of: native)
            guard fraction > 0.04, fraction < 0.96 else { continue }
            if let last = kept.last, fraction - last.fraction < 0.10 { continue }
            kept.append(("1/\(Int(denominator))", fraction))
        }
        return kept
    }

    private func drag(_ manual: ControlUIState, width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard manual.sliderBounds != nil, width > 0 else { return }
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
#Preview("Exposure ruler") {
    ExposureDialControl(model: .preview(), pair: ControlCatalog.autoPairs[0])
        .padding()
        .frame(width: 420)
}
#endif
