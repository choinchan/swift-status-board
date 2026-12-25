import Foundation

/// 분 단위로 쌓은 처리 능력·메모리 사용률(%) 한 칸
public struct StatusSample: Sendable, Equatable {
    public var minute: Int
    public var processor: Double
    public var memory: Double

    public init(minute: Int, processor: Double, memory: Double) {
        self.minute = minute
        self.processor = processor
        self.memory = memory
    }
}

public struct GraphicsReading: Sendable, Equatable {
    public var usePercent: Double
    public var temperatureC: Double

    public init(usePercent: Double, temperatureC: Double) {
        self.usePercent = usePercent
        self.temperatureC = temperatureC
    }
}

/// 서버나 PC 하나의 "지금" 모습. 값을 어디서 가져오는지는 이 패키지가 모릅니다.
/// 받아 온 값을 이 모양으로 채워 `StatusBoardView`에 주면 됩니다.
public struct ServerStatus: Sendable, Equatable {
    public var processorPercent: Double
    public var memoryPercent: Double
    public var memoryUsedGB: Double
    public var memoryTotalGB: Double
    public var graphics: GraphicsReading?
    public var drives: [DriveReading]
    /// 켠 지 몇 시간인지(모르면 nil)
    public var uptimeHours: Double?
    /// 지난 1시간(1분 간격)
    public var hour: [StatusSample]
    /// 지난 하루(5분 평균 정도)
    public var day: [StatusSample]
    /// 마지막 소식이 몇 초 전인지(모르면 nil)
    public var ageSeconds: Int?

    public init(
        processorPercent: Double,
        memoryPercent: Double,
        memoryUsedGB: Double = 0,
        memoryTotalGB: Double = 0,
        graphics: GraphicsReading? = nil,
        drives: [DriveReading] = [],
        uptimeHours: Double? = nil,
        hour: [StatusSample] = [],
        day: [StatusSample] = [],
        ageSeconds: Int? = nil
    ) {
        self.processorPercent = processorPercent
        self.memoryPercent = memoryPercent
        self.memoryUsedGB = memoryUsedGB
        self.memoryTotalGB = memoryTotalGB
        self.graphics = graphics
        self.drives = drives
        self.uptimeHours = uptimeHours
        self.hour = hour
        self.day = day
        self.ageSeconds = ageSeconds
    }

    public func isStale(after: Int = StatusMath.defaultStaleAfter) -> Bool {
        StatusMath.isStale(ageSeconds: ageSeconds, after: after)
    }

    // MARK: 측정값

    public func processorMeter(words: StatusWords = .korean) -> MeterReading {
        .percent(name: words.processorName, value: processorPercent, thresholds: .processor, words: words)
    }

    /// 값 글은 "20/32GB"처럼 쓴 양과 전체를 보여 줍니다(전체를 모르면 퍼센트).
    public func memoryMeter(words: StatusWords = .korean) -> MeterReading {
        var meter = MeterReading.percent(name: words.memoryName, value: memoryPercent, thresholds: .memory, words: words)
        if memoryTotalGB > 0, memoryTotalGB.isFinite, memoryUsedGB.isFinite {
            meter.valueText = "\(StatusText.whole(memoryUsedGB))/" + StatusText.size(memoryTotalGB, words: words)
        }
        return meter
    }

    public func graphicsMeter(words: StatusWords = .korean) -> MeterReading? {
        guard let graphics else { return nil }
        // 사용률은 높아도 나쁜 것이 아니라 온도로만 판단한다. 다만 못 읽었으면 괜찮다고 하지 않는다
        let unread: StatusLevel = graphics.usePercent.isFinite ? .calm : .watch
        return MeterReading(
            name: words.graphicsName,
            valueText: StatusText.percent(graphics.usePercent, words: words) + " · " + StatusText.temperature(graphics.temperatureC, words: words),
            fraction: StatusMath.fraction(graphics.usePercent),
            level: max(unread, Thresholds.temperature.level(for: graphics.temperatureC))
        )
    }

    /// 한 줄 판단에 들어가는 모든 측정값(처리 능력, 메모리, 그래픽, 드라이브)
    public func verdictMeters(words: StatusWords = .korean) -> [MeterReading] {
        var meters = [processorMeter(words: words), memoryMeter(words: words)]
        if let graphicsMeter = graphicsMeter(words: words) { meters.append(graphicsMeter) }
        for drive in drives {
            meters.append(MeterReading(
                name: drive.name,
                valueText: drive.leftText(words: words),
                fraction: drive.filledFraction,
                level: drive.level()
            ))
        }
        return meters
    }

    public func verdict(words: StatusWords = .korean, staleAfter: Int = StatusMath.defaultStaleAfter) -> StatusVerdict {
        .make(meters: verdictMeters(words: words), staleAgeSeconds: ageSeconds, staleAfter: staleAfter, words: words)
    }

    /// 맨 아래 한 줄: "켠 지 5일 · 방금 소식". 모르는 것은 지어내지 않습니다(켠 시간은 빼고, 소식 시각은 모른다고 씁니다).
    public func footer(words: StatusWords = .korean) -> String {
        var parts: [String] = []
        if let uptimeHours, uptimeHours.isFinite {
            parts.append(words.footerUptime.replacingOccurrences(of: "{up}", with: StatusText.uptime(uptimeHours, words: words)))
        }
        if let ageSeconds {
            parts.append(words.footerReport.replacingOccurrences(of: "{ago}", with: StatusText.ago(ageSeconds, words: words)))
        } else {
            parts.append(words.footerReportUnknown)
        }
        return parts.joined(separator: " · ")
    }

    // MARK: 선 그래프용 줄

    public var processorSeries: (hour: [SeriesPoint], day: [SeriesPoint]) {
        (hour.map { SeriesPoint(minute: $0.minute, value: $0.processor) }, day.map { SeriesPoint(minute: $0.minute, value: $0.processor) })
    }

    public var memorySeries: (hour: [SeriesPoint], day: [SeriesPoint]) {
        (hour.map { SeriesPoint(minute: $0.minute, value: $0.memory) }, day.map { SeriesPoint(minute: $0.minute, value: $0.memory) })
    }
}

// MARK: 연습 자료

extension ServerStatus {
    /// 여유 있는 때. 화면 연습·테스트·문서 그림용으로 코드에서 만든 가짜 값입니다.
    public static let sample = make(processor: 36, memory: 63, memoryUsed: 20, graphics: GraphicsReading(usePercent: 12, temperatureC: 52),
                                    drives: [DriveReading(name: "C", freeGB: 310, totalGB: 476), DriveReading(name: "D", freeGB: 1400, totalGB: 1863)], age: 8)

    /// 바쁜 때: 처리 능력·메모리·그래픽 온도가 높고 한 드라이브가 거의 참
    public static let sampleBusy = make(processor: 93, memory: 91, memoryUsed: 29, graphics: GraphicsReading(usePercent: 97, temperatureC: 86),
                                        drives: [DriveReading(name: "C", freeGB: 12, totalGB: 476), DriveReading(name: "D", freeGB: 1400, totalGB: 1863)], age: 5)

    /// 소식이 10분 전에 끊긴 때
    public static let sampleStale = make(processor: 36, memory: 63, memoryUsed: 20, graphics: nil,
                                         drives: [DriveReading(name: "C", freeGB: 310, totalGB: 476)], age: 600)

    private static func make(processor: Double, memory: Double, memoryUsed: Double, graphics: GraphicsReading?, drives: [DriveReading], age: Int) -> ServerStatus {
        let end = 29_000_000
        func wave(_ index: Int, _ base: Double, _ swing: Double, _ speed: Double) -> Double {
            min(100, max(0, base + swing * sin(Double(index) * speed)))
        }
        let hour = (0..<60).map { index in
            StatusSample(minute: end - 59 + index, processor: wave(index, processor, 14, 0.35), memory: wave(index, memory, 3, 0.1))
        }
        let day = (0..<288).map { index in
            StatusSample(minute: end - 1435 + index * 5, processor: wave(index, processor - 8, 16, 0.12), memory: wave(index, memory - 4, 6, 0.05))
        }
        return ServerStatus(processorPercent: processor, memoryPercent: memory, memoryUsedGB: memoryUsed, memoryTotalGB: 32, graphics: graphics,
                            drives: drives, uptimeHours: 130, hour: hour, day: day, ageSeconds: age)
    }
}
