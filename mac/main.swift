import Cocoa
import QuartzCore

// 讲解石浮窗：会动的头像 + 长按移动，短按截图
// 闲置：呼吸缩放 + 上下浮动 + 光圈脉冲；悬停：放大 + 左右抖动
// 短按（<0.4秒松手）= 截图；长按 0.4 秒 = 进入移动模式，拖动跟手，松手落位记住位置

class AvatarView: NSView {
    var onCapture: (() -> Void)?
    var onQuit: (() -> Void)?

    private let containerLayer = CALayer()  // 状态缩放（悬停/按下/移动）作用于容器，不与呼吸动画冲突
    private let avatarLayer = CALayer()
    private let ringLayer = CALayer()
    private let avatarSize: CGFloat = 46

    private var downTime: Date?
    private var downScreenPoint: NSPoint = .zero
    private var downWindowOrigin: NSPoint = .zero
    private var longPressTimer: Timer?
    private var isMoveMode = false
    private var isHovering = false
    private var isPressed = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor

        // 光圈（脉冲扩散）
        ringLayer.borderWidth = 2
        ringLayer.borderColor = NSColor.systemGreen.withAlphaComponent(0.55).cgColor
        ringLayer.cornerRadius = avatarSize / 2
        ringLayer.opacity = 0
        containerLayer.addSublayer(ringLayer)

        // 头像
        avatarLayer.cornerRadius = avatarSize / 2
        avatarLayer.masksToBounds = true
        avatarLayer.borderWidth = 2
        avatarLayer.borderColor = NSColor.systemGreen.withAlphaComponent(0.9).cgColor
        avatarLayer.contentsGravity = .resizeAspectFill
        let avatar = NSString(string: "~/ai-team/study-widget/chiang.png").expandingTildeInPath
        if let img = NSImage(contentsOfFile: avatar) {
            avatarLayer.contents = img
        }
        containerLayer.addSublayer(avatarLayer)
        layer?.addSublayer(containerLayer)
        layoutLayers()
        startIdleAnimations()
        updateTrackingAreas()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    // 浮窗不是焦点窗口，没有这行第一次按下只激活窗口、收不到 mouseDown，长按就永远触发不了
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    private func layoutLayers() {
        let c = CGPoint(x: bounds.midX, y: bounds.midY)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        containerLayer.bounds = bounds
        containerLayer.position = c
        avatarLayer.bounds = CGRect(x: 0, y: 0, width: avatarSize, height: avatarSize)
        avatarLayer.position = c
        ringLayer.bounds = CGRect(x: 0, y: 0, width: avatarSize, height: avatarSize)
        ringLayer.position = c
        CATransaction.commit()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        layoutLayers()
    }

    // MARK: - 动画

    private func startIdleAnimations() {
        // 呼吸缩放
        let breath = CABasicAnimation(keyPath: "transform.scale")
        breath.fromValue = 1.0
        breath.toValue = 1.045
        breath.duration = 1.6
        breath.autoreverses = true
        breath.repeatCount = .infinity
        breath.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        avatarLayer.add(breath, forKey: "breath")

        // 上下浮动
        let bob = CABasicAnimation(keyPath: "position.y")
        bob.fromValue = bounds.midY - 2
        bob.toValue = bounds.midY + 2
        bob.duration = 1.6
        bob.autoreverses = true
        bob.repeatCount = .infinity
        bob.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        avatarLayer.add(bob, forKey: "bob")

        // 光圈脉冲扩散
        let ringScale = CABasicAnimation(keyPath: "transform.scale")
        ringScale.fromValue = 1.0
        ringScale.toValue = 1.38
        ringScale.duration = 2.2
        ringScale.repeatCount = .infinity
        ringScale.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ringLayer.add(ringScale, forKey: "ringScale")

        let ringFade = CABasicAnimation(keyPath: "opacity")
        ringFade.fromValue = 0.55
        ringFade.toValue = 0.0
        ringFade.duration = 2.2
        ringFade.repeatCount = .infinity
        ringFade.timingFunction = CAMediaTimingFunction(name: .easeOut)
        ringLayer.add(ringFade, forKey: "ringFade")
    }

    private func applyStateScale(animated: Bool = true) {
        // 悬停/按下/移动模式的缩放叠加在呼吸动画之上（用单独的 transform 层级不够，改用 bounds 动画会打架，
        // 这里用 avatarLayer 的 transform 与呼吸动画同 keyPath 会冲突，所以缩放走 superlayer 容器：本 view 的 layer）
        let target: CGFloat = isMoveMode ? 1.28 : (isPressed ? 0.92 : (isHovering ? 1.16 : 1.0))
        let anim = CABasicAnimation(keyPath: "transform.scale")
        anim.fromValue = containerLayer.presentation()?.value(forKeyPath: "transform.scale") ?? 1.0
        anim.toValue = target
        anim.duration = animated ? 0.18 : 0
        anim.timingFunction = CAMediaTimingFunction(name: .easeOut)
        anim.fillMode = .forwards
        anim.isRemovedOnCompletion = false
        containerLayer.add(anim, forKey: "stateScale")
    }

    private func startWiggle() {
        let wiggle = CABasicAnimation(keyPath: "transform.rotation.z")
        wiggle.fromValue = -0.07
        wiggle.toValue = 0.07
        wiggle.duration = 0.14
        wiggle.autoreverses = true
        wiggle.repeatCount = .infinity
        wiggle.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        avatarLayer.add(wiggle, forKey: "wiggle")
    }

    private func stopWiggle() {
        avatarLayer.removeAnimation(forKey: "wiggle")
    }

    func flash() {
        // 截图成功：边框闪橙 + 弹跳一下
        avatarLayer.borderColor = NSColor.systemOrange.cgColor
        let bounce = CAKeyframeAnimation(keyPath: "transform.scale")
        bounce.values = [1.0, 1.22, 0.94, 1.0]
        bounce.keyTimes = [0, 0.35, 0.7, 1]
        bounce.duration = 0.45
        avatarLayer.add(bounce, forKey: "bounce")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            self.avatarLayer.borderColor = NSColor.systemGreen.withAlphaComponent(0.9).cgColor
        }
    }

    // MARK: - 悬停

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach { removeTrackingArea($0) }
        addTrackingArea(NSTrackingArea(rect: bounds,
                                       options: [.mouseEnteredAndExited, .activeAlways],
                                       owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) {
        isHovering = true
        if !isMoveMode { startWiggle() }
        applyStateScale()
    }

    override func mouseExited(with event: NSEvent) {
        isHovering = false
        stopWiggle()
        applyStateScale()
    }

    // MARK: - 按压 / 长按移动 / 短按截图

    override func mouseDown(with event: NSEvent) {
        downTime = Date()
        downScreenPoint = NSEvent.mouseLocation
        downWindowOrigin = window?.frame.origin ?? .zero
        isPressed = true
        isMoveMode = false
        applyStateScale()
        longPressTimer?.invalidate()
        let timer = Timer(timeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.enterMoveMode()
        }
        RunLoop.main.add(timer, forMode: .common)  // 拖动时 runloop 在 eventTracking 模式，必须用 common 否则长按计时器不触发
        longPressTimer = timer
    }

    private func enterMoveMode() {
        guard isPressed, !isMoveMode else { return }
        isMoveMode = true
        stopWiggle()
        avatarLayer.borderColor = NSColor.systemOrange.cgColor
        avatarLayer.borderWidth = 3
        applyStateScale()
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }

    override func mouseDragged(with event: NSEvent) {
        // 兜底：按住满 0.4 秒即使计时器没触发也进移动模式
        if !isMoveMode, let t = downTime, Date().timeIntervalSince(t) >= 0.4 {
            enterMoveMode()
        }
        guard isMoveMode, let win = window else { return }  // 未长按不移动，防误拖
        let now = NSEvent.mouseLocation
        let dx = now.x - downScreenPoint.x
        let dy = now.y - downScreenPoint.y
        win.setFrameOrigin(NSPoint(x: downWindowOrigin.x + dx, y: downWindowOrigin.y + dy))
    }

    override func mouseUp(with event: NSEvent) {
        longPressTimer?.invalidate()
        longPressTimer = nil
        let wasMove = isMoveMode
        isPressed = false
        isMoveMode = false
        avatarLayer.borderWidth = 2
        avatarLayer.borderColor = NSColor.systemGreen.withAlphaComponent(0.9).cgColor
        applyStateScale()
        if wasMove {
            // 落位并记住位置
            if let origin = window?.frame.origin {
                UserDefaults.standard.set(NSStringFromPoint(origin), forKey: "jiangjieshiOrigin")
            }
            return
        }
        // 短按：截图（按下到松手在 0.4 秒内且没拖远）
        if let t = downTime, Date().timeIntervalSince(t) < 0.4 {
            onCapture?()
        }
        downTime = nil
    }

    // MARK: - 右键菜单

    override func rightMouseDown(with event: NSEvent) {
        let menu = NSMenu()
        let item = NSMenuItem(title: "退出讲解石", action: #selector(quitClicked), keyEquivalent: "q")
        item.target = self
        menu.addItem(item)
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    @objc private func quitClicked() { onQuit?() }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var avatarView: AvatarView!

    func applicationDidFinishLaunching(_ notification: Notification) {
        killOtherInstances()

        let size: CGFloat = 68  // 窗口比头像大一圈，给光圈脉冲和放大留空间
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: size, height: size),
                          styleMask: [.borderless], backing: .buffered, defer: false)
        window.level = .floating
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .stationary]
        window.isMovableByWindowBackground = false  // 移动只靠长按，防误拖

        avatarView = AvatarView(frame: NSRect(x: 0, y: 0, width: size, height: size))
        avatarView.toolTip = "讲解石：点我截图，长按我移动，然后到 Muse 里说：讲解"
        avatarView.onCapture = { [weak self] in self?.capture() }
        avatarView.onQuit = { NSApp.terminate(nil) }
        window.contentView = avatarView

        // 恢复上次位置，没有则放屏幕右侧中间
        if let saved = UserDefaults.standard.string(forKey: "jiangjieshiOrigin") {
            let origin = NSPointFromString(saved)
            if NSScreen.screens.contains(where: { $0.frame.intersects(NSRect(origin: origin, size: NSSize(width: size, height: size))) }) {
                window.setFrameOrigin(origin)
            } else if let screen = NSScreen.main {
                let f = screen.visibleFrame
                window.setFrameOrigin(NSPoint(x: f.maxX - size - 12, y: f.midY))
            }
        } else if let screen = NSScreen.main {
            let f = screen.visibleFrame
            window.setFrameOrigin(NSPoint(x: f.maxX - size - 12, y: f.midY))
        }
        window.orderFront(nil)
        cleanupOldShots()
        Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { _ in self.cleanupOldShots() }
    }

    // 新实例启动时关掉旧实例，避免两个浮窗
    private func killOtherInstances() {
        let myPid = ProcessInfo.processInfo.processIdentifier
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/bash")
        p.arguments = ["-c", "for pid in $(pgrep -x JiangJieShi); do if [ \"$pid\" != \"\(myPid)\" ]; then kill $pid 2>/dev/null; fi; done"]
        try? p.run()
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

    func capture() {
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
                    self.avatarView.flash()
                }
            }
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
