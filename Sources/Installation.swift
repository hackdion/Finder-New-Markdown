import Foundation

/// Resolve common first-run problems before suggesting that the user enable an extension.
enum Installation: Equatable {
    case copyToApplications
    case otherCopy(URL)
    case enable
    case ready

    static func check(app: URL, destinations: [URL], enabled: Bool,
                      identifier: (URL) -> String?) -> Installation {
        let directory = app.deletingLastPathComponent().resolvingSymlinksInPath().path
        guard destinations.contains(where: { $0.resolvingSymlinksInPath().path == directory }) else {
            return .copyToApplications
        }
        let knownIDs = ["local.hackdion.NewMarkdown", "io.github.hackdion.FinderNewMarkdown"]
        for destination in destinations {
            let other = destination.appendingPathComponent("新建 Markdown 文档.app", isDirectory: true)
            if other.resolvingSymlinksInPath().path != app.resolvingSymlinksInPath().path,
               let id = identifier(other), knownIDs.contains(id) {
                return .otherCopy(other)
            }
        }
        return enabled ? .ready : .enable
    }

    static var folders: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [URL(fileURLWithPath: "/Applications", isDirectory: true),
                home.appendingPathComponent("Applications", isDirectory: true)]
    }
}
