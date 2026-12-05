import Foundation
import Testing
@testable import AutoApproverCore

@Suite struct FlightTests {
    static let start = Date(timeIntervalSinceReferenceDate: 1_000)

    /// The phase a frame and a hair after `start`, so a frame's own boundary never rounds down.
    static func phase(_ flight: Flight, atFrame frame: Int) -> Flight.Phase {
        flight.phase(at: start.addingTimeInterval((Double(frame) + 0.01) / Flight.rate))
    }

    @Test func isAwayUntilItsArrivalStarts() {
        #expect(Flight(arrived: Self.start).phase(at: Self.start.addingTimeInterval(-0.1)) == .gone)
    }

    @Test func fliesInThenPecksFromTheLoopsFirstFrame() {
        let flight = Flight(arrived: Self.start)
        #expect(Self.phase(flight, atFrame: 0) == .arriving(0))
        #expect(Self.phase(flight, atFrame: Flight.arrivalFrames - 1) == .arriving(Flight.arrivalFrames - 1))
        #expect(Self.phase(flight, atFrame: Flight.arrivalFrames) == .pecking(0))
        #expect(Self.phase(flight, atFrame: Flight.arrivalFrames + 50) == .pecking(50))
    }

    @Test func fliesOutWhenLeavingAndIsThenGone() {
        var flight = Flight(arrived: Self.start)
        flight.leaving = Self.start.addingTimeInterval(100 / Flight.rate)
        #expect(Self.phase(flight, atFrame: 99) == .pecking(99 - Flight.arrivalFrames))
        #expect(Self.phase(flight, atFrame: 100) == .leaving(0))
        #expect(Self.phase(flight, atFrame: 100 + Flight.departureFrames - 1) == .leaving(Flight.departureFrames - 1))
        #expect(Self.phase(flight, atFrame: 100 + Flight.departureFrames) == .gone)
    }

    @Test func leavesFromHalfwayInWithoutWaitingToLand() {
        var flight = Flight(arrived: Self.start)
        flight.leaving = Self.start.addingTimeInterval(10 / Flight.rate)
        #expect(Self.phase(flight, atFrame: 10) == .leaving(0))
    }
}
