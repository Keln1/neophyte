import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class LauncherModel: ObservableObject {
    @Published var activity: String?
    @Published var message: String?
    @Published var showsSettings = false
    @Published private(set) var waitingForAppleDownload = false
    @Published private(set) var hasRuntime = false
    @Published private(set) var hasLauncher = false
    @Published private(set) var hasSteamBridge = false

    private let files = FileManager.default
    private let data: URL
    private let resources: URL
    private var downloadWatch: Task<Void, Never>?

    init() {
        let support = URL.applicationSupportDirectory.appending(path: "Warframe Mini", directoryHint: .isDirectory)
        data = UserDefaults.standard.string(forKey: "ExistingEvaluationDirectory")
            .map { URL(fileURLWithPath: $0, isDirectory: true) } ?? support
        resources = Bundle.main.bundleURL.appending(path: "Contents/Resources")
        refresh()
    }

    var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    func showDataFolder() {
        do {
            try files.createDirectory(at: data, withIntermediateDirectories: true)
            NSWorkspace.shared.open(data)
        } catch {
            message = error.localizedDescription
        }
    }

    private func refresh() {
        hasRuntime = files.isExecutableFile(atPath: data.appending(path: "runtime/bin/wine").path)
            && files.fileExists(atPath: data.appending(path: "runtime/lib/apple-d3dmetal/external/libd3dshared.dylib").path)
        let users = data.appending(path: "prefix/drive_c/users", directoryHint: .isDirectory)
        let profiles = (try? files.contentsOfDirectory(at: users, includingPropertiesForKeys: nil)) ?? []
        hasLauncher = hasRuntime && profiles.contains {
            files.fileExists(atPath: $0.appending(path: "AppData/Local/Warframe/Downloaded/Public/Tools/Launcher.exe").path)
        }
        let bridge = data.appending(path: "steam-bridge", directoryHint: .isDirectory)
        hasSteamBridge = ["steam.exe", "steamclient64.dll", "x86_64-windows/lsteamclient.dll", "x86_64-unix/lsteamclient.so"]
            .allSatisfy { files.fileExists(atPath: bridge.appending(path: $0).path) }
    }

    func getAppleRuntime() {
        guard downloadWatch == nil, activity == nil, !hasRuntime else { return }
        message = nil
        guard NSWorkspace.shared.open(AppleRuntimeDownload.page) else {
            message = "Could not open Apple Developer Downloads."
            return
        }

        let downloads = files.urls(for: .downloadsDirectory, in: .userDomainMask)[0]
        do {
            var watch = try AppleRuntimeDownload(directory: downloads)
            waitingForAppleDownload = true
            downloadWatch = Task { [weak self] in
                for _ in 0..<900 {
                    do {
                        try await Task.sleep(for: .seconds(2))
                        guard let self, !Task.isCancelled else { return }
                        if let image = try watch.completedImage() {
                            self.downloadWatch = nil
                            self.waitingForAppleDownload = false
                            self.importGraphicsImage(image)
                            return
                        }
                    } catch is CancellationError {
                        return
                    } catch {
                        self?.stopWaitingForAppleDownload()
                        self?.message = "Could not watch Downloads. Choose the Apple disk image manually."
                        return
                    }
                }
                self?.stopWaitingForAppleDownload()
                self?.message = "The Apple disk image was not detected. Choose the downloaded image manually."
            }
        } catch {
            message = "Could not access Downloads. Choose the Apple disk image manually."
        }
    }

    func stopWaitingForAppleDownload() {
        downloadWatch?.cancel()
        downloadWatch = nil
        waitingForAppleDownload = false
    }

    func chooseGraphicsImage() {
        stopWaitingForAppleDownload()
        chooseFile(extensions: ["dmg"]) { url in
            self.importGraphicsImage(url)
        }
    }

    private func importGraphicsImage(_ url: URL) {
        perform("Importing graphics runtime…") {
            try await self.run("prepare-bundled-runtime.sh", [url.path])
            self.message = "Graphics runtime is ready."
        }
    }

    func chooseInstaller() {
        chooseFile(extensions: ["msi", "exe"]) { url in
            self.perform("Installing Warframe…") {
                try await self.install(url)
            }
        }
    }

    func downloadInstaller() {
        perform("Downloading the official Warframe installer…") {
            guard let source = URL(string: "https://content.warframe.com/dl/Warframe.msi") else {
                throw Failure("The installer URL is unavailable.")
            }
            let (temporary, response) = try await URLSession.shared.download(from: source)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  http.url?.scheme == "https", http.url?.host == "content.warframe.com" else {
                throw Failure("Digital Extremes did not return the installer.")
            }
            let downloads = self.data.appending(path: "downloads", directoryHint: .isDirectory)
            try self.files.createDirectory(at: downloads, withIntermediateDirectories: true)
            let installer = downloads.appending(path: "Warframe-\(UUID().uuidString).msi")
            try self.files.moveItem(at: temporary, to: installer)
            self.activity = "Installing Warframe…"
            try await self.install(installer)
        }
    }

    private func install(_ url: URL) async throws {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let header = try file.read(upToCount: 8) ?? Data()
        let msi = Data([0xd0, 0xcf, 0x11, 0xe0, 0xa1, 0xb1, 0x1a, 0xe1])
        let valid = url.pathExtension.lowercased() == "msi" ? header == msi : header.starts(with: [0x4d, 0x5a])
        guard valid else { throw Failure("Choose an official MSI or EXE from the Warframe website.") }

        try await run("evaluate-warframe.sh", ["install", url.path])
        refresh()
        guard hasLauncher else {
            throw Failure("Launcher.exe was not installed. If you chose the offline EXE, keep all its .bNN files beside it or try the official MSI.")
        }
        message = "Installation complete. The official launcher will download and update the game files."
    }

    func play(metalHUD: Bool, metal4: Bool, steam: Bool = false) {
        guard activity == nil else { return }
        var arguments = ["launch"]
        var environment = [
            "WARFRAME_METAL_HUD": metalHUD ? "1" : "0",
            "WARFRAME_D3DM_MTL4": metal4 ? "1" : "0"
        ]
        if steam {
            guard let steamApp = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.valvesoftware.steam") else {
                message = "Install Steam for macOS, sign in, and try again."
                return
            }
            guard !NSRunningApplication.runningApplications(withBundleIdentifier: "com.valvesoftware.steam").isEmpty else {
                NSWorkspace.shared.open(steamApp)
                message = "Sign in to Steam, then click Play with Steam again."
                return
            }
            let supportClient = URL.applicationSupportDirectory.appending(
                path: "Steam/Steam.AppBundle/Steam/Contents/MacOS", directoryHint: .isDirectory
            )
            let appClient = steamApp.appending(path: "Contents/MacOS", directoryHint: .isDirectory)
            guard let client = [supportClient, appClient].first(where: {
                files.fileExists(atPath: $0.appending(path: "steamclient.dylib").path)
            }) else {
                message = "Steam is still setting up. Wait for the Steam window, then try again."
                return
            }
            arguments.append("--steam")
            environment["WARFRAME_STEAM_CLIENT_DIR"] = client.path
        }
        perform("Running Warframe Launcher…") {
            try await self.run("evaluate-warframe.sh", arguments, overrides: environment)
        }
    }

    private func chooseFile(extensions: [String], action: (URL) -> Void) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = extensions.compactMap { UTType(filenameExtension: $0) }
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { action(url) }
    }

    private func perform(_ label: String, work: @escaping @MainActor () async throws -> Void) {
        guard activity == nil else { return }
        activity = label
        message = nil
        Task {
            defer { activity = nil; refresh() }
            do { try await work() }
            catch { message = error.localizedDescription }
        }
    }

    private func run(_ script: String, _ arguments: [String], overrides: [String: String] = [:]) async throws {
        try files.createDirectory(at: data, withIntermediateDirectories: true)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [resources.appending(path: "BuildScripts/\(script)").path] + arguments
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin"
        environment["WARFRAME_DATA_DIR"] = data.path
        environment["WARFRAME_REDIST_DIR"] = data.appending(path: "apple-import").path
        environment["WARFRAME_BASE_RUNTIME"] = resources.appending(path: "Wine").path
        process.environment = environment.merging(overrides) { _, value in value }
        let log = data.appending(path: "mini-launcher.log")
        if !files.fileExists(atPath: log.path) { files.createFile(atPath: log.path, contents: nil) }
        let output = try FileHandle(forWritingTo: log)
        try output.seekToEnd()
        defer { try? output.close() }
        process.standardOutput = output
        process.standardError = output
        let status: Int32 = try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }
            do { try process.run() }
            catch { continuation.resume(throwing: error) }
        }

        if status == 73 && arguments.first == "launch" {
            message = "Warframe Launcher is already open."
        } else if status == 75 {
            throw Failure("Close Warframe before opening its launcher.")
        } else if status != 0 {
            throw Failure("The operation exited with code \(status). Log: \(log.path)")
        }
    }

    struct Failure: LocalizedError {
        let text: String
        init(_ text: String) { self.text = text }
        var errorDescription: String? { text }
    }
}

@main
struct MiniLauncher: App {
    @StateObject private var model = LauncherModel()
    @StateObject private var updates = AppUpdates()

    var body: some Scene {
        Window("Neophyte", id: "launcher") {
            LauncherView(model: model, updates: updates)
        }
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") { updates.check() }
            }
        }
    }
}

private struct LauncherView: View {
    @ObservedObject var model: LauncherModel
    @ObservedObject var updates: AppUpdates
    @AppStorage("MetalHUD") private var metalHUD = false
    @AppStorage("Metal4") private var metal4 = true

    @Environment(\.colorScheme) private var colorScheme

    private let raspberry = Color(red: 0.79, green: 0.0, blue: 0.26)
    private var surface: Color {
        colorScheme == .dark
            ? Color(red: 0.18, green: 0.11, blue: 0.14)
            : Color(red: 1.0, green: 0.97, blue: 0.98)
    }
    private var canvas: Color {
        colorScheme == .dark
            ? Color(red: 0.12, green: 0.085, blue: 0.10)
            : .white
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if model.showsSettings {
                settings
            } else {
                home
            }
            if let message = model.message {
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            HStack(spacing: 6) {
                if let activity = model.activity {
                    ProgressView().controlSize(.small)
                    Text(activity)
                } else if model.waitingForAppleDownload {
                    ProgressView().controlSize(.small)
                    Text("Waiting for the Apple download…")
                } else {
                    Image(systemName: model.hasLauncher || model.hasRuntime ? "checkmark.circle" : "arrow.down.circle")
                        .accessibilityHidden(true)
                    Text(model.hasLauncher ? "Launcher installed" : model.hasRuntime ? "Graphics runtime ready" : "Setup required")
                }
                Spacer()
                Text("v\(model.version)").monospacedDigit()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(width: 520, alignment: .leading)
        .background(canvas)
        .tint(raspberry)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    model.showsSettings.toggle()
                } label: {
                    Label(model.showsSettings ? "Home" : "Settings",
                          systemImage: model.showsSettings ? "chevron.left" : "gearshape")
                }
                .help(model.showsSettings ? "Home" : "Settings")
                .keyboardShortcut(",", modifiers: .command)
            }
        }
        .toolbarTitleDisplayMode(.inline)
    }

    private var home: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 18) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 92, height: 92)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text("Warframe")
                        .font(.system(size: 28, weight: .semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text(homeDetail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            if model.hasLauncher {
                Label(
                    "Before launching the game, open the gear menu in Warframe Launcher and set Graphics API to DirectX 12.",
                    systemImage: "info.circle.fill"
                )
                .font(.callout.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            HStack(spacing: 10) {
                Spacer(minLength: 0)
                if model.hasLauncher {
                    if model.hasSteamBridge {
                        Button("Play with Steam") { model.play(metalHUD: metalHUD, metal4: metal4, steam: true) }
                            .buttonStyle(.bordered)
                            .help("Use your session from Steam for macOS")
                    }
                    primary("Play", icon: "play.fill") {
                        model.play(metalHUD: metalHUD, metal4: metal4)
                    }
                    .keyboardShortcut(.defaultAction)
                } else if model.hasRuntime {
                    Button("Choose MSI or EXE…") { model.chooseInstaller() }
                        .buttonStyle(.bordered)
                    primary("Download and Install", icon: "arrow.down") { model.downloadInstaller() }
                } else {
                    if model.waitingForAppleDownload {
                        Button("Stop Waiting") { model.stopWaitingForAppleDownload() }
                    }
                    Button("Choose DMG…") { model.chooseGraphicsImage() }
                        .buttonStyle(.bordered)
                    if !model.waitingForAppleDownload {
                        primary("Get Apple Runtime", icon: "arrow.down") { model.getAppleRuntime() }
                    }
                }
            }
            .controlSize(.large)
            .disabled(model.activity != nil)
        }
        .padding(18)
        .background(surface, in: .rect(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(raspberry.opacity(0.18))
                .allowsHitTesting(false)
        }
    }

    private var homeDetail: String {
        if model.hasLauncher { return "Open the official launcher to update and play Warframe." }
        if model.hasRuntime { return "Download the official installer or choose a file you already have." }
        if model.waitingForAppleDownload {
            return "Download the Evaluation Environment to Downloads. Neophyte will import it automatically."
        }
        return "Get Apple’s Evaluation Environment to enable DirectX 12."
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Settings").font(.title2.bold()).accessibilityAddTraits(.isHeader)
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Metal HUD")
                    Text("Show FPS and frame time in the game overlay.").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Metal HUD", isOn: $metalHUD)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Graphics Mode")
                    Text("Metal 4 is the default. Try Metal 3 for compatibility.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Picker("Graphics Mode", selection: $metal4) {
                    Text("Metal 4").tag(true)
                    Text("Metal 3").tag(false)
                }
                .labelsHidden()
                .fixedSize()
            }
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Automatic Updates")
                    Text("Download and install Neophyte updates when the app quits.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Automatic Updates", isOn: $updates.automaticInstallation)
                    .labelsHidden()
                    .toggleStyle(.switch)
            }
            Divider()
            HStack {
                Text("Changes apply the next time you open Warframe Launcher.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 16)
                Button {
                    model.showDataFolder()
                } label: {
                    Label("Files and Logs", systemImage: "folder")
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(surface, in: .rect(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 16).strokeBorder(.primary.opacity(0.09))
                .allowsHitTesting(false)
        }
    }

    private func primary(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .fontWeight(.semibold)
                .padding(.horizontal, 6)
        }
        .buttonStyle(.borderedProminent)
        .tint(raspberry)
    }
}
