import Foundation

struct AppleRuntimeDownload {
    struct FileState: Equatable {
        let size: Int
        let modified: Date
    }

    static let page = URL(string: "https://developer.apple.com/download/all/?q=Evaluation+environment+for+Windows+games")!

    let directory: URL
    let baseline: [URL: FileState]
    private var previous: [URL: FileState] = [:]

    init(directory: URL) throws {
        self.directory = directory
        baseline = try Self.snapshot(in: directory)
    }

    mutating func completedImage() throws -> URL? {
        let current = try Self.snapshot(in: directory)
        defer { previous = current }
        return current.keys.sorted { current[$0]!.modified > current[$1]!.modified }.first {
            current[$0] != baseline[$0] && current[$0] == previous[$0]
        }
    }

    private static func snapshot(in directory: URL) throws -> [URL: FileState] {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]
        let urls = try FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: Array(keys), options: .skipsHiddenFiles
        )
        var result: [URL: FileState] = [:]
        for url in urls where url.pathExtension.lowercased() == "dmg" {
            let name = url.lastPathComponent.lowercased().replacingOccurrences(of: "_", with: " ")
            guard name.hasPrefix("evaluation environment for windows games") ||
                    name.hasPrefix("game porting toolkit") else { continue }
            guard let values = try? url.resourceValues(forKeys: keys),
                  values.isRegularFile == true, let size = values.fileSize, size > 0,
                  let modified = values.contentModificationDate else { continue }
            result[url] = FileState(size: size, modified: modified)
        }
        return result
    }
}
