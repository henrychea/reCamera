//
//  ViewfinderView.swift
//  The cinema viewfinder hero: pure dark surface, floating camera picker pill, HUD utility
//  cluster (grid, mirror, resolution), transient live-adjustment toast and the empty/access
//  placeholders.
//

import SwiftUI

struct ViewfinderView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @AppStorage("hudHoverOnly") private var hudHoverOnly = false
    @State private var showsGrid = false
    @State private var mirrorsPreview = false
    @State private var isHovering = false

    /// System Settings › Privacy & Security › Camera, where the user can grant access.
    private static let cameraPrivacySettingsURL =
        URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")!

    var body: some View {
        ZStack {
            StudioColor.viewfinder
            previewContent
                .scaleEffect(x: mirrorsPreview ? -1 : 1, y: 1)
            if showsGrid { gridOverlay }
            pills
            toast
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(.white.opacity(0.10), lineWidth: 1)
        }
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.18), value: model.activeAdjustment)
    }

    // MARK: - Live preview / placeholders

    @ViewBuilder
    private var previewContent: some View {
        if model.selectedCamera == nil {
            placeholder(icon: "video.slash.fill",
                        title: "No Camera Connected",
                        subtitle: "Connect a USB camera to begin")
        } else if model.cameraAccess == .denied {
            placeholder(icon: "lock.shield.fill",
                        title: "Camera Access Needed",
                        subtitle: "Allow camera access in System Settings to see the preview") {
                Button("Open Privacy & Security") { openURL(Self.cameraPrivacySettingsURL) }
                    .controlSize(.small)
                    .padding(.top, 4)
            }
        } else if model.cameraAccess == .restricted {
            placeholder(icon: "lock.shield.fill",
                        title: "Camera Access Restricted",
                        subtitle: "Camera access is restricted on this Mac")
        } else if showsLivePreview {
            CameraPreview(session: model.preview.session)
        }
    }

    private var showsLivePreview: Bool {
        model.selectedCamera != nil && model.cameraAccess == .authorized
    }

    private func placeholder(
        icon: String, title: LocalizedStringKey, subtitle: LocalizedStringKey,
        @ViewBuilder action: () -> some View = { EmptyView() }
    ) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(.white.opacity(0.35))
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
            Text(subtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(.white.opacity(0.45))
            action()
        }
        .environment(\.colorScheme, .dark)
        .padding()
        .multilineTextAlignment(.center)
    }

    // MARK: - Rule-of-thirds grid

    private var gridOverlay: some View {
        Canvas { context, size in
            for step in 1..<3 {
                let fraction = CGFloat(step) / 3
                var vertical = Path()
                vertical.move(to: CGPoint(x: size.width * fraction, y: 0))
                vertical.addLine(to: CGPoint(x: size.width * fraction, y: size.height))
                context.stroke(vertical, with: .color(.white.opacity(0.30)), lineWidth: 0.5)
                var horizontal = Path()
                horizontal.move(to: CGPoint(x: 0, y: size.height * fraction))
                horizontal.addLine(to: CGPoint(x: size.width, y: size.height * fraction))
                context.stroke(horizontal, with: .color(.white.opacity(0.30)), lineWidth: 0.5)
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Floating pills

    private var pills: some View {
        VStack {
            HStack(alignment: .top) {
                cameraPill
                Spacer()
                utilityCluster
                    .opacity(hudVisible ? 1 : 0.65)
            }
            Spacer()
        }
        .padding(10)
    }

    private var hudVisible: Bool { !hudHoverOnly || isHovering }

    /// Frosted dark glass over the feed, or an opaque dark surface under Reduce Transparency.
    private var glass: AnyShapeStyle {
        reduceTransparency
            ? AnyShapeStyle(Color(white: 0.16).opacity(0.95))
            : AnyShapeStyle(.ultraThinMaterial)
    }

    /// Camera picker pill. The capsule backdrop is drawn behind the `Menu`: a borderless menu
    /// button paints no background of its own, so the label would otherwise float on the feed.
    private var cameraPill: some View {
        ZStack(alignment: .leading) {
            Capsule()
                .fill(glass)
                .overlay(Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 0.5))
            Menu {
                if model.cameras.isEmpty {
                    Text("No camera")
                }
                ForEach(model.cameras) { camera in
                    Button {
                        model.selectedCameraID = camera.id
                    } label: {
                        if camera.id == model.selectedCameraID {
                            Label(camera.name, systemImage: "checkmark")
                        } else {
                            Label(camera.name, systemImage: camera.isControllable
                                  ? "web.camera.fill" : "laptopcomputer")
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 7, height: 7)
                    Text(model.selectedCamera?.name ?? "No camera")
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .font(.callout.weight(.medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .contentShape(Capsule())
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .disabled(model.cameras.isEmpty)
            .accessibilityLabel("Camera")
            .accessibilityValue(model.selectedCamera?.name ?? "No camera")
        }
        .environment(\.colorScheme, .dark)
        .fixedSize()
    }

    private var statusColor: Color {
        if model.cameraAccess == .denied || model.cameraAccess == .restricted {
            return .orange
        }
        guard let camera = model.selectedCamera else { return .gray }
        return camera.isControllable ? StudioColor.live : .gray
    }

    private var utilityCluster: some View {
        HStack(spacing: 6) {
            hudToggle("grid", help: "Rule-of-thirds grid", isOn: showsGrid) {
                showsGrid.toggle()
            }
            hudToggle("arrow.left.and.right.righttriangle.left.righttriangle.right",
                      help: "Mirror preview", isOn: mirrorsPreview) {
                mirrorsPreview.toggle()
            }
            if let label = model.preview.resolutionLabel {
                Text(label)
                    .font(.caption2.weight(.medium).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background {
                        Capsule()
                            .fill(glass)
                            .overlay(Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
                            .environment(\.colorScheme, .dark)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .animation(.easeOut(duration: 0.15), value: hudVisible)
    }

    private func hudToggle(_ symbol: String, help: LocalizedStringKey,
                           isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isOn ? .white : .white.opacity(0.55))
                .frame(width: 26, height: 26)
                .background {
                    Circle()
                        .fill(glass)
                        .overlay(Circle().strokeBorder(.white.opacity(0.12), lineWidth: 0.5))
                        .environment(\.colorScheme, .dark)
                }
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
        .accessibilityValue(isOn ? "On" : "Off")
    }

    // MARK: - Live adjustment toast

    @ViewBuilder
    private var toast: some View {
        if let id = model.activeAdjustment, let state = model.state(id), state.supported {
            VStack {
                Spacer()
                HStack(spacing: 8) {
                    Image(systemName: id.systemImage)
                        .symbolRenderingMode(.hierarchical)
                    Text(state.descriptor.displayName)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.white.opacity(0.75))
                    Text(state.displayText)
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .fontDesign(.rounded)
                        .contentTransition(.numericText())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(glass).environment(\.colorScheme, .dark))
                .padding(.bottom, 14)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .accessibilityHidden(true)
            }
        }
    }
}

#if DEBUG
#Preview("Viewfinder") {
    ViewfinderView()
        .environment(AppModel.preview())
        .frame(width: 560, height: 340)
        .padding()
}
#endif
