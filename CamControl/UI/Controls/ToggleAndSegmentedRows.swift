//
//  ToggleAndSegmentedRows.swift
//  Modern replacements for the two self-describing widgets: the Backlight Compensation switch and
//  the Anti-flicker segmented pill with an animated selection background.
//

import SwiftUI

// MARK: - Backlight Compensation

struct ToggleControlRow: View {
    let model: AppModel
    let id: ControlID

    var body: some View {
        if let state = model.state(id), state.supported {
            HStack(spacing: 6) {
                Image(systemName: id.systemImage)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
                    .frame(width: 16)
                Text(state.descriptor.displayName)
                    .font(.body.weight(.medium))
                Spacer(minLength: 6)
                Toggle("", isOn: binding(state))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }
        }
    }

    private func binding(_ state: ControlUIState) -> Binding<Bool> {
        Binding(
            get: { model.state(id)?.isToggledOn ?? false },
            set: { on in
                guard let range = state.range else { return }
                model.setValue(on ? range.maximum : range.minimum, for: id)
                model.beginAdjustment(id)
            })
    }
}

// MARK: - Anti-flicker

struct SegmentedControlRow: View {
    let model: AppModel
    let id: ControlID

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var selection

    var body: some View {
        if let state = model.state(id), state.supported {
            HStack(spacing: 6) {
                Image(systemName: id.systemImage)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
                    .frame(width: 16)
                Text(state.descriptor.displayName)
                    .font(.body.weight(.medium))
                Spacer(minLength: 6)
                segments(state)
            }
        }
    }

    private func segments(_ state: ControlUIState) -> some View {
        HStack(spacing: 2) {
            ForEach(state.flickerSegments, id: \.value) { segment in
                let selected = state.value == Int64(segment.value)
                Button {
                    model.setValue(Int64(segment.value), for: id)
                    model.beginAdjustment(id)
                } label: {
                    Text(segment.label)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .foregroundStyle(selected ? .primary : .secondary)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(.background)
                                    .shadow(color: .black.opacity(0.12), radius: 1, y: 0.5)
                                    .matchedGeometryEffect(id: "selection", in: selection)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(Capsule().fill(.primary.opacity(0.08)))
        .fixedSize()
        .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: state.value)
    }
}

#if DEBUG
#Preview("Toggle and segmented rows") {
    let model = AppModel.preview()
    VStack(spacing: 16) {
        ToggleControlRow(model: model, id: .backlight)
        SegmentedControlRow(model: model, id: .antiFlicker)
    }
    .padding()
    .frame(width: 420)
}
#endif
