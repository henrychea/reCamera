//
//  ContentView.swift
//
//  The main window shell. Adaptive between two layouts: a compact vertical stack (viewfinder on
//  top, scrollable control cards, pinned footer) below the split threshold, and a wide studio
//  split (large viewfinder left, 340pt inspector right) at or above it.
//

import SwiftUI

struct ContentView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var showingResetAlert = false

    var body: some View {
        GeometryReader { geo in
            if geo.size.width >= WindowMetrics.splitThreshold {
                wideLayout
            } else {
                compactLayout(width: geo.size.width)
            }
        }
        .frame(minWidth: WindowMetrics.minWidth, maxWidth: WindowMetrics.maxWidth,
               minHeight: WindowMetrics.minHeight, maxHeight: .infinity)
        .background(WindowAccessor())
        .task {
            await model.requestCameraAccessIfNeeded()
        }
        .onAppear {
            model.setPreviewActive(scenePhase == .active)
            DockPresence.mainWindowVisible(true)
        }
        .onDisappear {
            model.setPreviewActive(false)
            DockPresence.mainWindowVisible(false)
        }
        .onChange(of: scenePhase) { _, phase in
            model.setPreviewActive(phase == .active)
        }
        .onChange(of: model.selectedCameraID) {
            showingResetAlert = false
        }
        .alert("Reset \(model.selectedCamera?.name ?? "camera") to defaults?",
               isPresented: $showingResetAlert) {
            Button("Reset", role: .destructive) { model.resetToDefaults() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This resets all settings to the camera’s built-in defaults. This can’t be undone.")
        }
    }

    // MARK: - Compact vertical layout

    private func compactLayout(width: CGFloat) -> some View {
        VStack(spacing: 0) {
            ViewfinderView()
                .frame(maxWidth: .infinity)
                .frame(height: compactPreviewHeight(for: width))
                .padding([.top, .horizontal], 14)
                .padding(.bottom, 12)
            scrollableInspector
            FooterBar(model: model, showingResetAlert: $showingResetAlert)
        }
    }

    /// Viewfinder height in the compact column: the aspect-correct height for the available
    /// width (minus the 14pt side insets), capped so tall formats never crowd out the controls.
    private func compactPreviewHeight(for width: CGFloat) -> CGFloat {
        min(400, max(120, (width - 28) / previewAspectRatio))
    }

    // MARK: - Wide studio split

    private var wideLayout: some View {
        HStack(spacing: 0) {
            ViewfinderView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(14)
            VStack(spacing: 0) {
                scrollableInspector
                FooterBar(model: model, showingResetAlert: $showingResetAlert)
                    .frame(width: 340)
            }
            .frame(width: 340)
        }
    }

    // MARK: - Inspector

    private var scrollableInspector: some View {
        ScrollView {
            Group {
                if model.showsControls {
                    ControlSectionsView(model: model)
                } else if model.emptyState != nil {
                    emptyStateView
                }
            }
            .padding(14)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder
    private var emptyStateView: some View {
        if let empty = model.emptyState {
            ContentUnavailableView {
                Label { Text(empty.title) } icon: { Image(systemName: empty.systemImage) }
            } description: {
                Text(empty.description)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 260)
        }
    }

    private var previewAspectRatio: CGFloat {
        if model.selectedCamera != nil, model.cameraAccess == .authorized,
           let ratio = model.preview.aspectRatio {
            return ratio
        }
        return 16.0 / 9.0
    }
}

#if DEBUG
#Preview("Controllable camera") {
    ContentView()
        .environment(AppModel.preview())
        .frame(width: 580, height: 780)
}

#Preview("Uncontrollable (built-in)") {
    ContentView()
        .environment(AppModel.preview(
            selected: PreviewFixtures.builtInCamera.id,
            controls: PreviewFixtures.unsupportedControls))
        .frame(width: 580, height: 780)
}

#Preview("Controllable, no controls") {
    ContentView()
        .environment(AppModel.preview(controls: PreviewFixtures.unsupportedControls))
        .frame(width: 580, height: 780)
}

#Preview("Partial support") {
    ContentView()
        .environment(AppModel.preview(controls: PreviewFixtures.partialControls))
        .frame(width: 580, height: 780)
}

#Preview("No camera") {
    ContentView()
        .environment(AppModel.preview(cameras: [], selected: nil, controls: []))
        .frame(width: 580, height: 780)
}

#Preview("Access denied") {
    ContentView()
        .environment(AppModel.preview(access: .denied))
        .frame(width: 580, height: 780)
}

#Preview("Access restricted") {
    ContentView()
        .environment(AppModel.preview(access: .restricted))
        .frame(width: 580, height: 780)
}
#endif
