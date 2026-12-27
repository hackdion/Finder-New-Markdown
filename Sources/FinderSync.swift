// Single-item variant of nyldn/finder.md (MIT). See THIRD_PARTY_NOTICES.md.
import Cocoa
import FinderSync

@objc(LocalMarkdownFinder)
final class LocalMarkdownFinder: FIFinderSync {
    override init() {
        super.init()
        // Controls where the menu can appear. The extension has no path exceptions.
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/", isDirectory: true)]
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        let controller = FIFinderSyncController.default()
        let action: Selector
        switch menuKind {
        case .contextualMenuForContainer:
            guard controller.targetedURL()?.isFileURL == true else { return nil }
            action = #selector(createInBackground(_:))
        case .contextualMenuForItems:
            guard let selected = controller.selectedItemURLs(), selected.count == 1 else { return nil }
            let item = selected[0]
            // Finder supplies a trailing slash for directories. Where available,
            // check the resource values to avoid treating packages as folders.
            let values = try? item.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
            guard (values?.isDirectory ?? item.hasDirectoryPath), values?.isPackage != true else { return nil }
            guard item.isFileURL else { return nil }
            action = #selector(createInSelectedFolder(_:))
        default:
            return nil
        }
        let menu = NSMenu(title: "")
        let entry = NSMenuItem(title: "新建 Markdown 文档", action: action, keyEquivalent: "")
        entry.target = self
        entry.image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil)
        menu.addItem(entry)
        return menu
    }

    // Finder reconstructs the NSMenuItem across processes. The action is
    // preserved, but representedObject can be lost. Resolve the appropriate
    // URL in the callback and never fall back to the parent for an item.
    @objc private func createInBackground(_ sender: NSMenuItem) {
        guard let folder = FIFinderSyncController.default().targetedURL() else { NSSound.beep(); return }
        createMarkdown(in: folder)
    }

    @objc private func createInSelectedFolder(_ sender: NSMenuItem) {
        guard let items = FIFinderSyncController.default().selectedItemURLs(), items.count == 1 else {
            NSSound.beep()
            return
        }
        createMarkdown(in: items[0])
    }

    private func createMarkdown(in folder: URL) {
        guard folder.isFileURL else { NSSound.beep(); return }
        let host = Bundle.main.bundleURL.deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        guard host.pathExtension == "app" else { NSSound.beep(); return }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        config.addsToRecentItems = false
        config.createsNewApplicationInstance = true
        let request: URL
        do { request = try CreateRequest.make(for: folder) }
        catch { NSAlert(error: error).runModal(); return }
        NSWorkspace.shared.open([request], withApplicationAt: host, configuration: config) { _, error in
            guard let error else { return }
            try? FileManager.default.removeItem(at: request)
            DispatchQueue.main.async {
                let alert = NSAlert(error: error)
                alert.messageText = "无法启动“新建 Markdown 文档”"
                alert.runModal()
            }
        }
    }
}
