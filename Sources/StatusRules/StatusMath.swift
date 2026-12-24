import Foundation

/// 시간에 따른 값 하나. `minute`은 1970년부터의 분(또는 서로 같은 기준의 분)입니다.
public struct SeriesPoint: Sendable, Equatable {
    public var minute: Int
    public var value: Double

    public init(minute: Int, value: Double) {
        self.minute = minute
        self.value = value
    }
}

/// 선 그래프의 점. x는 왼쪽 0(옛것) ~ 오른쪽 1(가장 최근), y는 아래 0 ~ 위 1.
public struct PlotPoint: Sendable, Equatable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

/// 그래프가 보여 주는 기간
public enum TimeWindow: Sendable, Hashable, CaseIterable {
    case hour
    case day

    public var minutes: Int { self == .hour ? 60 : 1440 }
}

/// 막대 비율, 선 그래프 점, 끊긴 소식 판단처럼 화면 없이 계산되는 것들.
public enum StatusMath {
    /// 그래프 가로 폭의 가장 짧은 분. 소식이 한두 개뿐이어도 한 점으로 뭉치지 않게 합니다.
    public static let minimumSpan = 5

    /// 소식이 이 초보다 오래 안 오면 끊긴 것으로 봅니다.
    public static let defaultStaleAfter = 180

    /// 막대 비율 0~1. 100%를 넘는 값은 1, 음수·NaN은 0, `maximum`이 0 이하면 0.
    public static func fraction(_ value: Double, of maximum: Double = 100) -> Double {
        guard maximum > 0 else { return 0 }
        let ratio = value / maximum
        if ratio.isNaN { return 0 }
        return min(1, max(0, ratio))
    }

    /// 가장 최근 점. 비어 있으면 nil.
    public static func latest(_ points: [SeriesPoint]) -> SeriesPoint? {
        points.max(by: { $0.minute < $1.minute })
    }

    /// 가로 폭이 나타내는 분. 점이 없으면 기간 전체, 있으면 (가장 옛것~가장 최근) 길이를
    /// `minimumSpan` 이상 기간 이하로 눌러서 돌려줍니다. 시간 순서가 뒤섞여 있어도 됩니다.
    public static func span(of points: [SeriesPoint], window: TimeWindow) -> Int {
        let minutes = points.map(\.minute)
        guard let first = minutes.min(), let last = minutes.max() else { return window.minutes }
        let length = Double(last) - Double(first)
        return min(window.minutes, max(minimumSpan, Int(min(length, Double(window.minutes)))))
    }

    /// 점들을 그래프 좌표로. 오른쪽 끝(x=1)은 `end`분이고, 폭(`span`)보다 오래된 점은 뺍니다.
    /// `end`를 안 주면 이 줄의 가장 최근 점이 오른쪽 끝입니다. 여러 줄을 겹쳐 그릴 때는 모두 같은 `end`를 줘야
    /// 먼저 끊긴 줄이 "지금"까지 이어진 것처럼 보이지 않습니다. `end`보다 뒤의 점은 뺍니다.
    /// 값이 숫자가 아닌 점은 건너뜁니다. 같은 분의 점이 여럿이어도 모두 남깁니다.
    /// 결과는 시간순(왼쪽이 옛것)입니다.
    public static func plot(_ points: [SeriesPoint], span: Int, endingAt end: Int? = nil, maximum: Double = 100) -> [PlotPoint] {
        guard span > 0, let last = end ?? latest(points)?.minute else { return [] }
        return points
            .enumerated()
            .sorted { ($0.element.minute, $0.offset) < ($1.element.minute, $1.offset) }
            .map(\.element)
            .compactMap { point -> PlotPoint? in
                if point.value.isNaN { return nil }
                let age = Double(last) - Double(point.minute)
                if age < 0 || age > Double(span) { return nil }
                return PlotPoint(x: 1 - age / Double(span), y: fraction(point.value, of: maximum))
            }
    }

    /// `span(of:window:)`로 폭을 정해서 곧바로 그래프 좌표로.
    public static func plot(_ points: [SeriesPoint], window: TimeWindow, maximum: Double = 100) -> [PlotPoint] {
        plot(points, span: span(of: points, window: window), maximum: maximum)
    }

    /// 마지막 소식이 `after`초보다 오래됐으면 끊긴 것. 몇 초 전인지 모르면(nil) 끊긴 것으로 보지 않습니다.
    public static func isStale(ageSeconds: Int?, after: Int = defaultStaleAfter) -> Bool {
        guard let age = ageSeconds else { return false }
        return age > after
    }
}
