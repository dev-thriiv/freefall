import Testing
@testable import FreefallCore

@Suite struct WindowPickTests {
    let open: [WindowPick.Window] = [
        .init(app: "Google Chrome", title: "Inbox - Gmail"),
        .init(app: "Google Chrome", title: "Freefall pull request"),
        .init(app: "Google Chrome", title: "Weather Cape Town"),
        .init(app: "Google Chrome", title: "Flights to Lisbon"),
        .init(app: "Notes", title: "Shopping"),
    ]

    @Test func titleWordsPickThatWindowEvenAtTheBack() {
        #expect(WindowPick.choose("Flights to Lisbon", in: open, frontApp: "Notes") == 3)
        #expect(WindowPick.choose("lisbon", in: open, frontApp: nil) == 3)
        #expect(WindowPick.choose("Chrome Lisbon", in: open, frontApp: nil) == 3)
        #expect(WindowPick.choose("shopping", in: open, frontApp: nil) == 4)
    }

    @Test func aWholeTitleBeatsALongerOneStartingTheSame() {
        let docs: [WindowPick.Window] = [.init(app: "TextEdit", title: "Untitled 3"), .init(app: "TextEdit", title: "Untitled 2"),
                                         .init(app: "TextEdit", title: "Untitled")]
        #expect(WindowPick.choose("Untitled", in: docs, frontApp: nil) == 2)
        #expect(WindowPick.choose("untitled 2", in: docs, frontApp: nil) == 1)
    }

    @Test func theAppNameAloneStepsToItsNextWindow() {
        // Chrome not in front: its front window.
        #expect(WindowPick.choose("Chrome", in: open, frontApp: "Notes") == 0)
        // Chrome in front: its back window.
        #expect(WindowPick.choose("Google Chrome", in: open, frontApp: "Google Chrome") == 3)
    }

    @Test func repeatingTheAppNameVisitsEveryWindow() {
        // Each raise moves the picked window to the front of its app.
        var order = Array(open.prefix(4))
        var seen: [String] = []
        for _ in 0..<4 {
            let i = WindowPick.choose("Chrome", in: order, frontApp: "Google Chrome")!
            seen.append(order[i].title)
            order.insert(order.remove(at: i), at: 0)
        }
        #expect(Set(seen).count == 4)
        #expect(seen.first == "Flights to Lisbon")  // the one at the end comes first
    }

    @Test func notFoundOnlyShowsTitlesOfTheNamedApp() {
        let chrome = WindowPick.notFound("Chrome Paris", in: open)
        #expect(chrome.contains("Inbox") && !chrome.contains("Shopping"))
        let none = WindowPick.notFound("Paris", in: open)
        #expect(none == "no app by that name has a window; apps with windows: Google Chrome, Notes")
    }

    @Test func nothingMatchingIsNil() {
        #expect(WindowPick.choose("Spotify", in: open, frontApp: nil) == nil)
        #expect(WindowPick.choose("   ", in: open, frontApp: nil) == nil)
    }

    @Test func theListIsShortAndTrimmed() {
        let s = WindowPick.list(open, limit: 2, titleChars: 8)
        #expect(s == "Google Chrome \"Inbox - …\"; Google Chrome \"Freefall…\"; and 3 more")
    }
}

@Suite struct WindowCommandTests {
    @Test func parses() throws {
        #expect(CommandParser.parse("window \"Flights to Lisbon\"")?.command == .window(query: "Flights to Lisbon"))
        #expect(CommandParser.parse("window \"\"")?.command == nil)
        #expect(CommandParser.parse("Window shopping is fun") == nil)  // prose
        let c = Command.window(query: "Chrome")
        #expect(c.verb == "window" && c.isMutating && c.point == nil)
        var held = HeldState()
        #expect(try EventPlanner.plan(c, mapping: nil, held: &held).isEmpty)  // no input events
    }
}
