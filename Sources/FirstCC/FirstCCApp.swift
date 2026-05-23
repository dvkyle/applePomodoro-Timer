import SwiftUI
import AppKit
import UserNotifications

// macOS 原生番茄钟应用入口：透明标题栏窗口 + 状态栏悬浮 + 本地通知

@main
struct FirstCCApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!              // 无边框透明标题栏主窗口
    var statusItem: NSStatusItem!      // 状态栏图标
    var contextMenu: NSMenu!           // 右键菜单
    var viewModel = TimerViewModel()   // 计时器状态机

    private var isAlwaysOnTop = true   // 窗口置顶开关

    // MARK: - 应用启动
    func applicationDidFinishLaunching(_ notification: Notification) {
        requestNotificationPermission()
        setupWindow()
        setupStatusBar()
        buildContextMenu()
    }

    // MARK: - 窗口初始化：透明标题栏 + 28pt 圆角 + 奶油色背景
    func setupWindow() {
        let contentView = ContentView(
            viewModel: viewModel,
            onClose: { [weak self] in self?.window.orderOut(nil) },
            onMinimize: { [weak self] in self?.window.miniaturize(nil) }
        )
        .frame(width: 306, height: 420)

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 306, height: 420),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        window.center()
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.isMovableByWindowBackground = true
        window.hasShadow = true
        window.collectionBehavior = [.moveToActiveSpace]
        applyAlwaysOnTop()

        let containerView = NSView()
        containerView.wantsLayer = true
        containerView.layer?.backgroundColor = NSColor(red: 254/255, green: 248/255, blue: 243/255, alpha: 1.0).cgColor
        containerView.layer?.cornerRadius = 28
        containerView.layer?.masksToBounds = true

        let hostingView = NSHostingView(rootView: contentView)
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        containerView.addSubview(hostingView)
        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: containerView.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
        ])

        window.contentView = containerView
        window.makeKeyAndOrderFront(nil)

        viewModel.onTick = { [weak self] in
            self?.updateStatusBar()
        }
        viewModel.onComplete = { [weak self] in
            self?.sendNotification()
            self?.updateStatusBar()
        }
    }

    // MARK: - 状态栏图标：左键显示/隐藏，右键弹出菜单
    func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.title = viewModel.statusText
            button.action = #selector(statusBarClicked)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc func statusBarClicked() {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            statusItem.menu = contextMenu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
        } else {
            toggleWindow()
        }
    }

    // MARK: - 状态栏右键菜单：显示/隐藏、窗口置顶、退出
    func buildContextMenu() {
        contextMenu = NSMenu()

        let showHideItem = NSMenuItem(
            title: "显示/隐藏窗口",
            action: #selector(toggleWindow),
            keyEquivalent: ""
        )
        showHideItem.target = self
        contextMenu.addItem(showHideItem)

        contextMenu.addItem(NSMenuItem.separator())

        let topItem = NSMenuItem(
            title: "窗口置顶",
            action: #selector(toggleAlwaysOnTop),
            keyEquivalent: ""
        )
        topItem.target = self
        topItem.state = isAlwaysOnTop ? .on : .off
        contextMenu.addItem(topItem)

        contextMenu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: "退出",
            action: #selector(terminateApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        contextMenu.addItem(quitItem)
    }

    @objc func toggleWindow() {
        if window.isVisible {
            window.orderOut(nil)
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    @objc func toggleAlwaysOnTop() {
        isAlwaysOnTop.toggle()
        applyAlwaysOnTop()
        buildContextMenu()
    }

    // 应用置顶层级：.floating 保持最前
    func applyAlwaysOnTop() {
        if isAlwaysOnTop {
            window.level = .floating
        } else {
            window.level = .normal
        }
    }

    @objc func terminateApp() {
        NSApplication.shared.terminate(nil)
    }

    func updateStatusBar() {
        DispatchQueue.main.async {
            self.statusItem.button?.title = self.viewModel.statusText
        }
    }

    // MARK: - 本地通知（仅在 .app bundle 中生效，swift run 时跳过）
    private var isRunningInAppBundle: Bool {
        Bundle.main.bundlePath.hasSuffix(".app")
    }

    func requestNotificationPermission() {
        guard isRunningInAppBundle else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func sendNotification() {
        guard isRunningInAppBundle else { return }
        let content = UNMutableNotificationContent()
        switch viewModel.session {
        case .work:
            content.title = "专注完成"
            content.body = "番茄时间结束，休息一下吧！"
        case .shortBreak:
            content.title = "短休结束"
            content.body = "休息结束，准备开始新的工作吧！"
        case .longBreak:
            content.title = "长休结束"
            content.body = "充分休息后，开启新一轮专注吧！"
        }
        content.sound = .default

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
