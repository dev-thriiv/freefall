import CoreGraphics
import Testing
@testable import FreefallCore

@Suite struct KeyAimTests {
    let window = CGRect(x: 100, y: 50, width: 1000, height: 700)

    @Test func aShortcutGoesToTheTopOfTheWindow() {
        let p = KeyAim.point(for: .press(keys: ["cmd", "t"]), window: window, focus: CGRect(x: 300, y: 400, width: 200, height: 30))
        #expect(p == CGPoint(x: 600, y: 78))
    }

    @Test func typingGoesToTheFocusedField() {
        let field = CGRect(x: 300, y: 400, width: 200, height: 30)
        #expect(KeyAim.point(for: .type(text: "hi"), window: window, focus: field) == CGPoint(x: 400, y: 415))
        #expect(KeyAim.point(for: .press(keys: ["return"]), window: window, focus: field) == CGPoint(x: 400, y: 415))
        // A whole page focused: near its top.
        let page = CGRect(x: 100, y: 130, width: 1000, height: 620)
        #expect(KeyAim.point(for: .type(text: "hi"), window: window, focus: page) == CGPoint(x: 600, y: 190))
    }

    @Test func noFocusOrAFocusElsewhereFallsBackToTheWindow() {
        #expect(KeyAim.point(for: .type(text: "x"), window: window, focus: nil) == CGPoint(x: 600, y: 400))
        let away = CGRect(x: 3000, y: 3000, width: 50, height: 20)
        #expect(KeyAim.point(for: .type(text: "x"), window: window, focus: away) == CGPoint(x: 600, y: 400))
        #expect(KeyAim.point(for: .type(text: "x"), window: nil, focus: nil) == nil)
    }

    @Test func onlyKeyLinesAndRealShortcuts() {
        #expect(KeyAim.isKeys(.press(keys: ["cmd", "t"])) && KeyAim.isKeys(.type(text: "a")))
        #expect(!KeyAim.isKeys(.click(x: 1, y: 1, button: .left, count: 1)))
        #expect(KeyAim.isShortcut(.press(keys: ["cmd", "t"])))
        #expect(!KeyAim.isShortcut(.press(keys: ["shift", "a"])) && !KeyAim.isShortcut(.press(keys: ["cmd"])))
    }
}
