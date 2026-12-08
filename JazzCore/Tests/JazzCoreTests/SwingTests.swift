import Testing
@testable import JazzCore

struct SwingTests {
    private func fraction(_ index: Int, _ ratio: Double, count: Int = 16) -> Double {
        advanceFraction(index: index, count: count, ratio: ratio)
    }

    private func close(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-9 }

    @Test(arguments: [(1.0, 0.5), (2.0, 2.0 / 3), (3.0, 0.75)])
    func downbeatShare(ratio: Double, share: Double) {
        #expect(close(fraction(0, ratio), share))
        #expect(close(fraction(1, ratio), 1 - share))
    }

    @Test(arguments: Feel.all)
    func everyPairFillsOneBeat(feel: Feel) {
        for pair in 0..<8 {
            #expect(close(fraction(pair * 2, feel.ratio) + fraction(pair * 2 + 1, feel.ratio), 1))
        }
        #expect(close(fraction(0, feel.ratio) / fraction(1, feel.ratio), feel.ratio))
    }

    @Test func loneFinalDownbeatTakesWholeBeat() {
        #expect(close(fraction(14, 2, count: 15), 1))
        #expect(close((0..<15).reduce(0) { $0 + fraction($1, 2, count: 15) }, 8))
    }

    @Test func velocities() {
        #expect(noteVelocity(index: 0, ratio: 1, accent: 60, downbeat: 30) == baseVelocity)
        #expect(noteVelocity(index: 1, ratio: 1, accent: 60, downbeat: 30) == baseVelocity)
        #expect(noteVelocity(index: 0, ratio: 2, accent: 20, downbeat: 100) == 100)
        #expect(noteVelocity(index: 1, ratio: 2, accent: 20, downbeat: 100) == 120)
        #expect(noteVelocity(index: 1, ratio: 2, accent: 60, downbeat: 120) == 127)
    }
}
