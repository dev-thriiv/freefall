import Testing
@testable import FreefallCore

@Suite struct FnHoldTests {
    @Test func holdingFnAloneTalksUntilRelease() {
        var f = FnHold()
        #expect(f.fn(pressed: true) == .arm)
        #expect(f.timerFired() == .start)
        #expect(f.talking)
        #expect(f.fn(pressed: false) == .stop)
        #expect(!f.talking)
    }

    @Test func aQuickTapNeverTalks() {
        var f = FnHold()
        #expect(f.fn(pressed: true) == .arm)
        #expect(f.fn(pressed: false) == .disarm)
        #expect(f.timerFired() == .none)
    }

    @Test func fnWithAnotherKeyIsACombinationNotTalk() {
        var f = FnHold()
        _ = f.fn(pressed: true)
        #expect(f.otherKey() == .disarm)
        #expect(f.timerFired() == .none)
        #expect(f.fn(pressed: false) == .disarm)
        // The next plain hold talks again.
        #expect(f.fn(pressed: true) == .arm)
        #expect(f.timerFired() == .start)
    }

    @Test func otherKeysOnceTalkingDoNotCutIt() {
        var f = FnHold()
        _ = f.fn(pressed: true)
        _ = f.timerFired()
        #expect(f.otherKey() == .none)
        #expect(f.fn(pressed: false) == .stop)
    }

    @Test func repeatedFlagEventsAreIgnored() {
        var f = FnHold()
        #expect(f.fn(pressed: true) == .arm)
        #expect(f.fn(pressed: true) == .none)
        #expect(f.fn(pressed: false) == .disarm)
        #expect(f.fn(pressed: false) == .none)
    }
}
