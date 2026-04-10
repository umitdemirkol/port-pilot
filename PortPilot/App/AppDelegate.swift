import Cocoa
import Combine
import SwiftUI
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let scanner = PortScanner()
    private let processManager = ProcessManager()
    private lazy var detailWindowController = DetailWindowController(scanner: scanner)
    private var cancellables = Set<AnyCancellable>()
    private var menuIsOpen = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        scanner.startScanning()

        Publishers.Merge(
            scanner.$ports.map { _ in () },
            scanner.$showSystemPorts.map { _ in () }
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] in
            guard let self else { return }
            RunLoop.main.perform(inModes: [.common]) {
                self.updateStatusIcon()
                self.refreshMenuIfOpen()
            }
        }
        .store(in: &cancellables)
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "antenna.radiowaves.left.and.right", accessibilityDescription: "PortPilot")
            button.image?.size = NSSize(width: 18, height: 18)
            button.image?.isTemplate = true
        }

        statusItem.menu = NSMenu()
        statusItem.menu?.delegate = self
    }

    private func updateStatusIcon() {
        let count = scanner.filteredPorts.count
        if let button = statusItem.button {
            let imageName = count > 0
                ? "antenna.radiowaves.left.and.right"
                : "antenna.radiowaves.left.and.right.slash"
            button.image = NSImage(systemSymbolName: imageName, accessibilityDescription: "PortPilot")
            button.image?.size = NSSize(width: 18, height: 18)
            button.image?.isTemplate = true
        }
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let ports = scanner.filteredPorts
        let headerTitle = ports.isEmpty ? "No Active Ports" : "\(ports.count) Active Port\(ports.count == 1 ? "" : "s")"
        let header = NSMenuItem(title: headerTitle, action: nil, keyEquivalent: "")
        header.isEnabled = false
        header.attributedTitle = NSAttributedString(
            string: headerTitle,
            attributes: [
                .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
                .foregroundColor: NSColor.secondaryLabelColor
            ]
        )
        menu.addItem(header)
        menu.addItem(NSMenuItem.separator())

        if ports.isEmpty {
            let emptyItem = NSMenuItem(title: "Start a dev server to see it here", action: nil, keyEquivalent: "")
            emptyItem.isEnabled = false
            menu.addItem(emptyItem)
        } else {
            for port in ports {
                let item = NSMenuItem()
                let hostingView = NSHostingView(rootView: MenuPortItemView(port: port) { [weak self] in
                    self?.killPort(port)
                })
                let itemHeight: CGFloat = port.projectName != nil ? 34 : 28
                hostingView.frame = NSRect(x: 0, y: 0, width: 300, height: itemHeight)
                item.view = hostingView
                menu.addItem(item)
            }
        }

        menu.addItem(NSMenuItem.separator())

        let detailItem = NSMenuItem(title: "Show Details...", action: #selector(showDetails), keyEquivalent: "d")
        detailItem.target = self
        menu.addItem(detailItem)

        menu.addItem(NSMenuItem.separator())

        let intervalMenu = NSMenu()
        for interval: TimeInterval in [1, 2, 3, 5, 10] {
            let item = NSMenuItem(title: "\(Int(interval))s", action: #selector(changeInterval(_:)), keyEquivalent: "")
            item.target = self
            item.tag = Int(interval)
            item.state = scanner.scanInterval == interval ? .on : .off
            intervalMenu.addItem(item)
        }
        let intervalItem = NSMenuItem(title: "Scan Interval", action: nil, keyEquivalent: "")
        intervalItem.submenu = intervalMenu
        menu.addItem(intervalItem)

        let systemToggle = NSMenuItem(
            title: "Show All Ports",
            action: #selector(toggleSystemPorts),
            keyEquivalent: ""
        )
        systemToggle.target = self
        systemToggle.state = scanner.showSystemPorts ? .on : .off
        menu.addItem(systemToggle)

        let loginToggle = NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        )
        loginToggle.target = self
        loginToggle.state = isLaunchAtLoginEnabled() ? .on : .off
        menu.addItem(loginToggle)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit PortPilot", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    private func replaceMenuContents(_ menu: NSMenu, with source: NSMenu) {
        menu.removeAllItems()
        while source.numberOfItems > 0 {
            guard let item = source.item(at: 0) else { break }
            source.removeItem(item)
            menu.addItem(item)
        }
    }

    private func refreshMenuIfOpen() {
        guard menuIsOpen, let menu = statusItem.menu else { return }
        replaceMenuContents(menu, with: buildMenu())
    }

    @objc private func showDetails() {
        detailWindowController.showWindow()
    }

    @objc private func changeInterval(_ sender: NSMenuItem) {
        scanner.updateInterval(TimeInterval(sender.tag))
    }

    @objc private func toggleSystemPorts() {
        scanner.showSystemPorts.toggle()
    }

    @objc private func toggleLaunchAtLogin() {
        if #available(macOS 13.0, *) {
            let service = SMAppService.mainApp
            do {
                if service.status == .enabled {
                    try service.unregister()
                } else {
                    try service.register()
                }
            } catch {
                print("Launch at login toggle failed: \(error)")
            }
        }
    }

    @objc private func quitApp() {
        scanner.stopScanning()
        NSApp.terminate(nil)
    }

    private func killPort(_ port: PortProcess) {
        _ = processManager.terminateWithFallback(pid: port.pid)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            self?.scanner.scan()
        }
    }

    private func isLaunchAtLoginEnabled() -> Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }
}

extension AppDelegate: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        menuIsOpen = true
        replaceMenuContents(menu, with: buildMenu())
    }

    func menuDidClose(_ menu: NSMenu) {
        menuIsOpen = false
    }
}
