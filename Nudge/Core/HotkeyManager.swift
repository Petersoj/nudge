import Cocoa
import Carbon
import os.log

private let log = OSLog(subsystem: "run.nudge.app", category: "HotkeyManager")

enum SnapActionTarget: String, CaseIterable {
    case focused, allWindows, allWindowsOppositeFill
}

final class HotkeyManager {

    static let shared = HotkeyManager()
    private var hotkeyRefs: [EventHotKeyRef] = []
    private var actionMap: [UInt32: (action: SnapAction, target: SnapActionTarget)] = [:]
    private var isRunning = false
    private var handlerInstalled = false
    private var lastEventTime: UInt64 = 0

    func start() {
        guard !isRunning else { return }
        isRunning = true
        if !handlerInstalled {
            installEventHandler()
            handlerInstalled = true
            os_log("HotkeyManager: event handler installed")
        }
        registerAllHotkeys()
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        unregisterAllHotkeys()
    }

    // MARK: - Carbon Event Handler

    private func installEventHandler() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let handler: EventHandlerUPP = { _, event, _ -> OSStatus in
            var hotKeyID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            os_log("carbon-event: id=\(hotKeyID.id)")
            DispatchQueue.main.async {
                HotkeyManager.shared.handleHotkey(id: hotKeyID.id)
            }
            return noErr
        }
        InstallEventHandler(GetApplicationEventTarget(), handler, 1, &eventType, nil, nil)
    }

    private func handleHotkey(id: UInt32) {
        guard let action = actionMap[id] else { return }
        os_log("handleHotkey: id=\(id) action=\(action.action.displayName)")
        let now = DispatchTime.now().uptimeNanoseconds
        let elapsed = now - lastEventTime
        if elapsed < 100_000_000 { return }
        lastEventTime = now
        switch action.target {
        case .focused:
            WindowManager.shared.performAction(action.action)
            break
        case .allWindows:
            WindowManager.shared.performActionOnAllWindows(action.action)
            break
        case .allWindowsOppositeFill:
            WindowManager.shared.performActionOnAllWindowsOppositeFill(action.action)
            break
        }
    }

    // MARK: - Registration

    private func registerAllHotkeys() {
        var id: UInt32 = 0;
        for action in SnapAction.allCases {
            registerHotkey(id: id, action: action, target: .focused, modifiers: UInt32(controlKey | optionKey), keyCode: action.hotkey)
            id += 1
            registerHotkey(id: id, action: action, target: .allWindows, modifiers: UInt32(controlKey | optionKey | cmdKey), keyCode: action.hotkey)
            id += 1
            registerHotkey(id: id, action: action, target: .allWindowsOppositeFill, modifiers: UInt32(controlKey | cmdKey), keyCode: action.hotkey)
            id += 1
        }
    }

    private func registerHotkey(id: UInt32, action: SnapAction, target: SnapActionTarget, modifiers: UInt32, keyCode: UInt32) {
        actionMap[id] = (action, target)
        var hotkeyRef: EventHotKeyRef?
        let status = RegisterEventHotKey(keyCode, modifiers, EventHotKeyID(signature: OSType(0x4E554447), id: id), GetApplicationEventTarget(), 0, &hotkeyRef)
        if status == noErr, let ref = hotkeyRef {
            hotkeyRefs.append(ref)
        } else {
            os_log("FAILED to register hotkey \(action.rawValue) status=\(status)")
        }
    }

    private func unregisterAllHotkeys() {
        for ref in hotkeyRefs {
            UnregisterEventHotKey(ref)
        }
        hotkeyRefs.removeAll()
        actionMap.removeAll()
    }
}
