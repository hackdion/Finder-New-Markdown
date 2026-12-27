import Cocoa
import FinderSync

final class Host: NSObject, NSApplicationDelegate {
    private var receivedFolder = false
    private var setup: NSWindow?

    func application(_ application: NSApplication, open urls: [URL]) {
        receivedFolder = true
        defer { DispatchQueue.main.async { application.terminate(nil) } }
        guard urls.count == 1, let request = urls.first, request.isFileURL else { return }
        var location = "所选文件夹"
        do {
            let folder = try CreateRequest.consume(request)
            location = folder.lastPathComponent
            let file = try MarkdownFileCreator.create(in: folder)
            NSWorkspace.shared.activateFileViewerSelecting([file])
        } catch {
            application.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "无法在“\(location)”中新建 Markdown 文档"
            alert.informativeText = error.localizedDescription + "\n请确认这是可写的普通文件夹，并允许访问该位置。"
            alert.addButton(withTitle: "好")
            alert.runModal()
        }
    }

    // The setup window is only for manual opens. Finder requests stay silent.
    func applicationDidFinishLaunching(_ notification: Notification) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [self] in
            guard !receivedFolder else { return }
            setup = makeSetupWindow()
            setup?.center()
            setup?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let delegate = Host()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
