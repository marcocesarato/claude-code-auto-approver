import Foundation

/// The woodpecker's comings and goings on the Status page: it flies in from `arrived`, pecks
/// until `leaving`, then flies out and is gone. `phase(at:)` says which, at which frame.
public struct Flight: Equatable, Sendable {
    /// The GIFs' frame rate, and the frames the flight in and the flight out take.
    public static let rate = 25.0, arrivalFrames = 30, departureFrames = 22
    public static let arrival = Double(arrivalFrames) / rate, departure = Double(departureFrames) / rate

    public enum Phase: Equatable, Sendable {
        /// Not on the page: before it arrives, or after it left.
        case gone
        /// On its way in or out, at this frame of the flight.
        case arriving(Int), leaving(Int)
        /// In place, at this frame of its pecking loop, counted from when it landed.
        case pecking(Int)
    }

    public var arrived: Date
    public var leaving: Date?

    public init(arrived: Date, leaving: Date? = nil) {
        self.arrived = arrived
        self.leaving = leaving
    }

    public func phase(at now: Date) -> Phase {
        if let leaving, now >= leaving {
            let frame = Int(now.timeIntervalSince(leaving) * Self.rate)
            return frame < Self.departureFrames ? .leaving(frame) : .gone
        }
        let flown = now.timeIntervalSince(arrived)
        if flown < 0 { return .gone }
        let frame = Int(flown * Self.rate)
        return frame < Self.arrivalFrames ? .arriving(frame) : .pecking(frame - Self.arrivalFrames)
    }
}
