import Cocoa
import Carbon

enum SnapAction: String, CaseIterable {
    case leftHalf, rightHalf, topHalf, bottomHalf
    case topLeft, topRight, bottomLeft, bottomRight
    case leftThird, centerThird, rightThird
    case leftTwoThirds, centerTwoThirds, rightTwoThirds
    case maximize, center, restore
    case nextDisplay, previousDisplay

    var displayName: String {
        switch self {
        case .leftHalf: return "Left Half"
        case .rightHalf: return "Right Half"
        case .topHalf: return "Top Half"
        case .bottomHalf: return "Bottom Half"
        case .topLeft: return "Top Left"
        case .topRight: return "Top Right"
        case .bottomLeft: return "Bottom Left"
        case .bottomRight: return "Bottom Right"
        case .leftThird: return "Left Third"
        case .centerThird: return "Center Third"
        case .rightThird: return "Right Third"
        case .leftTwoThirds: return "Left Two Thirds"
        case .centerTwoThirds: return "Center Two Thirds"
        case .rightTwoThirds: return "Right Two Thirds"
        case .maximize: return "Maximize"
        case .center: return "Center"
        case .restore: return "Restore"
        case .nextDisplay: return "Next Display"
        case .previousDisplay: return "Previous Display"
        }
    }

    var defaultHotkey: (modifiers: UInt32, keyCode: UInt32) {
        switch self {
        case .leftHalf:        return (0, UInt32(kVK_LeftArrow))
        case .rightHalf:       return (0, UInt32(kVK_RightArrow))
        case .topHalf:         return (0, UInt32(kVK_UpArrow))
        case .bottomHalf:      return (0, UInt32(kVK_DownArrow))
        case .topLeft:         return (0, UInt32(kVK_ANSI_U))
        case .topRight:        return (0, UInt32(kVK_ANSI_I))
        case .bottomLeft:      return (0, UInt32(kVK_ANSI_J))
        case .bottomRight:     return (0, UInt32(kVK_ANSI_K))
        case .leftThird:       return (0, UInt32(kVK_ANSI_Comma))
        case .centerThird:     return (0, UInt32(kVK_ANSI_Slash))
        case .rightThird:      return (0, UInt32(kVK_ANSI_Period))
        case .leftTwoThirds:   return (0, UInt32(kVK_ANSI_LeftBracket))
        case .centerTwoThirds: return (0, UInt32(kVK_ANSI_Backslash))
        case .rightTwoThirds:  return (0, UInt32(kVK_ANSI_RightBracket))
        case .maximize:        return (0, UInt32(kVK_Return))
        case .center:          return (0, UInt32(kVK_ANSI_C))
        case .restore:         return (0, UInt32(kVK_Delete))
        case .nextDisplay:     return (UInt32(shiftKey), UInt32(kVK_RightArrow))
        case .previousDisplay: return (UInt32(shiftKey), UInt32(kVK_LeftArrow))
        }
    }

    /// Whether this action can cycle across monitors when repeated
    var hasCycleDirection: Bool {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf,
             .topLeft, .topRight, .bottomLeft, .bottomRight,
             .leftThird, .rightThird, .leftTwoThirds, .rightTwoThirds:
            return true
        default:
            return false
        }
    }

    var category: String {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf: return "Halves"
        case .topLeft, .topRight, .bottomLeft, .bottomRight: return "Quarters"
        case .leftThird, .centerThird, .rightThird: return "Thirds"
        case .leftTwoThirds, .centerTwoThirds, .rightTwoThirds: return "Two Thirds"
        case .maximize, .center, .restore: return "Other"
        case .nextDisplay, .previousDisplay: return "Display"
        }
    }
}
