import Testing
@testable import KestrelCore

struct LinearSystemTests {
    @Test func solvesASystemThatNeedsPivoting() {
        // The first pivot is zero, so rows must be swapped.
        let x = LinearSystem.solve([[0, 2, 1], [1, 1, 1], [2, 1, 3]], [7, 6, 13])
        let expected = [1.0, 2, 3]
        #expect(x.map { zip($0, expected).allSatisfy { abs($0 - $1) < 1e-9 } } == true)
    }

    @Test func singularMatrixHasNoSolution() {
        #expect(LinearSystem.solve([[1, 2], [2, 4]], [3, 6]) == nil)
    }

    @Test func mismatchedSizesHaveNoSolution() {
        #expect(LinearSystem.solve([[1, 2], [3, 4]], [1]) == nil)
    }
}
