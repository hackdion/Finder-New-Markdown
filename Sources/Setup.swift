import Cocoa
import FinderSync
import SwiftUI

@MainActor
func makeSetupWindow() -> NSWindow {
    let window = NSWindow(contentViewController: NSHostingController(rootView: SetupView()))
    window.title = "新建 Markdown 文档"
    window.styleMask = [.titled, .closable, .fullSizeContentView]
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.isMovableByWindowBackground = true
    window.isReleasedWhenClosed = false
    return window
}

private struct SetupView: View {
    @State private var installation = currentInstallation()

    private static func currentInstallation() -> Installation {
        Installation.check(app: Bundle.main.bundleURL, destinations: Installation.folders,
                           enabled: FIFinderSyncController.isExtensionEnabled) {
            Bundle(url: $0)?.bundleIdentifier
        }
    }

    private var content: (title: String, detail: String, button: String) {
        switch installation {
        case .copyToApplications:
            return ("先将应用拖到「应用程序」",
                    "请从「应用程序」中打开本应用，再启用访达扩展。\n直接从安装镜像或下载文件夹打开可能无法使用。",
                    "打开应用程序文件夹")
        case .otherCopy(let other):
            let whereFound = other.path.hasPrefix("/Applications/") ? "系统" : "个人"
            return ("检测到另一份同名应用",
                    "\(whereFound)的「应用程序」文件夹里还有一份。\n为避免菜单重复，请只保留需要的版本，再回到这里。",
                    "在访达中显示另一份")
        case .enable:
            return ("启用访达扩展",
                    "请在系统设置里找到「访达」扩展，\n打开「新建 Markdown 文档」的开关，再回到这里。",
                    "打开扩展设置")
        case .ready:
            return ("可以在访达里新建文档了",
                    "在本地文件夹的空白处或文件夹图标上右键，\n选择「新建 Markdown 文档」。新文件会自动选中。",
                    "打开访达试一试")
        }
    }

    private func performAction() {
        switch installation {
        case .copyToApplications:
            NSWorkspace.shared.open(Installation.folders[0])
        case .otherCopy(let other):
            NSWorkspace.shared.activateFileViewerSelecting([other])
        case .enable:
            FIFinderSyncController.showExtensionManagementInterface()
        case .ready:
            if NSWorkspace.shared.open(FileManager.default.homeDirectoryForCurrentUser) {
                NSApp.terminate(nil)
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().frame(width: 84, height: 84).accessibilityHidden(true)
            Text(content.title).font(.title2.bold()).padding(.top, 8)
            Text(content.detail).multilineTextAlignment(.center)
                .lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(.secondary).padding(.top, 10)
            Spacer(minLength: 14)
            if installation == .ready {
                Label("按回车改名，双击用默认编辑器打开", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green).font(.callout)
            }
            HStack {
                Button("关闭") { NSApp.terminate(nil) }.keyboardShortcut(.cancelAction)
                Spacer()
                Button(content.button, action: performAction)
                    .buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            }.padding(.top, 24)
        }
        .padding(.horizontal, 28).padding(.top, 26).padding(.bottom, 22)
        .frame(width: 410, height: 296)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            installation = Self.currentInstallation()
        }
    }
}
