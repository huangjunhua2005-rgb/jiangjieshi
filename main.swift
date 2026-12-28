import Cocoa

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var button: NSButton!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let size: CGFloat = 46
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: size, height: size),
                          styleMask: [.borderless], backing: .buffered, defer: false)
        window.level = .floating
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary]
        window.isMovableByWindowBackground = true

        button = NSButton(frame: NSRect(x: 0, y: 0, width: size, height: size))
        button.isBordered = false
        button.wantsLayer = true
        button.layer?.cornerRadius = size / 2
        button.layer?.masksToBounds = true
        button.layer?.borderWidth = 2
        button.layer?.borderColor = NSColor.systemGreen.withAlphaComponent(0.9).cgColor
        let avatar = NSString(string: "~/ai-team/study-widget/chiang.png").expandingTildeInPath
        if let img = NSImage(contentsOfFile: avatar) {
            button.image = img
            button.imageScaling = .scaleProportionallyUpOrDown
        } else {
            button.title = "讲"
        }
        button.target = self
        button.action = #selector(capture)
        button.toolTip = "讲解石：点我截图，然后到 Muse 里说：讲解"
        window.contentView = button

        // 右键菜单：退出
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "退出讲解石", action: #selector(quit), keyEquivalent: "q"))
        button.menu = menu

        if let screen = NSScreen.main {
            let f = screen.visibleFrame
            window.setFrameOrigin(NSPoint(x: f.maxX - size - 12, y: f.midY))
        }
        window.orderFront(nil)
        cleanupOldShots()
        Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { _ in self.cleanupOldShots() }
    }

    func cleanupOldShots() {
        let dir = NSString(string: "~/ai-team/study-shots").expandingTildeInPath
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(atPath: dir) else { return }
        let cutoff = Date().addingTimeInterval(-3600)  // 只保留 1 小时
        for f in files where f.hasPrefix("shot-") && f.hasSuffix(".png") {
            let path = "\(dir)/\(f)"
            if let attrs = try? fm.attributesOfItem(atPath: path),
               let mtime = attrs[.modificationDate] as? Date, mtime < cutoff {
                try? fm.removeItem(atPath: path)
            }
        }
    }

    @objc func capture() {
        cleanupOldShots()
        window.orderOut(nil)
        DispatchQueue.global().async {
            let dir = NSString(string: "~/ai-team/study-shots").expandingTildeInPath
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            let fmt = DateFormatter(); fmt.dateFormat = "yyyy-MM-dd_HHmmss"
            let file = "\(dir)/shot-\(fmt.string(from: Date())).png"
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            p.arguments = ["-i", file]  // 拖动框选区域，Esc 取消
            try? p.run(); p.waitUntilExit()
            DispatchQueue.main.async {
                self.window.orderFront(nil)
                if FileManager.default.fileExists(atPath: file) {
                    // 同时复制到剪贴板，方便直接粘贴
                    if let img = NSImage(contentsOfFile: file) {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.writeObjects([img])
                    }
                    self.flash()
                }
            }
        }
    }

    func flash() {
        button.layer?.borderColor = NSColor.systemOrange.cgColor
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            self.button.layer?.borderColor = NSColor.systemGreen.withAlphaComponent(0.9).cgColor
        }
    }

    @objc func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
