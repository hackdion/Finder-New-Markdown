import Foundation
import Darwin

/// Single-use document handed directly from the Finder extension to its
/// own app, without registering a public URL scheme or a folder association.
enum CreateRequest {
    static let suffix = "newmdrequest"
    static let extensionID = "io.github.hackdion.FinderNewMarkdown.Finder"

    static func make(for folder: URL) throws -> URL {
        guard folder.isFileURL, folder.path.hasPrefix("/") else { throw CocoaError(.fileWriteInvalidFileName) }
        // Inside the sandbox, home is our own container's Data directory.
        let temp = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("tmp", isDirectory: true)
        return try write(folder, in: temp)
    }

    static func write(_ folder: URL, in temp: URL) throws -> URL {
        let request = temp.appendingPathComponent(UUID().uuidString).appendingPathExtension(suffix)
        try Data(folder.path.utf8).write(to: request, options: .withoutOverwriting)
        return request
    }

    static func consume(_ request: URL) throws -> URL {
        let fm = FileManager.default
        let temp = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Containers/\(extensionID)/Data/tmp", isDirectory:true)
        return try read(request, in: temp)
    }

    static func read(_ request: URL, in temp: URL, now: Date = Date()) throws -> URL {
        guard request.isFileURL, request.pathExtension == suffix,
              UUID(uuidString: request.deletingPathExtension().lastPathComponent) != nil,
              request.deletingLastPathComponent().standardizedFileURL.path == temp.standardizedFileURL.path
        else { throw CocoaError(.fileReadNoPermission) }
        let meta = try request.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .creationDateKey, .fileSizeKey])
        guard meta.isRegularFile == true, meta.isSymbolicLink == false,
              let size = meta.fileSize, (1...16384).contains(size),
              let created = meta.creationDate, abs(created.timeIntervalSince(now)) < 90
        else { throw CocoaError(.fileReadCorruptFile) }
        let path = try String(contentsOf: request, encoding:.utf8)
        // Remove before creating the note. A stale or replayed request does nothing.
        guard Darwin.unlink(request.path) == 0 else { throw CocoaError(.fileReadNoSuchFile) }
        guard path.hasPrefix("/"), !path.utf8.contains(0) else { throw CocoaError(.fileReadCorruptFile) }
        return URL(fileURLWithPath: path, isDirectory: true)
    }
}
