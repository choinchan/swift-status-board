import Foundation

/// 화면에 올릴 측정값 하나: 이름, 값 글, 막대 비율, 판단.
public struct MeterReading: Sendable, Equatable, Identifiable {
    public var name: String
    public var valueText: String
    /// 막대가 찬 비율 0~1
    public var fraction: Double
    public var level: StatusLevel
    /// 이름 옆에 작게 붙는 말(없어도 됨)
    public var tag: String?

    public var id: String { name }

    public init(name: String, valueText: String, fraction: Double, level: StatusLevel, tag: String? = nil) {
        self.name = name
        self.valueText = valueText
        self.fraction = fraction
        self.level = level
        self.tag = tag
    }

    /// 0~100 퍼센트 값에서 만듭니다. 값 글은 "36%", 막대는 36%, 판단은 `thresholds`가 합니다.
    public static func percent(name: String, value: Double, thresholds: Thresholds, tag: String? = nil, words: StatusWords = .korean) -> MeterReading {
        MeterReading(
            name: name,
            valueText: StatusText.percent(value, words: words),
            fraction: StatusMath.fraction(value),
            level: thresholds.level(for: value),
            tag: tag
        )
    }

    /// 화면 읽기(VoiceOver) 문장. 좋을 때는 이름과 값만, 살펴볼 때·급할 때는 그 말을 덧붙입니다.
    /// 예: "메모리 88%, 살펴볼 때"
    public func spoken(words: StatusWords = .korean) -> String {
        var parts = [name]
        if let tag, !tag.isEmpty { parts.append(tag) }
        parts.append(valueText)
        var sentence = parts.joined(separator: " ")
        switch level {
        case .calm: break
        case .watch: sentence += ", " + words.levelWatch
        case .urgent: sentence += ", " + words.levelUrgent
        }
        return sentence
    }
}

/// 저장 공간 한 칸(드라이브·볼륨)
public struct DriveReading: Sendable, Equatable, Identifiable {
    public var name: String
    public var freeGB: Double
    public var totalGB: Double

    public var id: String { name }

    public init(name: String, freeGB: Double, totalGB: Double) {
        self.name = name
        self.freeGB = freeGB
        self.totalGB = totalGB
    }

    /// 전체 크기와 남은 양을 제대로 받았는지. 아니면 얼마나 찼는지 알 수 없습니다.
    public var isKnown: Bool { totalGB > 0 && totalGB.isFinite && freeGB.isFinite }

    /// 찬 비율 0~1. 전체 크기를 모르거나 0이면 0, 남은 양이 전체보다 크면 0, 음수면 1.
    public var filledFraction: Double {
        guard isKnown else { return 0 }
        return StatusMath.fraction(1 - freeGB / totalGB, of: 1)
    }

    /// 값을 못 읽었으면 `.watch`입니다.
    public func level(thresholds: Thresholds = .diskFilled) -> StatusLevel {
        guard isKnown else { return .watch }
        // 소수점 끝자리 오차(84.99999999999999) 때문에 경계가 어긋나지 않게 아홉 자리에서 반올림
        return thresholds.level(for: (filledFraction * 100 * 1e9).rounded() / 1e9)
    }

    /// "12GB 남음". 값을 못 읽었으면 "값을 못 읽음".
    public func leftText(words: StatusWords = .korean) -> String {
        guard isKnown else { return words.driveUnknown }
        return words.spaceLeft.replacingOccurrences(of: "{size}", with: StatusText.size(max(0, freeGB), words: words))
    }

    /// "거의 참 · 12GB 남음", "좁아짐 · 40GB 남음", "300GB 남음"
    public func summary(thresholds: Thresholds = .diskFilled, words: StatusWords = .korean) -> String {
        let left = leftText(words: words)
        guard isKnown else { return left }
        switch level(thresholds: thresholds) {
        case .urgent: return words.driveAlmostFull + " · " + left
        case .watch: return words.driveTight + " · " + left
        case .calm: return left
        }
    }

    /// 화면 읽기 문장: "C 드라이브, 476GB, 거의 참 · 12GB 남음"
    public func spoken(thresholds: Thresholds = .diskFilled, words: StatusWords = .korean) -> String {
        [name, StatusText.size(totalGB, words: words), summary(thresholds: thresholds, words: words)].joined(separator: ", ")
    }
}

/// 맨 위 한 줄 판단
public struct StatusVerdict: Sendable, Equatable {
    public var level: StatusLevel
    /// 한 줄 결론
    public var head: String
    /// 까닭(없으면 빈 글)
    public var why: String
    /// 소식이 끊겨서 값이 옛것일 때 참
    public var isStale: Bool

    public init(level: StatusLevel, head: String, why: String, isStale: Bool) {
        self.level = level
        self.head = head
        self.why = why
        self.isStale = isStale
    }

    /// 측정값들에서 가장 나쁜 판단을 골라 한 줄로 만듭니다.
    ///
    /// - 소식이 끊겼으면(`staleAgeSeconds`가 `staleAfter`보다 큼) 값이 좋고 나쁨과 상관없이 "소식이 끊겼어요"가 됩니다.
    /// - 아니면 가장 나쁜 판단이 결론입니다. 까닭에는 좋지 않은 것을 나쁜 순서대로 적습니다.
    public static func make(
        meters: [MeterReading],
        staleAgeSeconds: Int? = nil,
        staleAfter: Int = StatusMath.defaultStaleAfter,
        words: StatusWords = .korean
    ) -> StatusVerdict {
        if StatusMath.isStale(ageSeconds: staleAgeSeconds, after: staleAfter) {
            let ago = StatusText.ago(staleAgeSeconds ?? 0, words: words)
            return StatusVerdict(level: .calm, head: words.staleHead, why: words.staleWhy.replacingOccurrences(of: "{ago}", with: ago), isStale: true)
        }
        let worst = meters.map(\.level).max() ?? .calm
        let head: String
        switch worst {
        case .calm: head = words.calmHead
        case .watch: head = words.watchHead
        case .urgent: head = words.urgentHead
        }
        let notes = meters
            .enumerated()
            .filter { $0.element.level != .calm }
            .sorted { ($0.element.level.rawValue, -$0.offset) > ($1.element.level.rawValue, -$1.offset) }
            .map { $0.element.name + " " + $0.element.valueText }
        return StatusVerdict(level: worst, head: head, why: notes.joined(separator: ", "), isStale: false)
    }
}
