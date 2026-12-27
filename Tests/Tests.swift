import Foundation

@main
enum Tests {
    static func reject(_ label: String, _ action: () throws -> Void) {
        do {
            try action()
            fatalError("Unexpected success: \(label)")
        } catch {
            print("PASS \(label)")
        }
    }

    static func main() throws {
        precondition(CommandLine.arguments.last == CreateRequest.extensionID)
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("Markdown 验证-\(UUID())", isDirectory: true)
        try fm.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? fm.removeItem(at: root) }

        let appName = "新建 Markdown 文档.app"
        let destinations = [root.appendingPathComponent("Applications", isDirectory: true),
                            root.appendingPathComponent("Me/Applications", isDirectory: true)]
        let system = destinations[0].appendingPathComponent(appName, isDirectory: true)
        let personal = destinations[1].appendingPathComponent(appName, isDirectory: true)
        func state(_ app: URL, _ enabled: Bool, _ id: String? = nil) -> Installation {
            Installation.check(app: app, destinations: destinations, enabled: enabled) { _ in id }
        }
        precondition(state(root.appendingPathComponent(appName), true) == .copyToApplications)
        precondition(state(system, false) == .enable)
        precondition(state(personal, true) == .ready)
        precondition(state(system, true, "local.hackdion.NewMarkdown") == .otherCopy(personal))
        precondition(state(personal, false, "io.github.hackdion.FinderNewMarkdown") == .otherCopy(system))
        precondition(state(personal, true, "test.different-app") == .ready)
        print("PASS mounted image, both install locations, disabled/enabled and duplicate copies")

        let one = try MarkdownFileCreator.create(in: root)
        let empty = try Data(contentsOf: one)
        precondition(one.lastPathComponent == "未命名.md" && empty.isEmpty)
        let sentinel = Data("# Existing note".utf8)
        try sentinel.write(to: one)
        let two = try MarkdownFileCreator.create(in: root)
        precondition(two.lastPathComponent == "未命名 2.md")
        let missing = root.appendingPathComponent("missing")
        try fm.createSymbolicLink(at: root.appendingPathComponent("未命名 3.md"), withDestinationURL: missing)
        try fm.createDirectory(at: root.appendingPathComponent("未命名 4.md"), withIntermediateDirectories: false)
        let five = try MarkdownFileCreator.create(in: root)
        precondition(five.lastPathComponent == "未命名 5.md")
        print("PASS empty note, numbering, spaces, Unicode, directories and dangling symlinks")

        DispatchQueue.concurrentPerform(iterations: 24) { _ in
            do { _ = try MarkdownFileCreator.create(in: root) }
            catch { fatalError("Concurrent creation failed: \(error)") }
        }
        let items = try fm.contentsOfDirectory(atPath: root.path)
        let oldContents = try Data(contentsOf: one)
        precondition(oldContents == sentinel && items.count == 29 && items.contains("未命名 29.md"))
        precondition(!fm.fileExists(atPath: missing.path))
        print("PASS 24 concurrent creations with existing content preserved")
        reject("regular file") { _ = try MarkdownFileCreator.create(in: one) }
        reject("missing folder") { _ = try MarkdownFileCreator.create(in: missing) }

        let pending = try CreateRequest.write(root, in: root)
        reject("unexpected request directory") { _ = try CreateRequest.read(pending, in: missing) }
        reject("expired request") { _ = try CreateRequest.read(pending, in: root, now: Date(timeIntervalSinceNow: 180)) }
        let link = root.appendingPathComponent(UUID().uuidString).appendingPathExtension(CreateRequest.suffix)
        try fm.createSymbolicLink(at: link, withDestinationURL: pending)
        reject("request symlink") { _ = try CreateRequest.read(link, in: root) }
        let decoded = try CreateRequest.read(pending, in: root)
        precondition(decoded.path == root.path && !fm.fileExists(atPath: pending.path))
        reject("repeated request") { _ = try CreateRequest.read(pending, in: root) }
        print("PASS one-time handoff")

        let bad = root.appendingPathComponent(UUID().uuidString).appendingPathExtension(CreateRequest.suffix)
        for data in [Data(), Data("relative".utf8), Data("/tmp\0unexpected".utf8), Data(repeating: 97, count: 16385)] {
            try data.write(to: bad)
            reject("malformed request of \(data.count) bytes") { _ = try CreateRequest.read(bad, in: root) }
        }
        let subfolder = root.appendingPathComponent("子目录 #1 %", isDirectory: true)
        try fm.createDirectory(at: subfolder, withIntermediateDirectories: false)
        let message = try CreateRequest.write(subfolder, in: root)
        let selected = try MarkdownFileCreator.create(in: CreateRequest.read(message, in: root))
        let result = try fm.contentsOfDirectory(atPath: subfolder.path)
        precondition(result == ["未命名.md"] && selected.deletingLastPathComponent().path == subfolder.path)
        print("PASS selected folder with special characters, from request to note")
    }
}
