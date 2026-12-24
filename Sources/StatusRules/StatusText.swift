import Foundation

/// 숫자를 화면 글로 바꾸는 작은 함수들. 이상한 값(NaN, 아주 큰 값)이 와도 멈추지 않습니다.
public enum StatusText {
    /// 36 → "36%", 0.4 → "1% 아래", 0 → "0%", NaN → "—"
    public static func percent(_ value: Double, words: StatusWords = .korean) -> String {
        if !value.isFinite { return words.unknownValue }
        if value > 0 && value < 1 { return words.belowOnePercent }
        return "\(whole(value))%"
    }

    /// 8 → "8GB", 769 → "769GB", 1843 → "1.8TB"
    public static func size(_ gigabytes: Double, words: StatusWords = .korean) -> String {
        if !gigabytes.isFinite { return words.unknownValue }
        if gigabytes >= 1000 { return String(format: "%.1fTB", gigabytes / 1024) }
        return "\(whole(gigabytes))GB"
    }

    /// 몇 초 전인지. 60초 미만 "방금", 90분 미만 분, 48시간 미만 시간, 그 뒤는 일. 음수는 "방금".
    public static func ago(_ seconds: Int, words: StatusWords = .korean) -> String {
        if seconds < 60 { return words.justNow }
        if seconds < 5400 { return fill(words.minutesAgo, n: Int((Double(seconds) / 60).rounded())) }
        if seconds < 172_800 { return fill(words.hoursAgo, n: Int((Double(seconds) / 3600).rounded())) }
        return fill(words.daysAgo, n: seconds / 86_400)
    }

    /// 52 → "52도", 숫자가 아니면 "—"
    public static func temperature(_ celsius: Double, words: StatusWords = .korean) -> String {
        celsius.isFinite ? fill(words.temperature, n: whole(celsius)) : words.unknownValue
    }

    /// 켠 지 얼마나 됐는지. 48시간부터 일 단위, 그 전에는 시간 단위(최소 1시간).
    public static func uptime(_ hours: Double, words: StatusWords = .korean) -> String {
        if !hours.isFinite { return words.unknownValue }
        if hours >= 48 { return fill(words.uptimeDays, n: whole(hours / 24)) }
        return fill(words.uptimeHours, n: max(1, whole(hours)))
    }

    /// 선 그래프 왼쪽 끝에 적는 말. 23시간 이상이면 "하루 전", 59분 이상이면 시간, 아니면 분.
    public static func from(span minutes: Int, words: StatusWords = .korean) -> String {
        if minutes >= 1380 { return words.dayAgo }
        if minutes >= 59 { return fill(words.hoursAgo, n: max(1, Int((Double(minutes) / 60).rounded()))) }
        return fill(words.minutesAgo, n: max(0, minutes))
    }

    static func fill(_ template: String, n: Int) -> String {
        template.replacingOccurrences(of: "{n}", with: String(n))
    }

    /// 반올림해서 정수로. 무한대·아주 큰 값은 안전한 범위로 눌러 둡니다.
    static func whole(_ value: Double) -> Int {
        if value.isNaN { return 0 }
        let limit = 1e12
        return Int(min(limit, max(-limit, value)).rounded())
    }
}
