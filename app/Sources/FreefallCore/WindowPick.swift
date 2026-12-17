import Foundation

/// `window "words"`: which open window the words mean. Pure, so the rules are
/// tested without touching real windows.
///
/// - A window whose whole title is the words wins.
/// - Words found in a window's title (with or without the app name) pick that
///   window, the frontmost such one first.
/// - Words that only name an app ("Chrome") bring its front window forward
///   when the app is behind; when it is in front, its back window. The raised
///   window moves to the front, so repeating it walks back through them all
///   (with four: the 4th, then the 3rd, the 2nd, the 1st).
public enum WindowPick {
    public struct Window: Equatable, Sendable {
        public var app: String
        public var title: String
        public init(app: String, title: String) {
            self.app = app
            self.title = title
        }
        /// "Google Chrome: Inbox", or the app alone for an untitled window.
        public var label: String { title.isEmpty ? app : "\(app): \(title)" }
    }

    static func words(_ s: String) -> [String] {
        s.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    /// Index into `windows` (each app's windows front to back, apps in any
    /// order), or nil when nothing matches. `frontApp` is the app in front.
    public static func choose(_ query: String, in windows: [Window], frontApp: String?) -> Int? {
        let q = words(query)
        guard !q.isEmpty else { return nil }
        func has(_ hay: [String], _ w: String) -> Bool { hay.contains { $0.hasPrefix(w) } }
        let matches = windows.indices.filter { i in
            let hay = words(windows[i].app) + words(windows[i].title)
            return q.allSatisfy { has(hay, $0) }
        }
        guard !matches.isEmpty else { return nil }
        // A title written out in full wins ("Untitled", not "Untitled 3").
        if let exact = matches.first(where: { words(windows[$0].title) == q }) { return exact }
        // Some words are only in titles: the best title match, front first.
        let titled = matches.filter { i in q.contains { has(words(windows[i].title), $0) && !has(words(windows[i].app), $0) } }
        if let first = titled.first { return first }
        // Only the app was named: the next window of that app.
        let app = windows[matches[0]].app
        let own = matches.filter { windows[$0].app == app }
        if own.count > 1, frontApp?.lowercased() == app.lowercased() { return own.last }
        return own[0]
    }

    /// What a model that named no open window is told. Titles can be private
    /// (mail subjects, document names), so only the windows of apps the words
    /// name are listed; words naming no app get the open apps' names only.
    public static func notFound(_ query: String, in windows: [Window]) -> String {
        let q = words(query)
        let named = windows.filter { w in q.contains { word in words(w.app).contains { $0.hasPrefix(word) } } }
        if !named.isEmpty { return "open windows: " + list(named) }
        var apps: [String] = []
        for w in windows where !apps.contains(w.app) { apps.append(w.app) }
        return "no app by that name has a window; apps with windows: " + apps.prefix(12).joined(separator: ", ")
    }

    /// The open windows: at most `limit`, titles shortened.
    public static func list(_ windows: [Window], limit: Int = 12, titleChars: Int = 60) -> String {
        let shown = windows.prefix(limit).map { w -> String in
            let t = w.title.count > titleChars ? String(w.title.prefix(titleChars)) + "…" : w.title
            return t.isEmpty ? w.app : "\(w.app) \"\(t)\""
        }
        let more = windows.count > limit ? "; and \(windows.count - limit) more" : ""
        return shown.joined(separator: "; ") + more
    }
}
