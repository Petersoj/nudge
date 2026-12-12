import Cocoa
import Carbon

enum SnapAction: String, CaseIterable {
    case leftHalf, rightHalf, topHalf, bottomHalf
    case topLeft, topRight, bottomLeft, bottomRight
    case leftThird, centerThird, rightThird
    case leftTwoThirds, centerTwoThirds, rightTwoThirds
    case maximize, center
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
        case .nextDisplay: return "Next Display"
        case .previousDisplay: return "Previous Display"
        }
    }

    var hotkey: UInt32 {
        switch self {
        case .leftHalf:        return UInt32(kVK_LeftArrow)
        case .rightHalf:       return UInt32(kVK_RightArrow)
        case .topHalf:         return UInt32(kVK_UpArrow)
        case .bottomHalf:      return UInt32(kVK_DownArrow)
        case .topLeft:         return UInt32(kVK_ANSI_U)
        case .topRight:        return UInt32(kVK_ANSI_I)
        case .bottomLeft:      return UInt32(kVK_ANSI_J)
        case .bottomRight:     return UInt32(kVK_ANSI_K)
        case .leftThird:       return UInt32(kVK_ANSI_Comma)
        case .centerThird:     return UInt32(kVK_ANSI_Slash)
        case .rightThird:      return UInt32(kVK_ANSI_Period)
        case .leftTwoThirds:   return UInt32(kVK_ANSI_LeftBracket)
        case .centerTwoThirds: return UInt32(kVK_ANSI_Backslash)
        case .rightTwoThirds:  return UInt32(kVK_ANSI_RightBracket)
        case .maximize:        return UInt32(kVK_Return)
        case .center:          return UInt32(kVK_ANSI_O)
        case .nextDisplay:     return UInt32(kVK_ANSI_Equal)
        case .previousDisplay: return UInt32(kVK_ANSI_Minus)
        }
    }

    var oppositeFill: SnapAction {
        switch self {
        case .leftHalf: return .rightHalf
        case .rightHalf: return .leftHalf
        case .topHalf: return .bottomHalf
        case .bottomHalf: return .topHalf
        case .topLeft: return .topRight
        case .topRight: return .topLeft
        case .bottomLeft: return .bottomRight
        case .bottomRight: return .bottomLeft
        case .leftThird: return .rightTwoThirds
        case .rightThird: return .leftTwoThirds
        case .leftTwoThirds: return .rightThird
        case .rightTwoThirds: return .leftThird
        case .nextDisplay: return .nextDisplay
        case .previousDisplay: return .previousDisplay
        default: return self
        }
    }
}
