import Sparkle
import SwiftUI

@MainActor
final class AppUpdates: ObservableObject {
    private let controller: SPUStandardUpdaterController

    @Published var automaticInstallation: Bool {
        didSet { controller.updater.automaticallyDownloadsUpdates = automaticInstallation }
    }

    init() {
        let controller = SPUStandardUpdaterController(
            startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil
        )
        self.controller = controller
        automaticInstallation = controller.updater.automaticallyDownloadsUpdates
    }

    func check() {
        controller.checkForUpdates(nil)
    }
}
