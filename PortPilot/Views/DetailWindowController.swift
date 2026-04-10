import Cocoa
import SwiftUI

final class DetailWindowController {
    private var window: NSWindow?
    private let scanner: PortScanner

    init(scanner: PortScanner) {
        self.scanner = scanner
    }

    func showWindow() {
        if let existingWindow = window {
            existingWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let contentView = PortListView(scanner: scanner)
        let hostingView = NSHostingView(rootView: contentView)

        let newWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 700, height: 500),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )

        newWindow.contentView = hostingView
        newWindow.title = "PortPilot"
        newWindow.titlebarAppearsTransparent = false
        newWindow.isReleasedWhenClosed = false
        newWindow.center()
        newWindow.setFrameAutosaveName("PortPilotDetailWindow")
        newWindow.makeKeyAndOrderFront(nil)
        newWindow.delegate = WindowCloseDelegate.shared

        NSApp.activate(ignoringOtherApps: true)

        self.window = newWindow
    }

    func close() {
        window?.close()
        window = nil
    }
}

private final class WindowCloseDelegate: NSObject, NSWindowDelegate {
    static let shared = WindowCloseDelegate()
}
