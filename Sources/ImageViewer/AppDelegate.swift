import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let imageStore = ImageStore()
    private var window: NSWindow!
    private var pendingURLs: [URL] = []
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let rootView = ContentView().environmentObject(imageStore)
        let hostingView = NSHostingView(rootView: rootView)

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1180, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "看图"
        window.minSize = NSSize(width: 720, height: 480)
        window.center()
        window.contentView = hostingView
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        installKeyMonitor()
        buildMenu()

        if !pendingURLs.isEmpty {
            imageStore.openFiles(pendingURLs)
            pendingURLs.removeAll()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        if window == nil {
            pendingURLs = urls
        } else {
            imageStore.openFiles(urls)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    // MARK: - 全局快捷键（左右切换图片）

    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self else { return event }

            // 如果焦点在文本输入控件，不拦截
            if let responder = NSApp.keyWindow?.firstResponder,
               responder is NSText || responder is NSTextView {
                return event
            }

            switch event.keyCode {
            case 123: // ←
                self.imageStore.previous()
                return nil
            case 124: // →
                self.imageStore.next()
                return nil
            default:
                return event
            }
        }
    }

    // MARK: - 菜单（最小化）

    private func buildMenu() {
        let mainMenu = NSMenu()

        // App 菜单
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenuItem.submenu = appMenu

        appMenu.addItem(withTitle: "关于 ImageViewer",
                        action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                        keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "隐藏 ImageViewer",
                        action: #selector(NSApplication.hide(_:)),
                        keyEquivalent: "h")
        appMenu.addItem(withTitle: "退出 ImageViewer",
                        action: #selector(NSApplication.terminate(_:)),
                        keyEquivalent: "q")

        // 文件菜单
        let fileMenuItem = NSMenuItem()
        mainMenu.addItem(fileMenuItem)
        let fileMenu = NSMenu(title: "文件")
        fileMenuItem.submenu = fileMenu
        let openItem = NSMenuItem(title: "打开…",
                                  action: #selector(openFile(_:)),
                                  keyEquivalent: "o")
        openItem.target = self
        fileMenu.addItem(openItem)

        NSApp.mainMenu = mainMenu
    }

    @objc private func openFile(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.image]
        if panel.runModal() == .OK, let url = panel.url {
            imageStore.openFiles([url])
        }
    }
}
