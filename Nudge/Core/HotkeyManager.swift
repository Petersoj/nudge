import Cocoa
import Carbon
import os.log

private let log = OSLog(subsystem: "run.nudge.app", category: "HotkeyManager")

final class HotkeyManager {
    static let shared = HotkeyManager()
    private var hotkeyRefs: [EventHotKeyRef] = []
    private var actionMap: [UInt32: SnapAction] = [:]
    private var nextID: UInt32 = 0
    private var isRunning = false
    private var handlerInstalled = false
    private var lastEventTime: UInt64 = 0

    func start() {
        guard !isRunning else { return }
        isRunning = true
        let trusted = AXIsProcessTrusted()
        os_log("HotkeyManager.start() trusted=\(trusted)")
        if !handlerInstalled {
            installEventHandler()
            handlerInstalled = true
            os_log("HotkeyManager: event handler installed")
        }
        registerAllHotkeys()
        os_log("HotkeyManager: \(self.actionMap.count) hotkeys registered, trusted=\(trusted)")
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        unregisterAllHotkeys()
    }

    func reloadHotkeys() {
        unregisterAllHotkeys()
        registerAllHotkeys()
    }

    func pause() {
        unregisterAllHotkeys()
    }

    func resume() {
        registerAllHotkeys()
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
        let actionName = actionMap[id]?.displayName ?? "nil"
        os_log("hotkey: id=%d action=%{public}@", log: log, type: .info, id, actionName)
        os_log("handleHotkey: id=\(id) action=\(actionName)")
        guard let action = actionMap[id] else { return }

        let now = DispatchTime.now().uptimeNanoseconds
        let elapsed = now - lastEventTime
        if elapsed < 100_000_000 { return }
        lastEventTime = now

        if (id % 2 == 0) {
            WindowManager.shared.performAction(action)
        } else {
            WindowManager.shared.performActionOnAllWindows(action)
        }
    }

    // MARK: - Registration

    private func registerAllHotkeys() {
        for action in SnapAction.allCases {
            let hotkey = action.defaultHotkey
            registerHotkey(action: action, modifiers: hotkey.modifiers | UInt32(controlKey | optionKey), keyCode: hotkey.keyCode)
            registerHotkey(action: action, modifiers: hotkey.modifiers | UInt32(controlKey | optionKey | cmdKey), keyCode: hotkey.keyCode)
        }
    }

    private func registerHotkey(action: SnapAction, modifiers: UInt32, keyCode: UInt32) {
        let id = nextID
        nextID += 1
        actionMap[id] = action
        let hotkeyID = EventHotKeyID(signature: OSType(0x4E554447), id: id)
        var hotkeyRef: EventHotKeyRef?
        let status = RegisterEventHotKey(keyCode, modifiers, hotkeyID, GetApplicationEventTarget(), 0, &hotkeyRef)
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
        nextID = 1
    }
}
