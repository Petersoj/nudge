import Cocoa
import ApplicationServices
import os.log

private let log = OSLog(subsystem: "run.nudge.app", category: "WindowManager")
private let kAXEnhancedUserInterface = "AXEnhancedUserInterface" as CFString

final class WindowManager {
    static let shared = WindowManager()

    // MARK: - Get Focused Window

    func getFocusedWindow() -> AXUIElement? {
        // Step 1: Get the frontmost app's PID (two strategies)
        let pid: pid_t
        let appElement: AXUIElement

        let systemWide = AXUIElementCreateSystemWide()
        var focusedApp: AnyObject?
        let appResult = AXUIElementCopyAttributeValue(systemWide, kAXFocusedApplicationAttribute as CFString, &focusedApp)

        if appResult == .success, let axApp = axElement(from: focusedApp) {
            var p: pid_t = 0
            guard AXUIElementGetPid(axApp, &p) == .success else { return nil }
            pid = p
            appElement = axApp
        } else if let frontApp = NSWorkspace.shared.frontmostApplication {
            pid = frontApp.processIdentifier
            appElement = AXUIElementCreateApplication(pid)
        } else {
            os_log("getFocusedWindow: no app found")
            return nil
        }

        let appName = NSRunningApplication(processIdentifier: pid)?.localizedName ?? "pid:\(pid)"

        // Step 2: Try AX attributes to get the focused/main window
        if let window = axWindow(from: appElement, appName: appName) {
            return window
        }

        // Step 3: If appElement came from systemWide, also try PID-based element
        if appResult == .success {
            let pidApp = AXUIElementCreateApplication(pid)
            if let window = axWindow(from: pidApp, appName: appName) {
                os_log("getFocusedWindow: OK via PID-rebased [\(appName)]")
                return window
            }
        }

        // Step 4: Use CGWindowList to find the topmost on-screen window for this PID,
        //         then match it to an AX window by position
        if let window = windowViaCGWindowList(pid: pid, appName: appName) {
            return window
        }

        os_log("getFocusedWindow: ALL methods failed [\(appName)]")
        return nil
    }

    /// Try focusedWindow → mainWindow → windows[] on an AX app element
    private func axWindow(from appElement: AXUIElement, appName: String) -> AXUIElement? {
        // focusedWindow
        var fw: AnyObject?
        if AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &fw) == .success,
           let w = axElement(from: fw), getPosition(of: w) != nil {
            return w
        }
        // mainWindow
        var mw: AnyObject?
        if AXUIElementCopyAttributeValue(appElement, kAXMainWindowAttribute as CFString, &mw) == .success,
           let w = axElement(from: mw), getPosition(of: w) != nil {
            return w
        }
        // walk windows array
        var wl: AnyObject?
        if AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &wl) == .success,
           let windows = wl as? [AXUIElement] {
            for w in windows {
                if getPosition(of: w) != nil, getSize(of: w) != nil {
                    return w
                }
            }
        }
        return nil
    }

    /// Use CGWindowListCopyWindowInfo to find the topmost window for a PID,
    /// then match its bounds against AX windows to return the correct AXUIElement
    private func windowViaCGWindowList(pid: pid_t, appName: String) -> AXUIElement? {
        let allWindows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []

        // Find the topmost (first in z-order) normal window for this PID
        var targetBounds: CGRect?
        for info in allWindows {
            guard let wPid = info[kCGWindowOwnerPID as String] as? pid_t, wPid == pid,
                  let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
                  let bounds = info[kCGWindowBounds as String] as? [String: CGFloat] else { continue }
            let x = bounds["X"] ?? 0, y = bounds["Y"] ?? 0
            let w = bounds["Width"] ?? 0, h = bounds["Height"] ?? 0
            if w > 50 && h > 50 { // skip tiny windows (tooltips, etc.)
                targetBounds = CGRect(x: x, y: y, width: w, height: h)
                break // first match = topmost in z-order
            }
        }

        guard let target = targetBounds else { return nil }

        // Now match against AX windows by position
        let pidApp = AXUIElementCreateApplication(pid)
        var wl: AnyObject?
        guard AXUIElementCopyAttributeValue(pidApp, kAXWindowsAttribute as CFString, &wl) == .success,
              let windows = wl as? [AXUIElement] else { return nil }

        for w in windows {
            guard let pos = getPosition(of: w), let size = getSize(of: w) else { continue }
            if abs(pos.x - target.origin.x) < 10 &&
               abs(pos.y - target.origin.y) < 10 &&
               abs(size.width - target.width) < 10 &&
               abs(size.height - target.height) < 10 {
                os_log("getFocusedWindow: OK via CGWindowList match [\(appName)]")
                return w
            }
        }

        // If no exact match, return the first window that has both pos and size
        for w in windows {
            if getPosition(of: w) != nil, getSize(of: w) != nil {
                os_log("getFocusedWindow: OK via CGWindowList first-visible [\(appName)]")
                return w
            }
        }

        return nil
    }

    // MARK: - Get/Set Window Position & Size

    func getFrame(of window: AXUIElement) -> CGRect? {
        guard let position = getPosition(of: window),
              let size = getSize(of: window) else { return nil }
        return CGRect(origin: position, size: size)
    }

    func getPosition(of window: AXUIElement) -> CGPoint? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &value) == .success,
              let axValue = axValue(from: value),
              AXValueGetType(axValue) == .cgPoint else { return nil }
        var point = CGPoint.zero
        return AXValueGetValue(axValue, .cgPoint, &point) ? point : nil
    }

    func getSize(of window: AXUIElement) -> CGSize? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &value) == .success,
              let axValue = axValue(from: value),
              AXValueGetType(axValue) == .cgSize else { return nil }
        var size = CGSize.zero
        return AXValueGetValue(axValue, .cgSize, &size) ? size : nil
    }

    @discardableResult
    func setPosition(of window: AXUIElement, to point: CGPoint) -> Bool {
        var p = point
        guard let value = AXValueCreate(.cgPoint, &p) else { return false }
        return AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, value) == .success
    }

    @discardableResult
    func setSize(of window: AXUIElement, to size: CGSize) -> Bool {
        var s = size
        guard let value = AXValueCreate(.cgSize, &s) else { return false }
        return AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, value) == .success
    }

    // MARK: - Move Window to Frame

    @discardableResult
    func move(window: AXUIElement, to frame: CGRect) -> Bool {
        disableEnhancedUI(for: window)
        let positioned = setPosition(of: window, to: frame.origin)
        let resized = setSize(of: window, to: frame.size)
        return resized && positioned
    }

    /// Disable AXEnhancedUserInterface on the app — Chrome/Chromium enables this
    /// which causes animated window moves via AX. Rectangle uses the same workaround.
    private func disableEnhancedUI(for window: AXUIElement) {
        var pid: pid_t = 0
        guard AXUIElementGetPid(window, &pid) == .success else { return }
        let app = AXUIElementCreateApplication(pid)
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(app, kAXEnhancedUserInterface, &value) == .success,
              let enabled = value as? NSNumber, enabled.boolValue else { return }
        AXUIElementSetAttributeValue(app, kAXEnhancedUserInterface, kCFBooleanFalse)
    }

    // MARK: - Snap Actions

    func performAction(_ action: SnapAction) {
        // Try AX-based window detection first
        if let window = getFocusedWindow() {
            performActionOnAXWindow(window, action: action)
            return
        }
        os_log("performAction(\(action.rawValue)): no focused window")
        os_log("performAction: no focused window", log: log, type: .error)
    }

    func performActionOnAllWindows(_ action: SnapAction, exceptThisWindow: AXUIElement? = nil) {
        var allWindows: [AXUIElement] = []
        var inaccessibleAppCount = 0
        for app in NSWorkspace.shared.runningApplications {
            guard app.activationPolicy == .regular else { continue }
            let appElement = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(appElement, 0.25)
            var value: AnyObject?
            let result = AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &value)
            guard result == .success, let windows = value as? [AXUIElement] else {
                inaccessibleAppCount += 1
                continue
            }
            allWindows.append(contentsOf: windows)
        }
        if let excluded = exceptThisWindow {
            allWindows.removeAll { CFEqual($0, excluded) }
        }
        let windowCount = allWindows.count
        DispatchQueue.concurrentPerform(iterations: windowCount) { i in
            performActionOnAXWindow(allWindows[i], action: action)
        }
        if inaccessibleAppCount > 0 {
            os_log("performActionOnAllWindows(\(action.rawValue)): could not read windows from \(inaccessibleAppCount) apps")
            os_log("performActionOnAllWindows: could not read windows from %d apps", log: log, type: .error, inaccessibleAppCount)
        }
        if windowCount == 0 {
            os_log("performActionOnAllWindows(\(action.rawValue)): no AX windows found")
            os_log("performActionOnAllWindows: no AX windows found", log: log, type: .error)
        }
    }
    
    func performActionOnAllWindowsOppositeFill(_ action: SnapAction) {
        let oppositeFill = action.oppositeFill
        if action == oppositeFill {
            performActionOnAllWindows(action)
        } else if let window = getFocusedWindow() {
            performActionOnAXWindow(window, action: action)
            performActionOnAllWindows(oppositeFill, exceptThisWindow: window)
            return
        }
    }

    private func performActionOnAXWindow(_ window: AXUIElement, action: SnapAction) {
        var pid: pid_t = 0
        guard AXUIElementGetPid(window, &pid) == .success else {
            os_log("performAction: cannot resolve window PID")
            return
        }
        let appName = NSRunningApplication(processIdentifier: pid)?.localizedName ?? "?"
        os_log("performAction: %{public}@ on %{public}@", log: log, type: .info, action.rawValue, appName)
        guard let currentFrame = getFrame(of: window) else {
            os_log("performAction: cannot get window frame", log: log, type: .error)
            return
        }
        let currentScreen = DisplayHelper.shared.currentScreen(for: currentFrame)
        switch action {
        case .center:
            center(window: window, on: currentScreen)
            return
        case .nextDisplay:
            moveToDisplay(window: window, from: currentScreen, next: true)
            return
        case .previousDisplay:
            moveToDisplay(window: window, from: currentScreen, next: false)
            return
        default:
            break
        }
        if let targetFrame = SnapZone.frame(for: action, on: currentScreen) {
            let cgFrame = convertToCG(nsFrame: targetFrame)
            move(window: window, to: cgFrame)
        }
    }

    // MARK: - Special Actions

    private func center(window: AXUIElement, on screen: NSScreen) {
        guard let size = getSize(of: window) else { return }
        let screenCG = convertToCG(nsFrame: screen.visibleFrame)
        let cgX = screenCG.minX + (screenCG.width - size.width) / 2
        let cgY = screenCG.minY + (screenCG.height - size.height) / 2
        if setPosition(of: window, to: CGPoint(x: cgX, y: cgY)) {
            os_log("center: failed to move window")
        }
    }

    private func moveToDisplay(window: AXUIElement, from currentScreen: NSScreen, next: Bool) {
        let targetScreen: NSScreen?
        if next {
            targetScreen = DisplayHelper.shared.nextScreen(from: currentScreen)
        } else {
            targetScreen = DisplayHelper.shared.previousScreen(from: currentScreen)
        }
        guard let screen = targetScreen else { return }
        let targetFrame = screen.visibleFrame
        let cgFrame = convertToCG(nsFrame: targetFrame)
        move(window: window, to: cgFrame)
    }

    // MARK: - Coordinate Conversion

    func convertToCG(nsFrame: CGRect) -> CGRect {
        DisplayHelper.shared.cgFrame(fromAppKitFrame: nsFrame)
    }

    private func fallbackWindowID(pid: pid_t, window: AXUIElement) -> String {
        "\(pid)-ax-\(CFHash(window))"
    }

    private func axElement(from value: AnyObject?) -> AXUIElement? {
        guard let value,
              CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return unsafeBitCast(value, to: AXUIElement.self)
    }

    private func axValue(from value: AnyObject?) -> AXValue? {
        guard let value,
              CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        return unsafeBitCast(value, to: AXValue.self)
    }
}
