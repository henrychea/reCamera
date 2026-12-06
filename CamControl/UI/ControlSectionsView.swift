//
//  ControlSectionsView.swift
//  Glass cards for Exposure & Color, Image and Framing. Unsupported controls are absent (the
//  model's renderable rows never include them) and an empty section is dropped entirely.
//  Framing pairs the 2D Pan/Tilt pad with the Zoom knob when the camera supports them, and
//  falls back to a single-axis precision slider when only Pan or only Tilt exists.
//

import SwiftUI

struct ControlSectionsView: View {
    let model: AppModel

    var body: some View {
        VStack(spacing: 12) {
            section(.exposureColor)
            section(.image)
            section(.framing)
        }
    }

    @ViewBuilder
    private func section(_ group: ControlGroup) -> some View {
        let rows = model.renderableRows(in: group)
        let framing = group == .framing ? framingLayout : nil
        let covered = group == .framing ? framingCoveredIDs : []
        let remaining = rows.filter { !covered.contains($0.id) }
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                header(group)
                if let framing {
                    framing
                }
                if !remaining.isEmpty {
                    VStack(spacing: 10) {
                        ForEach(remaining) { row($0) }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .studioCard()
        }
    }

    private func header(_ group: ControlGroup) -> some View {
        Label {
            Text(group.title)
        } icon: {
            Image(systemName: group.systemImage)
                .symbolRenderingMode(.hierarchical)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.secondary)
    }

    // MARK: - Framing layout

    private var hasPanTilt: Bool {
        (model.state(.pan)?.supported ?? false) && (model.state(.tilt)?.supported ?? false)
    }

    private var hasZoom: Bool { model.state(.zoom)?.supported ?? false }

    /// Control ids the custom framing layout already renders.
    private var framingCoveredIDs: Set<ControlID> {
        var ids: Set<ControlID> = []
        if hasPanTilt { ids.formUnion([.pan, .tilt]) }
        if hasZoom { ids.insert(.zoom) }
        return ids
    }

    private var framingLayout: AnyView? {
        if hasPanTilt, hasZoom {
            return AnyView(HStack(alignment: .top, spacing: 12) {
                ZoomKnobControl(model: model, id: .zoom)
                    .frame(width: 130)
                PanTiltPad(model: model, panID: .pan, tiltID: .tilt)
            })
        }
        if hasPanTilt {
            return AnyView(PanTiltPad(model: model, panID: .pan, tiltID: .tilt))
        }
        if hasZoom {
            return AnyView(ZoomKnobControl(model: model, id: .zoom))
        }
        return nil
    }

    // MARK: - Rows

    @ViewBuilder
    private func row(_ row: ControlRow) -> some View {
        switch row {
        case .autoPair(let pair):
            if pair.manualID == .whiteBalanceTemp {
                KelvinSpectrumSlider(model: model, pair: pair)
            } else {
                ExposureDialControl(model: model, pair: pair)
            }
        case .single(let id):
            switch model.state(id)?.descriptor.kind {
            case .slider:    PrecisionSlider(model: model, id: id)
            case .toggle:    ToggleControlRow(model: model, id: id)
            case .segmented: SegmentedControlRow(model: model, id: id)
            case .none:      EmptyView()
            }
        }
    }
}

#if DEBUG
#Preview("Control sections") {
    ScrollView {
        ControlSectionsView(model: .preview())
            .padding(14)
    }
    .frame(width: 380, height: 700)
}
#endif
