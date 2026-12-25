import AppKit

/// Walks the user through turning on Screen Recording and reopening iSnap.
final class PermissionWindowController: NSWindowController {
    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 240),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Set Up iSnap"
        window.isReleasedWhenClosed = false

        super.init(window: window)
        buildContent(in: window)
        window.center()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        NSRunningApplication.current.activate(options: [.activateIgnoringOtherApps])
        window?.makeKeyAndOrderFront(sender)
    }

    private func buildContent(in window: NSWindow) {
        let root = NSView()
        window.contentView = root

        let title = NSTextField(labelWithString: "iSnap needs Screen Recording access")
        title.font = .systemFont(ofSize: 18, weight: .semibold)

        let steps = NSTextField(wrappingLabelWithString: """
        macOS requires this permission before an app can take screenshots.

        1. Open Settings and turn on iSnap under Screen Recording.
        2. Come back here and choose Quit & Reopen. The permission only takes effect after iSnap restarts.
        """)
        steps.isSelectable = false
        steps.preferredMaxLayoutWidth = 432

        let settingsButton = NSButton(
            title: "Open Settings",
            target: self,
            action: #selector(openSettings)
        )
        settingsButton.bezelStyle = .rounded

        let reopenButton = NSButton(
            title: "Quit & Reopen",
            target: self,
            action: #selector(quitAndReopen)
        )
        reopenButton.bezelStyle = .rounded

        let buttons = NSStackView(views: [settingsButton, reopenButton])
        buttons.orientation = .horizontal
        buttons.spacing = 10

        let content = NSStackView(views: [title, steps, buttons])
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = 14
        content.setCustomSpacing(20, after: steps)
        content.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(content)

        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: root.topAnchor, constant: 24),
            content.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 24),
            content.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -24),
            content.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -20),
            steps.widthAnchor.constraint(equalToConstant: 432)
        ])
    }

    @objc private func openSettings() {
        // Requesting again makes sure iSnap is in the list if its entry was removed.
        ScreenRecordingPermission.request()
        ScreenRecordingPermission.openSettings()
    }

    @objc private func quitAndReopen() {
        do {
            try AppRelauncher.relaunch()
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "iSnap couldn't reopen itself"
            alert.informativeText = "Quit iSnap from the menu bar, then open it again from Applications."
            alert.runModal()
        }
    }
}
