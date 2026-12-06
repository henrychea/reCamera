//
//  FooterBar.swift
//  Translucent bottom bar: the Reapply on connect switch, its autosave status hint and Reset All.
//  Reset stays disabled until something actually differs from the hardware defaults.
//

import SwiftUI

struct FooterBar: View {
    let model: AppModel
    @Binding var showingResetAlert: Bool

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        // One row when the window is wide enough; the narrow studio inspector column drops
        // Reset All onto its own trailing line instead of truncating the toggle label.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                reapplyToggle
                statusHint
                Spacer(minLength: 6)
                resetButton
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    reapplyToggle
                    statusHint
                }
                HStack {
                    Spacer()
                    resetButton
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background {
            if reduceTransparency {
                Color(nsColor: .windowBackgroundColor)
            } else {
                Rectangle().fill(.ultraThinMaterial)
            }
        }
        .overlay(alignment: .top) {
            Rectangle().fill(.primary.opacity(0.08)).frame(height: 0.5)
        }
    }

    private var reapplyToggle: some View {
        Toggle(isOn: reapplyBinding) {
            HStack(spacing: 5) {
                Image(systemName: "arrow.trianglehead.2.clockwise.rotate.90")
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
                Text("Reapply on connect")
                    .lineLimit(1)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
        .fixedSize()
        .disabled(!model.showsControls)
    }

    private var resetButton: some View {
        Button {
            showingResetAlert = true
        } label: {
            Label("Reset All", systemImage: "arrow.counterclockwise")
                .lineLimit(1)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .fixedSize()
        .disabled(!model.showsControls || !model.hasModifiedControls)
    }

    @ViewBuilder
    private var statusHint: some View {
        if model.reapplyOnConnect {
            HStack(spacing: 4) {
                if model.isSavingPending {
                    Text("Saving…")
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .symbolRenderingMode(.hierarchical)
                    Text("Saved")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize()
            .contentTransition(.opacity)
            .animation(.easeOut(duration: 0.15), value: model.isSavingPending)
            .accessibilityLabel(model.isSavingPending ? "Saving" : "Saved")
        }
    }

    private var reapplyBinding: Binding<Bool> {
        Binding(
            get: { model.reapplyOnConnect },
            set: { model.setReapply($0) })
    }
}
