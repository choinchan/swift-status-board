import Foundation

/// 값 하나를 보고 내리는 세 가지 판단. 좋을 때(calm)는 따로 눈에 띄지 않게 두고, 살펴볼 때(watch)와 급할 때(urgent)만 색이 든다.
public enum StatusLevel: Int, Sendable, Comparable, CaseIterable {
    case calm = 0
    case watch = 1
    case urgent = 2

    public static func < (lhs: StatusLevel, rhs: StatusLevel) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// 값이 어디부터 "살펴볼 때", 어디부터 "급할 때"인지.
///
/// 경계값은 그 값 자신을 포함합니다(70에서 살펴볼 때가 시작하면 70은 살펴볼 때).
/// `lowerIsWorse`가 참이면 값이 작을수록 나쁩니다(남은 자리 같은 것).
public struct Thresholds: Sendable, Equatable {
    public var watchAt: Double
    public var urgentAt: Double
    public var lowerIsWorse: Bool

    /// 급할 때의 경계가 살펴볼 때보다 덜 나쁜 쪽에 있으면 살펴볼 때의 경계에 맞춥니다.
    public init(watchAt: Double, urgentAt: Double, lowerIsWorse: Bool = false) {
        self.watchAt = watchAt
        self.urgentAt = lowerIsWorse ? min(urgentAt, watchAt) : max(urgentAt, watchAt)
        self.lowerIsWorse = lowerIsWorse
    }

    /// 숫자가 아닌 값(NaN)은 `.watch`입니다. 못 읽은 값을 괜찮다고 하지 않습니다. 화면에는 `StatusText`가 "—"로 보여 줍니다.
    public func level(for value: Double) -> StatusLevel {
        if value.isNaN { return .watch }
        if lowerIsWorse {
            if value <= urgentAt { return .urgent }
            if value <= watchAt { return .watch }
        } else {
            if value >= urgentAt { return .urgent }
            if value >= watchAt { return .watch }
        }
        return .calm
    }

    // 아래는 한 사람의 PC에서 정한 시작값일 뿐입니다. 자기 환경에 맞게 새로 만드세요.
    /// 처리 능력 사용률(%) 70부터 살펴볼 때, 90부터 급할 때
    public static let processor = Thresholds(watchAt: 70, urgentAt: 90)
    /// 메모리 사용률(%) 85부터 살펴볼 때, 93부터 급할 때
    public static let memory = Thresholds(watchAt: 85, urgentAt: 93)
    /// 온도(섭씨) 78부터 살펴볼 때, 85부터 급할 때
    public static let temperature = Thresholds(watchAt: 78, urgentAt: 85)
    /// 드라이브가 찬 정도(%) 85부터 살펴볼 때, 95부터 급할 때
    public static let diskFilled = Thresholds(watchAt: 85, urgentAt: 95)
}
