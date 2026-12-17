import Foundation

/// Hands-free listening: cuts the microphone stream into requests at the
/// pauses between them, so each one starts as soon as it is said instead of
/// when a key is let go. Fed one PCM chunk level at a time.
///
/// Speech must last `startMs` (a cough or a click is not a request); a request
/// ends after `pauseMs` of quiet, or at `maxMs` so the brain's length cap is
/// never hit. The noise floor adapts like the brain's VAD (audio/vad.py):
/// it falls at once to a quieter chunk and rises slowly. Pure, so tested.
public struct PauseSplitter: Equatable, Sendable {
    public enum Decision: Equatable, Sendable {
        /// Not speech yet: keep the chunk as lead-in, send nothing.
        case hold
        /// Speech just started: send the lead-in, then this chunk.
        case start
        /// Inside a request: send the chunk.
        case send
        /// Send the chunk, then end the request (input.audio.end).
        case end
    }

    public var startMs = 160.0
    public var pauseMs = 700.0
    public var maxMs = 60_000.0
    public private(set) var speaking = false
    private(set) var floor = -60.0
    private var speechRun = 0.0
    private var quietRun = 0.0
    private var length = 0.0

    public init() {}

    public static func dbfs(_ samples: [Int16]) -> Double {
        guard !samples.isEmpty else { return -120 }
        var sum = 0.0
        for v in samples { let f = Double(v) / 32768; sum += f * f }
        let rms = (sum / Double(samples.count)).squareRoot()
        return rms > 0 ? 20 * log10(rms) : -120
    }

    public mutating func feed(db: Double, ms: Double) -> Decision {
        if db < floor { floor = db } else { floor = min(floor + 0.5 * ms / 1000, db) }
        let speech = db > max(floor + 12, -45)
        let quiet = db < max(floor + 6, -50)
        if !speaking {
            speechRun = speech ? speechRun + ms : 0
            guard speechRun >= startMs else { return .hold }
            speaking = true
            quietRun = 0
            length = speechRun
            return .start
        }
        length += ms
        quietRun = quiet ? quietRun + ms : 0
        guard quietRun >= pauseMs || length >= maxMs else { return .send }
        speaking = false
        speechRun = 0
        return .end
    }

    /// Listening turned off: true when a request was being said (send its end).
    public mutating func stop() -> Bool {
        defer { speaking = false; speechRun = 0 }
        return speaking
    }
}
