import Cocoa
import FinderSync

final class Host: NSObject, NSApplicationDelegate {
    private var receivedFolder = false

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

    // Opening the app by hand gives a way to check the extension and its switch.
    func applicationDidFinishLaunching(_ notification: Notification) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [self] in
            guard !receivedFolder else { return }
            NSApp.activate(ignoringOtherApps: true)
            let enabled = FIFinderSyncController.isExtensionEnabled
            let alert = NSAlert()
            alert.messageText = enabled ? "新建 Markdown 文档已启用" : "请启用访达扩展"
            alert.informativeText = enabled
                ? "在访达文件夹的空白处右键，选择“新建 Markdown 文档”。按回车键可改名，双击可打开。"
                : "在系统设置中打开“新建 Markdown 文档”的访达扩展，然后在文件夹空白处右键。"
            alert.addButton(withTitle: enabled ? "好" : "打开扩展设置")
            alert.addButton(withTitle: enabled ? "打开扩展设置" : "取消")
            let first = alert.runModal() == .alertFirstButtonReturn
            if first != enabled { FIFinderSyncController.showExtensionManagementInterface() }
            NSApp.terminate(nil)
        }
    }
}

let app = NSApplication.shared
let delegate = Host()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
