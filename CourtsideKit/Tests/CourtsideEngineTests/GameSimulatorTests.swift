import Testing
@testable import CourtsideEngine

@Suite("GameSimulator stream")
struct GameSimulatorTests {

    @Test("The stream delivers the whole script, in order")
    func deliversFullScript() async {
        let simulator = GameSimulator(seed: 11, speed: 50_000)
        var received: [GameEvent] = []
        for await event in simulator.events() {
            received.append(event)
        }
        #expect(received == simulator.script.map(\.event))
    }

    @Test("Breaking out of consumption tears the stream down promptly")
    func cancellationStopsProducer() async {
        let simulator = GameSimulator(seed: 11, speed: 200)
        let clock = ContinuousClock()
        let start = clock.now

        var received = 0
        for await _ in simulator.events() {
            received += 1
            if received == 3 { break }
        }

        #expect(received == 3)
        // The producer sleeps between events; if `onTermination` failed to
        // cancel it, this test would only end after the full game played out.
        #expect(clock.now - start < .seconds(5))
    }

    @Test("Two simulators with the same seed stream identical games")
    func reproducible() {
        let a = GameSimulator(seed: 2026)
        let b = GameSimulator(seed: 2026)
        #expect(a.script == b.script)
    }
}
