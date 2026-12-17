import Testing
@testable import FreefallCore

@Suite struct FnTapTests {
    @Test func aShortTapFlips() {
        var f = FnTap()
        do { let r = f.fn(pressed: true, at: 0); #expect(!r) }
        do { let r = f.fn(pressed: false, at: 0.15); #expect(r) }
        do { let r = f.fn(pressed: true, at: 1); #expect(!r) }
        do { let r = f.fn(pressed: false, at: 1.1); #expect(r) }
    }

    @Test func combinationsAndLongPressesAreNotTaps() {
        var f = FnTap()
        _ = f.fn(pressed: true, at: 0)
        f.otherKey()  // Fn+F1
        do { let r = f.fn(pressed: false, at: 0.1); #expect(!r) }
        _ = f.fn(pressed: true, at: 2)
        do { let r = f.fn(pressed: false, at: 3); #expect(!r) }  // held a second
        _ = f.fn(pressed: true, at: 5)
        do { let r = f.fn(pressed: false, at: 5.2); #expect(r) }  // the spoil did not stick
    }

    @Test func repeatedFlagsAreIgnored() {
        var f = FnTap()
        _ = f.fn(pressed: true, at: 0)
        do { let r = f.fn(pressed: true, at: 0.05); #expect(!r) }
        do { let r = f.fn(pressed: false, at: 0.1); #expect(r) }
        do { let r = f.fn(pressed: false, at: 0.2); #expect(!r) }
    }
}

@Suite struct PauseSplitterTests {
    func run(_ s: inout PauseSplitter, _ db: Double, ms: Double) -> [PauseSplitter.Decision] {
        (0..<Int(ms / 40)).map { _ in s.feed(db: db, ms: 40) }
    }

    @Test func aRequestStartsOnSpeechAndEndsAtThePause() {
        var s = PauseSplitter()
        #expect(Set(run(&s, -62, ms: 800)) == [.hold])  // room noise
        let speech = run(&s, -25, ms: 1200)
        #expect(speech.first == .hold && speech.contains(.start) && speech.last == .send)
        let pause = run(&s, -62, ms: 720)
        #expect(pause.last == .end && pause.dropLast().allSatisfy { $0 == .send })
        #expect(!s.speaking)
        #expect(Set(run(&s, -62, ms: 400)) == [.hold])  // waits for the next one
    }

    @Test func aShortPauseInsideASentenceDoesNotCut() {
        var s = PauseSplitter()
        _ = run(&s, -62, ms: 400)
        _ = run(&s, -25, ms: 600)
        #expect(!run(&s, -62, ms: 400).contains(.end))
        #expect(!run(&s, -25, ms: 600).contains(.end))
        #expect(s.speaking)
    }

    @Test func aClickIsNotARequest() {
        var s = PauseSplitter()
        _ = run(&s, -62, ms: 400)
        #expect(Set(run(&s, -20, ms: 80)) == [.hold])
        #expect(Set(run(&s, -62, ms: 400)) == [.hold])
    }

    @Test func longTalkIsCutBeforeTheBrainsCap() {
        var s = PauseSplitter()
        s.maxMs = 2000
        _ = run(&s, -62, ms: 400)
        #expect(run(&s, -25, ms: 2400).contains(.end))
    }

    @Test func stoppingMidRequestSaysSo() {
        var s = PauseSplitter()
        _ = run(&s, -62, ms: 400)
        _ = run(&s, -25, ms: 400)
        let first = s.stop()
        #expect(first && !s.speaking)
        let second = s.stop()
        #expect(!second)
    }
}
