//
//  CamControlApp.swift
//
//  App entry point. Owns the app-scoped collaborators: the one shared ProfileStore and
//  the window-independent ReapplyService, wired to the AppModel so a background reapply
//  refreshes the camera on screen.
//

import AppKit
import SwiftUI

@main
struct CamControlApp: App {
    @State private var model: AppModel
    /// Kept alive for the app's lifetime — reapply-on-connect must run with no window
    /// open (menu-bar accessory mode). Nil only in the SwiftUI preview host.
    @State private var reapplyService: ReapplyService?

    init() {
        if ProcessInfo.isRunningForPreviews {
            _model = State(initialValue: AppModel(isPreview: true))
            _reapplyService = State(initialValue: nil)
            return
        }
        USBCameraService.shared.start()
        let store = ProfileStore()
        let model = AppModel(store: store)
        let service = ReapplyService(store: store)
        service.onReapplied = { key in model.reapplyDidApply(to: key) }
        service.start()
        model.start()
        // Save an edit still waiting for its settle read-back before the process exits.
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { model.flushPendingSave() }
        }
        _model = State(initialValue: model)
        _reapplyService = State(initialValue: service)
    }

    var body: some Scene {
        Window("re:Camera", id: "main") {
            ContentView()
                .environment(model)
        }
        // Size limits come from ContentView's frame bounds (min 520×580); the user resizes
        // freely above them, which is what makes the wide studio split reachable.
        .windowResizability(.contentMinSize)
        .defaultSize(width: WindowMetrics.defaultWidth, height: WindowMetrics.preferredHeight)

        // Always visible — the app's stable home, and the only handle on it while the main
        // window is closed and the app is a Dock-less accessory.
        MenuBarExtra("re:Camera", image: "StatusIcon") {
            MenuBarMenu(model: model)
        }

        Settings {
            SettingsView()
        }
    }
}

/// The status-item dropdown. Open/About/Settings also activate the app: in accessory mode a
/// window opened from the menu bar would otherwise appear behind the frontmost app.
private struct MenuBarMenu: View {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Section {
            Label {
                Text(model.selectedCamera?.name ?? "No camera")
            } icon: {
                Image(systemName: "web.camera.fill")
            }
            Text(reapplySummary)
        }

        Button {
            openWindow(id: "main")
            NSApp.activate()
        } label: {
            Label("Show re:Camera", systemImage: "macwindow")
        }
        .keyboardShortcut("1", modifiers: .command)

        Toggle(isOn: reapplyBinding) {
            Label("Reapply on Connect", systemImage: "arrow.trianglehead.2.clockwise.rotate.90")
        }
        .disabled(!model.showsControls)

        Divider()

        Button {
            openSettings()
            NSApp.activate()
        } label: {
            Label("Settings…", systemImage: "gearshape")
        }
        .keyboardShortcut(",", modifiers: .command)

        // The standard panel picks up the copyright from Info.plist and the link from Credits.rtf.
        Button {
            NSApp.orderFrontStandardAboutPanel()
            NSApp.activate()
        } label: {
            Label("About re:Camera", systemImage: "info.circle")
        }

        Divider()

        Button {
            NSApp.terminate(nil)
        } label: {
            Label("Quit re:Camera", systemImage: "power")
        }
        .keyboardShortcut("q", modifiers: .command)
    }

    private var reapplySummary: String {
        guard let camera = model.selectedCamera else { return "No camera connected" }
        guard camera.isControllable else { return "Settings can’t be adjusted" }
        return model.reapplyOnConnect ? "Auto-reapply On" : "Auto-reapply Off"
    }

    private var reapplyBinding: Binding<Bool> {
        Binding(
            get: { model.reapplyOnConnect },
            set: { model.setReapply($0) })
    }
}

extension ProcessInfo {
    /// True only inside Xcode's SwiftUI preview host — not in a normal debug run.
    static var isRunningForPreviews: Bool {
        processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }
}
