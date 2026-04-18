import Foundation

#if canImport(UIKit) && !os(watchOS)
import UIKit
#endif
#if canImport(AppKit)
import AppKit
#endif

/// Copy study text to the system pasteboard (macOS / iOS).
enum PasteboardHelpers {
    static func copyString(_ string: String) {
        #if canImport(UIKit) && !os(watchOS)
        UIPasteboard.general.string = string
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(string, forType: .string)
        #endif
    }
}
