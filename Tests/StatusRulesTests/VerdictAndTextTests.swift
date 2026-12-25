import XCTest
@testable import StatusRules

final class VerdictTests: XCTestCase {
    private func meter(_ name: String, _ value: Double, _ t: Thresholds) -> MeterReading {
        .percent(name: name, value: value, thresholds: t)
    }

    func testNoMetersIsCalm() {
        let verdict = StatusVerdict.make(meters: [])
        XCTAssertEqual(verdict.level, .calm)
        XCTAssertEqual(verdict.head, StatusWords.korean.calmHead)
        XCTAssertEqual(verdict.why, "")
        XCTAssertFalse(verdict.isStale)
    }

    func testWorstLevelWins() {
        let verdict = StatusVerdict.make(meters: [meter("CPU", 20, .processor), meter("메모리", 86, .memory), meter("그래픽", 99, .temperature)])
        XCTAssertEqual(verdict.level, .urgent)
        XCTAssertEqual(verdict.head, StatusWords.korean.urgentHead)
    }

    func testWhyListsOnlyTheNotCalmWorstFirst() {
        let verdict = StatusVerdict.make(meters: [meter("CPU", 72, .processor), meter("여유", 10, .processor), meter("메모리", 95, .memory)])
        XCTAssertEqual(verdict.why, "메모리 95%, CPU 72%")
    }

    func testTiesKeepGivenOrder() {
        let verdict = StatusVerdict.make(meters: [meter("가", 75, .processor), meter("나", 80, .processor)])
        XCTAssertEqual(verdict.why, "가 75%, 나 80%")
    }

    func testStaleOverridesEverything() {
        let verdict = StatusVerdict.make(meters: [meter("CPU", 99, .processor)], staleAgeSeconds: 600)
        XCTAssertTrue(verdict.isStale)
        XCTAssertEqual(verdict.head, StatusWords.korean.staleHead)
        XCTAssertEqual(verdict.why, "10분 전 소식이 마지막이에요. 꺼졌거나 연결이 끊긴 것 같아요.")
    }

    func testJustUnderTheStaleLimitIsNotStale() {
        let verdict = StatusVerdict.make(meters: [], staleAgeSeconds: 180)
        XCTAssertFalse(verdict.isStale)
    }

    func testEnglishWords() {
        let verdict = StatusVerdict.make(meters: [meter("CPU", 95, .processor)], words: .english)
        XCTAssertEqual(verdict.head, "Needs attention")
        XCTAssertEqual(StatusVerdict.make(meters: [], staleAgeSeconds: 7200, words: .english).why, "The last report was 2 h ago. It may be off or disconnected.")
    }

    func testServerSamples() {
        XCTAssertEqual(ServerStatus.sample.verdict().level, .calm)
        let busy = ServerStatus.sampleBusy.verdict()
        XCTAssertEqual(busy.level, .urgent)
        XCTAssertTrue(busy.why.contains("C 12GB 남음"))
        XCTAssertTrue(busy.why.contains("CPU 93%"))
        XCTAssertTrue(ServerStatus.sampleStale.verdict().isStale)
    }

    func testSampleSeriesAreFilled() {
        XCTAssertEqual(ServerStatus.sample.hour.count, 60)
        XCTAssertEqual(ServerStatus.sample.day.count, 288)
        XCTAssertEqual(StatusMath.plot(ServerStatus.sample.processorSeries.hour, window: .hour).count, 60)
        XCTAssertEqual(StatusMath.plot(ServerStatus.sample.memorySeries.day, window: .day).count, 288)
    }
}

final class TextTests: XCTestCase {
    func testPercent() {
        XCTAssertEqual(StatusText.percent(0), "0%")
        XCTAssertEqual(StatusText.percent(0.4), "1% 아래")
        XCTAssertEqual(StatusText.percent(1), "1%")
        XCTAssertEqual(StatusText.percent(36.4), "36%")
        XCTAssertEqual(StatusText.percent(36.5), "37%")
        XCTAssertEqual(StatusText.percent(250), "250%")
        XCTAssertEqual(StatusText.percent(.nan), "—")
        XCTAssertEqual(StatusText.percent(.infinity), "—")
    }

    func testSize() {
        XCTAssertEqual(StatusText.size(8), "8GB")
        XCTAssertEqual(StatusText.size(769.4), "769GB")
        XCTAssertEqual(StatusText.size(999), "999GB")
        XCTAssertEqual(StatusText.size(1843.2), "1.8TB")
        XCTAssertEqual(StatusText.size(.nan), "—")
    }

    func testAgoBoundaries() {
        XCTAssertEqual(StatusText.ago(-10), "방금")
        XCTAssertEqual(StatusText.ago(59), "방금")
        XCTAssertEqual(StatusText.ago(60), "1분 전")
        XCTAssertEqual(StatusText.ago(5399), "90분 전")
        XCTAssertEqual(StatusText.ago(5400), "2시간 전")
        XCTAssertEqual(StatusText.ago(172_799), "48시간 전")
        XCTAssertEqual(StatusText.ago(172_800), "2일 전")
    }

    func testUptime() {
        XCTAssertEqual(StatusText.uptime(0.2), "1시간")
        XCTAssertEqual(StatusText.uptime(5.4), "5시간")
        XCTAssertEqual(StatusText.uptime(47.9), "48시간")
        XCTAssertEqual(StatusText.uptime(48), "2일")
        XCTAssertEqual(StatusText.uptime(130), "5일")
        XCTAssertEqual(StatusText.uptime(.nan), "—")
    }

    func testFromSpan() {
        XCTAssertEqual(StatusText.from(span: 5), "5분 전")
        XCTAssertEqual(StatusText.from(span: 58), "58분 전")
        XCTAssertEqual(StatusText.from(span: 60), "1시간 전")
        XCTAssertEqual(StatusText.from(span: 1379), "23시간 전")
        XCTAssertEqual(StatusText.from(span: 1440), "하루 전")
    }
}

final class SpokenTests: XCTestCase {
    func testCalmMeterIsPlain() {
        let meter = MeterReading.percent(name: "CPU", value: 36, thresholds: .processor)
        XCTAssertEqual(meter.spoken(), "CPU 36%")
    }

    func testNotCalmMetersSayTheLevel() {
        XCTAssertEqual(MeterReading.percent(name: "메모리", value: 88, thresholds: .memory).spoken(), "메모리 88%, 살펴볼 때")
        XCTAssertEqual(MeterReading.percent(name: "메모리", value: 97, thresholds: .memory).spoken(), "메모리 97%, 급함")
        XCTAssertEqual(MeterReading.percent(name: "Memory", value: 97, thresholds: .memory).spoken(words: .english), "Memory 97%, urgent")
    }

    func testTagIsSpokenBetweenNameAndValue() {
        let meter = MeterReading(name: "작업", valueText: "12%", fraction: 0.12, level: .calm, tag: "자동")
        XCTAssertEqual(meter.spoken(), "작업 자동 12%")
    }

    func testDriveSummaries() {
        XCTAssertEqual(DriveReading(name: "D", freeGB: 300, totalGB: 500).summary(), "300GB 남음")
        XCTAssertEqual(DriveReading(name: "D", freeGB: 20, totalGB: 500).summary(), "거의 참 · 20GB 남음")
        XCTAssertEqual(DriveReading(name: "D", freeGB: 60, totalGB: 500).summary(), "좁아짐 · 60GB 남음")
        XCTAssertEqual(DriveReading(name: "C", freeGB: 12, totalGB: 476).spoken(), "C, 476GB, 거의 참 · 12GB 남음")
        XCTAssertEqual(DriveReading(name: "D", freeGB: 300, totalGB: 500).summary(words: .english), "300GB free")
    }

    func testMemoryMeterShowsUsedOverTotal() {
        XCTAssertEqual(ServerStatus.sample.memoryMeter().valueText, "20/32GB")
        var noTotal = ServerStatus.sample
        noTotal.memoryTotalGB = 0
        XCTAssertEqual(noTotal.memoryMeter().valueText, "63%")
    }

    func testGraphicsMeterUsesTemperatureForLevel() {
        let hot = ServerStatus.sampleBusy.graphicsMeter()
        XCTAssertEqual(hot?.level, .urgent)
        XCTAssertEqual(hot?.valueText, "97% · 86도")
        XCTAssertNil(ServerStatus.sampleStale.graphicsMeter())
    }
}

/// 모르는 값을 "괜찮다"나 "방금"으로 말하지 않는지
final class UnknownTests: XCTestCase {
    func testUnreadableValueIsNeverAllClear() {
        let verdict = ServerStatus(processorPercent: 10, memoryPercent: .nan).verdict()
        XCTAssertEqual(verdict.level, .watch)
        XCTAssertEqual(verdict.why, "메모리 —")
    }

    func testUnreadableDriveSaysSo() {
        for drive in [DriveReading(name: "X", freeGB: 5, totalGB: 0), DriveReading(name: "X", freeGB: .nan, totalGB: 100),
                      DriveReading(name: "X", freeGB: 5, totalGB: .nan)] {
            XCTAssertEqual(drive.level(), .watch)
            XCTAssertEqual(drive.summary(), "값을 못 읽음")
            XCTAssertEqual(ServerStatus(processorPercent: 1, memoryPercent: 1, drives: [drive]).verdict().why, "X 값을 못 읽음")
        }
        XCTAssertEqual(DriveReading(name: "X", freeGB: 5, totalGB: 0).summary(words: .english), "no reading")
    }

    func testInfiniteTemperatureIsUrgentButNotPrintedAsANumber() {
        let meter = ServerStatus(processorPercent: 1, memoryPercent: 1, graphics: GraphicsReading(usePercent: 5, temperatureC: .infinity)).graphicsMeter()
        XCTAssertEqual(meter?.valueText, "5% · —")
        XCTAssertEqual(meter?.level, .urgent)
    }

    func testMemoryFallsBackToPercentWhenUsedIsUnreadable() {
        XCTAssertEqual(ServerStatus(processorPercent: 1, memoryPercent: 40, memoryUsedGB: .nan, memoryTotalGB: 32).memoryMeter().valueText, "40%")
    }

    func testFooterDoesNotInventTimes() {
        XCTAssertEqual(ServerStatus.sample.footer(), "켠 지 5일 · 방금 소식")
        XCTAssertEqual(ServerStatus(processorPercent: 1, memoryPercent: 1).footer(), "소식 시각 모름")
        XCTAssertEqual(ServerStatus(processorPercent: 1, memoryPercent: 1, uptimeHours: .nan, ageSeconds: 600).footer(), "10분 전 소식")
        XCTAssertEqual(ServerStatus(processorPercent: 1, memoryPercent: 1, uptimeHours: 5).footer(words: .english), "Up 5 h · report time unknown")
    }

    func testUnreadGraphicsUseIsNotCalledCalm() {
        let status = ServerStatus(processorPercent: 1, memoryPercent: 1, graphics: GraphicsReading(usePercent: .nan, temperatureC: 50))
        XCTAssertEqual(status.verdict().level, .watch)
    }
}
