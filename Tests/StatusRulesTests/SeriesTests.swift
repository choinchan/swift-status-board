import XCTest
@testable import StatusRules

final class SeriesTests: XCTestCase {
    private func p(_ minute: Int, _ value: Double) -> SeriesPoint { SeriesPoint(minute: minute, value: value) }

    func testEmptySeries() {
        XCTAssertEqual(StatusMath.span(of: [], window: .hour), 60)
        XCTAssertEqual(StatusMath.span(of: [], window: .day), 1440)
        XCTAssertEqual(StatusMath.plot([], window: .hour), [])
        XCTAssertNil(StatusMath.latest([]))
    }

    func testSinglePointSitsAtTheRightEdge() {
        let points = StatusMath.plot([p(1000, 40)], window: .hour)
        XCTAssertEqual(points, [PlotPoint(x: 1, y: 0.4)])
        XCTAssertEqual(StatusMath.span(of: [p(1000, 40)], window: .hour), StatusMath.minimumSpan)
    }

    func testFewPointsSpreadOverTheirOwnLength() {
        // 10분 치만 있으면 한 시간으로 펴지 않고 10분을 가로 폭 전체로 쓴다
        let marks = [p(100, 10), p(105, 20), p(110, 30)]
        XCTAssertEqual(StatusMath.span(of: marks, window: .hour), 10)
        let plot = StatusMath.plot(marks, window: .hour)
        XCTAssertEqual(plot.map(\.x), [0, 0.5, 1])
        XCTAssertEqual(plot.map(\.y), [0.1, 0.2, 0.3])
    }

    func testSpanNeverExceedsTheWindow() {
        let marks = [p(0, 1), p(5000, 2)]
        XCTAssertEqual(StatusMath.span(of: marks, window: .hour), 60)
        XCTAssertEqual(StatusMath.span(of: marks, window: .day), 1440)
    }

    func testOldPointsOutsideTheWindowAreDropped() {
        let marks = [p(0, 10), p(100, 20), p(120, 30)]
        let plot = StatusMath.plot(marks, span: 60)
        XCTAssertEqual(plot.count, 2)           // 분 0은 120분 전이라 빠진다
        XCTAssertEqual(plot.last, PlotPoint(x: 1, y: 0.3))
        XCTAssertEqual(plot.first?.x ?? -1, 1 - 20.0 / 60, accuracy: 1e-12)
    }

    func testShuffledInputGivesTheSamePlot() {
        let ordered = [p(100, 10), p(101, 20), p(102, 30), p(103, 40)]
        let shuffled = [p(102, 30), p(100, 10), p(103, 40), p(101, 20)]
        XCTAssertEqual(StatusMath.plot(shuffled, window: .hour), StatusMath.plot(ordered, window: .hour))
        XCTAssertEqual(StatusMath.latest(shuffled), p(103, 40))
    }

    func testPlotXIsAlwaysWithinZeroAndOne() {
        let marks = (0..<500).map { p(($0 * 37) % 400, Double($0 % 120)) }
        for point in StatusMath.plot(marks, window: .day) {
            XCTAssertGreaterThanOrEqual(point.x, 0)
            XCTAssertLessThanOrEqual(point.x, 1)
            XCTAssertGreaterThanOrEqual(point.y, 0)
            XCTAssertLessThanOrEqual(point.y, 1)
        }
    }

    func testValuesOverOneHundredPercentAreClamped() {
        let plot = StatusMath.plot([p(1, 130), p(2, -4)], window: .hour)
        XCTAssertEqual(plot.map(\.y), [1, 0])
    }

    func testNaNPointsAreSkipped() {
        let plot = StatusMath.plot([p(1, 10), p(2, .nan), p(3, 30)], window: .hour)
        XCTAssertEqual(plot.count, 2)
    }

    func testSameMinuteKeepsBothPointsInArrivalOrder() {
        let plot = StatusMath.plot([p(5, 10), p(5, 20), p(9, 30)], span: 10)
        XCTAssertEqual(plot.map(\.y), [0.1, 0.2, 0.3])
    }

    func testLinesDrawnTogetherShareTheRightEdge() {
        // 메모리는 100분에 끊기고 CPU만 120분까지 왔다. 메모리 줄이 오른쪽 끝까지 가면 안 된다
        let memory = [p(80, 50), p(100, 50)], processor = [p(80, 10), p(120, 10)]
        let end = StatusMath.latest(memory + processor)?.minute
        XCTAssertEqual(StatusMath.plot(memory, span: 40, endingAt: end).map(\.x), [0, 0.5])
        XCTAssertEqual(StatusMath.plot(processor, span: 40, endingAt: end).map(\.x), [0, 1])
    }

    func testPointsAfterTheGivenEndAreDropped() {
        XCTAssertEqual(StatusMath.plot([p(10, 10), p(20, 20)], span: 10, endingAt: 15).map(\.x), [0.5])
    }

    func testSpanZeroOrNegativeGivesNothing() {
        XCTAssertEqual(StatusMath.plot([p(1, 1)], span: 0), [])
        XCTAssertEqual(StatusMath.plot([p(1, 1)], span: -3), [])
    }

    func testExtremeMinutesDoNotOverflow() {
        let plot = StatusMath.plot([p(Int.min, 10), p(Int.max, 20)], window: .hour)
        XCTAssertEqual(plot.count, 1)
        XCTAssertEqual(StatusMath.span(of: [p(Int.min, 1), p(Int.max, 1)], window: .day), 1440)
    }
}

final class StaleTests: XCTestCase {
    func testBoundaryIsExclusive() {
        XCTAssertFalse(StatusMath.isStale(ageSeconds: 180))
        XCTAssertTrue(StatusMath.isStale(ageSeconds: 181))
        XCTAssertFalse(StatusMath.isStale(ageSeconds: 0))
    }

    func testUnknownAgeIsNotStale() {
        XCTAssertFalse(StatusMath.isStale(ageSeconds: nil))
    }

    func testNegativeAgeIsFresh() {
        XCTAssertFalse(StatusMath.isStale(ageSeconds: -50))
    }

    func testCustomLimit() {
        XCTAssertTrue(StatusMath.isStale(ageSeconds: 61, after: 60))
        XCTAssertFalse(StatusMath.isStale(ageSeconds: 600, after: 3600))
    }

    func testStatusReportsStale() {
        XCTAssertFalse(ServerStatus.sample.isStale())
        XCTAssertTrue(ServerStatus.sampleStale.isStale())
    }
}
