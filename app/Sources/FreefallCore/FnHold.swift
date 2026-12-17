import Foundation

/// Push to talk on the Fn (globe) key. Fn is a modifier, so it cannot be a
/// Carbon hotkey: the app watches its presses and asks this what to do. Talk
/// starts only once Fn has been held alone for `delay`, so Fn+F1 (brightness)
/// or Fn+Delete never starts listening. Pure, so the rules are tested.
public struct FnHold: Equatable, Sendable {
    public enum Action: Equatable, Sendable { case none, arm, disarm, start, stop }

    /// How long Fn must be held alone before listening starts.
    public static let delay: TimeInterval = 0.2

    public private(set) var held = false
    public private(set) var talking = false
    private var spoiled = false

    public init() {}

    /// Fn went down or up. Down arms the timer; up stops talk or cancels it.
    public mutating func fn(pressed: Bool) -> Action {
        guard pressed != held else { return .none }
        held = pressed
        if pressed {
            spoiled = false
            return .arm
        }
        if talking {
            talking = false
            return .stop
        }
        return .disarm
    }

    /// Another key or modifier while Fn is down: it is a combination, not talk.
    public mutating func otherKey() -> Action {
        guard held, !talking, !spoiled else { return .none }
        spoiled = true
        return .disarm
    }

    /// The timer armed on Fn down fired.
    public mutating func timerFired() -> Action {
        guard held, !talking, !spoiled else { return .none }
        talking = true
        return .start
    }
}
