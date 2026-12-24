import XCTest
@testable import StatusRules

final class ThresholdsTests: XCTestCase {
    func testBoundariesBelongToTheWorseSide() {
        let t = Thresholds(watchAt: 70, urgentAt: 90)
        XCTAssertEqual(t.level(for: 69.999), .calm)
        XCTAssertEqual(t.level(for: 70), .watch)
        XCTAssertEqual(t.level(for: 89.999), .watch)
        XCTAssertEqual(t.level(for: 90), .urgent)
    }

    func testValuesBeyondTheScaleStillJudge() {
        let t = Thresholds.processor
        XCTAssertEqual(t.level(for: 250), .urgent)
        XCTAssertEqual(t.level(for: -5), .calm)
        XCTAssertEqual(t.level(for: .infinity), .urgent)
        XCTAssertEqual(t.level(for: -.infinity), .calm)
    }

    func testNaNIsCalmNotACrash() {
        XCTAssertEqual(Thresholds.memory.level(for: .nan), .watch)
        XCTAssertEqual(Thresholds(watchAt: 20, urgentAt: 10, lowerIsWorse: true).level(for: .nan), .watch)
    }

    func testLowerIsWorse() {
        let t = Thresholds(watchAt: 20, urgentAt: 10, lowerIsWorse: true)
        XCTAssertEqual(t.level(for: 21), .calm)
        XCTAssertEqual(t.level(for: 20), .watch)
        XCTAssertEqual(t.level(for: 11), .watch)
        XCTAssertEqual(t.level(for: 10), .urgent)
        XCTAssertEqual(t.level(for: 0), .urgent)
    }

    func testWrongOrderIsRepaired() {
        // 급할 때(50)가 살펴볼 때(80)보다 덜 나쁜 쪽에 있으면 80에 맞춘다
        let t = Thresholds(watchAt: 80, urgentAt: 50)
        XCTAssertEqual(t.urgentAt, 80)
        XCTAssertEqual(t.level(for: 79), .calm)
        XCTAssertEqual(t.level(for: 80), .urgent)
        let low = Thresholds(watchAt: 10, urgentAt: 30, lowerIsWorse: true)
        XCTAssertEqual(low.urgentAt, 10)
    }

    func testLevelsAreOrdered() {
        XCTAssertTrue(StatusLevel.calm < .watch)
        XCTAssertTrue(StatusLevel.watch < .urgent)
        XCTAssertEqual([StatusLevel.watch, .urgent, .calm].max(), .urgent)
    }

    func testPresetsAreSane() {
        for t in [Thresholds.processor, .memory, .temperature, .diskFilled] {
            XCTAssertLessThan(t.watchAt, t.urgentAt)
        }
    }
}

final class FractionTests: XCTestCase {
    func testFractionClamps() {
        XCTAssertEqual(StatusMath.fraction(0), 0)
        XCTAssertEqual(StatusMath.fraction(36), 0.36, accuracy: 1e-12)
        XCTAssertEqual(StatusMath.fraction(100), 1)
        XCTAssertEqual(StatusMath.fraction(180), 1)
        XCTAssertEqual(StatusMath.fraction(-20), 0)
        XCTAssertEqual(StatusMath.fraction(.nan), 0)
        XCTAssertEqual(StatusMath.fraction(.infinity), 1)
    }

    func testFractionWithOtherMaximum() {
        XCTAssertEqual(StatusMath.fraction(8, of: 32), 0.25, accuracy: 1e-12)
        XCTAssertEqual(StatusMath.fraction(8, of: 0), 0)
        XCTAssertEqual(StatusMath.fraction(8, of: -4), 0)
    }

    func testDriveFilled() {
        XCTAssertEqual(DriveReading(name: "C", freeGB: 25, totalGB: 100).filledFraction, 0.75, accuracy: 1e-12)
        XCTAssertEqual(DriveReading(name: "C", freeGB: 0, totalGB: 100).filledFraction, 1)
        XCTAssertEqual(DriveReading(name: "C", freeGB: 150, totalGB: 100).filledFraction, 0)   // 남은 양이 전체보다 큼
        XCTAssertEqual(DriveReading(name: "C", freeGB: -5, totalGB: 100).filledFraction, 1)
        XCTAssertEqual(DriveReading(name: "C", freeGB: 10, totalGB: 0).filledFraction, 0)      // 크기를 모름
        XCTAssertEqual(DriveReading(name: "C", freeGB: .nan, totalGB: 100).filledFraction, 0)
    }

    func testDriveLevelBoundaries() {
        // 85% 차면 살펴볼 때, 95% 차면 급할 때
        XCTAssertEqual(DriveReading(name: "C", freeGB: 16, totalGB: 100).level(), .calm)
        XCTAssertEqual(DriveReading(name: "C", freeGB: 15, totalGB: 100).level(), .watch)
        XCTAssertEqual(DriveReading(name: "C", freeGB: 6, totalGB: 100).level(), .watch)
        XCTAssertEqual(DriveReading(name: "C", freeGB: 5, totalGB: 100).level(), .urgent)
    }
}
