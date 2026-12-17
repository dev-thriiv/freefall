import Foundation

/// Fn (globe) as an on/off switch: a short tap of Fn alone turns listening on,
/// the next tap turns it off. Fn is a modifier, so it cannot be a Carbon
/// hotkey: the app watches its presses and asks this what to do. Any other
/// key while Fn is down (Fn+F1 brightness, Fn+Delete) and a long press are
/// not taps. Pure, so the rules are tested.
public struct FnTap: Equatable, Sendable {
    /// Longer than this is a held key, not a tap.
    public static let maxTap: TimeInterval = 0.6

    public private(set) var held = false
    private var spoiled = false
    private var downAt: TimeInterval = 0

    public init() {}

    /// Fn went down or up at `t` (seconds). True: a tap, flip listening.
    public mutating func fn(pressed: Bool, at t: TimeInterval) -> Bool {
        guard pressed != held else { return false }
        held = pressed
        if pressed {
            spoiled = false
            downAt = t
            return false
        }
        return !spoiled && t - downAt <= Self.maxTap
    }

    /// Another key or modifier while Fn is down: a combination, not a tap.
    public mutating func otherKey() {
        if held { spoiled = true }
    }
}
