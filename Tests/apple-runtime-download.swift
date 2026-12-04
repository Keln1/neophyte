import Foundation

@main
struct AppleRuntimeDownloadTest {
    static func main() throws {
        let files = FileManager.default
        let folder = files.temporaryDirectory.appending(path: UUID().uuidString)
        try files.createDirectory(at: folder, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: folder) }

        let old = folder.appending(path: "Evaluation_environment_for_Windows_games_4.0.dmg")
        let unrelated = folder.appending(path: "Unrelated.dmg")
        let incomplete = folder.appending(path: "Evaluation_environment_for_Windows_games_4.1.dmg.download")
        let new = folder.appending(path: "Evaluation_environment_for_Windows_games_4.1.dmg")
        try Data([1]).write(to: old)
        var watch = try AppleRuntimeDownload(directory: folder)
        try Data([1]).write(to: unrelated)
        try Data([1]).write(to: incomplete)

        var image = try watch.completedImage()
        precondition(image == nil)
        image = try watch.completedImage()
        precondition(image == nil)

        try files.moveItem(at: incomplete, to: new)
        image = try watch.completedImage()
        precondition(image == nil)
        try Data([1, 2]).write(to: new)
        image = try watch.completedImage()
        precondition(image == nil)
        image = try watch.completedImage()
        precondition(image?.resolvingSymlinksInPath() == new.resolvingSymlinksInPath())

        print("Apple Runtime download detection passed.")
    }
}
