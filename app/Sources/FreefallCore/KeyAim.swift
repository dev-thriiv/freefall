import CoreGraphics

/// Where the companion flies for a keyboard line, which has no point of its
/// own: a shortcut (cmd+t, cmd+l) lands at the top of the window, where tabs
/// and address bars live; typing and plain keys land on the focused field.
/// Global points, top-left origin. Pure, so it is tested without windows.
public enum KeyAim {
    static let modifiers: Set<String> = ["cmd", "command", "ctrl", "control", "option", "alt", "shift", "fn"]
    static let shortcutModifiers: Set<String> = ["cmd", "command", "ctrl", "control", "option", "alt"]

    /// Keyboard lines the companion should visibly go to.
    public static func isKeys(_ c: Command) -> Bool {
        switch c {
        case .press, .type: return true
        default: return false
        }
    }

    public static func isShortcut(_ c: Command) -> Bool {
        guard case .press(let keys) = c else { return false }
        let k = Set(keys.map { $0.lowercased() })
        return !k.isDisjoint(with: shortcutModifiers) && !k.isSubset(of: modifiers)
    }

    public static func point(for c: Command, window: CGRect?, focus: CGRect?) -> CGPoint? {
        let usableFocus = focus.flatMap { f -> CGRect? in
            guard f.width >= 4, f.height >= 4 else { return nil }
            if let w = window, !w.intersects(f) { return nil }
            return f
        }
        if isShortcut(c), let w = window {
            return CGPoint(x: w.midX, y: w.minY + min(28, w.height / 2))
        }
        if let f = usableFocus {
            // A big focused area (a web page, a document): its top part, not
            // its middle, so the pointer sits where the text goes.
            return CGPoint(x: f.midX, y: f.height > 160 ? f.minY + 60 : f.midY)
        }
        return window.map { CGPoint(x: $0.midX, y: $0.midY) }
    }
}
