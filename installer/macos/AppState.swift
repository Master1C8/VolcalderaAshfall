import AppKit
import SwiftUI

enum InstallerPhase: Equatable { case preparing, installing, ready, failed }

struct InstallerCopy {
    let windowTitle = "VN Revival Languages for Volcaldera Ashfall Demo"
    let launchButton = "Launch Game"
    let chooseGameButton = "Choose Game Folder"
    let retryButton = "Retry"
    let waitHint = "Please keep this window open."
}

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var phase = InstallerPhase.preparing
    @Published private(set) var message = "Preparing installation…"
    let copy = InstallerCopy()
    private var installation: URL?
    private var hasStarted = false

    var phaseTitle: String {
        switch phase {
        case .preparing: copy.windowTitle
        case .installing: "Installing translations"
        case .ready: "Ready"
        case .failed: "Installation failed"
        }
    }

    func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        phase = .preparing
        message = "Finding Volcaldera Ashfall Demo…"
        if installation == nil { installation = InstallerCore.detect() }
        guard let root = installation, let resources = Bundle.main.resourceURL else {
            fail("Volcaldera Ashfall Demo was not found. Choose the demo folder.")
            return
        }
        let app = root.appendingPathComponent("AshfallGame.app").resolvingSymlinksInPath()
        if NSWorkspace.shared.runningApplications.contains(where: { $0.bundleURL?.resolvingSymlinksInPath().path == app.path }) {
            fail("Close Volcaldera Ashfall Demo before installing the translation.")
            return
        }

        phase = .installing
        message = "Installing all 28 VN Revival languages…"
        do {
            try await Task.detached(priority: .userInitiated) {
                try InstallerCore(root: root, resources: resources).install()
            }.value
            phase = .ready
            message = "All 28 languages installed. Choose your language in the game."
        } catch { fail(error.localizedDescription) }
    }

    func retry() async {
        hasStarted = false
        await start()
    }

    func chooseGameFolder() async {
        let panel = NSOpenPanel()
        panel.title = "Choose Volcaldera Ashfall Demo"
        panel.message = "Choose the folder containing AshfallGame.app and the game folder."
        panel.prompt = "Choose"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let resolved = InstallerCore.resolve(url) else {
            fail("Volcaldera Ashfall Demo was not found in that folder.")
            return
        }
        installation = resolved
        await retry()
    }

    func launchGame() {
        guard phase == .ready, let root = installation else { return }
        let common = root.deletingLastPathComponent()
        let manifest = common.deletingLastPathComponent().appendingPathComponent("appmanifest_5333400.acf")
        message = "Launching Volcaldera Ashfall Demo…"
        if common.lastPathComponent == "common", FileManager.default.fileExists(atPath: manifest.path),
           let steam = URL(string: "steam://rungameid/5333400"), NSWorkspace.shared.open(steam) {
            NSApplication.shared.terminate(nil)
            return
        }
        let options = NSWorkspace.OpenConfiguration()
        options.arguments = [root.path]
        Task {
            do {
                _ = try await NSWorkspace.shared.openApplication(at: root.appendingPathComponent("AshfallGame.app"),
                                                                configuration: options)
                NSApplication.shared.terminate(nil)
            } catch { fail(error.localizedDescription) }
        }
    }

    private func fail(_ reason: String) {
        phase = .failed
        message = reason
    }
}
