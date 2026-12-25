import AppKit
import CoreGraphics

/// The parts of macOS's Screen Recording permission that an app can control.
/// Only the user can turn the permission on, and a running app usually keeps
/// seeing the old answer until it is reopened.
enum ScreenRecordingPermission {
    static var isGranted: Bool {
        CGPreflightScreenCaptureAccess()
    }

    /// Adds iSnap to the Screen Recording list. macOS shows its own prompt the
    /// first time; later calls do nothing visible.
    static func request() {
        _ = CGRequestScreenCaptureAccess()
    }

    static func openSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}

enum AppRelauncher {
    /// Waits for the given process to exit, then opens the app again. Waiting avoids
    /// two copies competing for the same global shortcuts.
    static func helperArguments(processID: Int32, appPath: String) -> [String] {
        let script = "while /bin/kill -0 \"$1\" 2>/dev/null; do /bin/sleep 0.1; done; exec /usr/bin/open \"$2\""
        return ["-c", script, "isnap-relaunch", String(processID), appPath]
    }

    static func relaunch() throws {
        let helper = Process()
        helper.executableURL = URL(fileURLWithPath: "/bin/sh")
        helper.arguments = helperArguments(
            processID: ProcessInfo.processInfo.processIdentifier,
            appPath: Bundle.main.bundlePath
        )
        try helper.run()
        NSApp.terminate(nil)
    }
}
