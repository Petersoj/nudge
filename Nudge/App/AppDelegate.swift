import Cocoa
import ApplicationServices

class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        _ = DisplayHelper.shared
        if AXIsProcessTrusted() {
            HotkeyManager.shared.start()
        } else {
            AccessibilityHelper.shared.requestAccessAndPoll {_ in
                DispatchQueue.main.async {
                    HotkeyManager.shared.start()
                }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        HotkeyManager.shared.stop()
    }
}
