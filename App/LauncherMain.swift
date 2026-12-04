import AppKit

@MainActor
final class LauncherDelegate: NSObject, NSApplicationDelegate {
    private var launcher: Process?

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let workspace = Bundle.main.object(forInfoDictionaryKey: "WarframeWorkspace") as? String else {
            showError("Не удалось определить папку проекта.")
            return
        }

        let script = URL(fileURLWithPath: workspace, isDirectory: true)
            .appendingPathComponent("BuildScripts/evaluate-warframe.sh")
        guard FileManager.default.isExecutableFile(atPath: script.path) else {
            showError("Верните папку проекта на место, чтобы открыть лаунчер.")
            return
        }

        let process = Process()
        process.executableURL = script
        process.arguments = ["launch"]
        process.terminationHandler = { process in
            let status = process.terminationStatus
            Task { @MainActor in
                if status == 0 {
                    NSApp.terminate(nil)
                } else if status == 73 {
                    self.showError("Окно Warframe уже открыто.")
                } else if status == 75 {
                    self.showError("Закройте игру, чтобы снова открыть лаунчер и изменить настройки.")
                } else {
                    self.showError("Лаунчер завершился с кодом \(status).")
                }
            }
        }

        do {
            try process.run()
            launcher = process
        } catch {
            showError(error.localizedDescription)
        }
    }

    private func showError(_ message: String) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = "Warframe Launcher"
        alert.informativeText = message
        alert.addButton(withTitle: "ОК")
        alert.runModal()
        NSApp.terminate(nil)
    }
}

@main
struct LauncherMain {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = LauncherDelegate()
        app.delegate = delegate
        app.run()
    }
}
