import SwiftUI
import AppKit
import UserNotifications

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
    var window: NSWindow!
    var statusItem: NSStatusItem!
    var contextMenu: NSMenu!
    var viewModel = TimerViewModel()

    private var isAlwaysOnTop = true

    func applicationDidFinishLaunching(_ notification: Notification) {
        requestNotificationPermission()
        setupWindow()
        setupStatusBar()
        buildContextMenu()
    }

    func setupWindow() {
        let contentView = ContentView(viewModel: viewModel)
            .frame(width: 340, height: 420)

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 420),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        window.center()
        window.isMovableByWindowBackground = true
        window.backgroundColor = .clear
        window.hasShadow = true
        window.collectionBehavior = [.moveToActiveSpace]
        applyAlwaysOnTop()

        let visualEffectView = NSVisualEffectView()
        visualEffectView.material = .hudWindow
        visualEffectView.state = .followsWindowActiveState
        visualEffectView.blendingMode = .behindWindow
        visualEffectView.wantsLayer = true
        visualEffectView.layer?.cornerRadius = 28
        visualEffectView.layer?.masksToBounds = true

        let hostingView = NSHostingView(rootView: contentView)
        hostingView.translatesAutoresizingMaskIntoConstraints = false

        visualEffectView.addSubview(hostingView)
        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: visualEffectView.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: visualEffectView.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: visualEffectView.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: visualEffectView.bottomAnchor)
        ])

        window.contentView = visualEffectView
        window.makeKeyAndOrderFront(nil)

        viewModel.onTick = { [weak self] in
            self?.updateStatusBar()
        }
        viewModel.onComplete = { [weak self] in
            self?.sendNotification()
            self?.updateStatusBar()
        }
    }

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
