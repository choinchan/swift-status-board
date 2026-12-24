import Foundation

/// 화면과 읽어 주는 문장에 쓰는 말 모음. `{n}`, `{ago}`, `{size}` 같은 자리는 문장 만들 때 바뀝니다.
/// 기본은 한국어(`korean`)이고 영어(`english`)도 들어 있습니다. 필요한 칸만 바꿔 쓸 수 있습니다.
public struct StatusWords: Sendable, Equatable {
    public var calmHead = "지금 여유 있어요"
    public var watchHead = "살펴볼 것이 있어요"
    public var urgentHead = "급한 것이 있어요"
    public var staleHead = "소식이 끊겼어요"
    public var staleWhy = "{ago} 소식이 마지막이에요. 꺼졌거나 연결이 끊긴 것 같아요."

    public var justNow = "방금"
    public var minutesAgo = "{n}분 전"
    public var hoursAgo = "{n}시간 전"
    public var daysAgo = "{n}일 전"
    public var dayAgo = "하루 전"
    public var uptimeHours = "{n}시간"
    public var uptimeDays = "{n}일"

    public var levelWatch = "살펴볼 때"
    public var levelUrgent = "급함"
    public var belowOnePercent = "1% 아래"
    public var unknownValue = "—"
    public var spaceLeft = "{size} 남음"
    public var driveAlmostFull = "거의 참"
    public var driveTight = "좁아짐"
    public var driveUnknown = "값을 못 읽음"
    public var temperature = "{n}도"

    public var processorName = "CPU"
    public var memoryName = "메모리"
    public var graphicsName = "그래픽"
    public var drivesTitle = "드라이브 (막대는 찬 만큼)"
    public var hourLabel = "1시간"
    public var dayLabel = "하루"
    public var hourSpeech = "지난 1시간"
    public var daySpeech = "지난 하루"
    public var nowLabel = "지금"
    public var footerUptime = "켠 지 {up}"
    public var footerReport = "{ago} 소식"
    public var footerReportUnknown = "소식 시각 모름"

    public init() {}

    public static let korean = StatusWords()

    public static let english: StatusWords = {
        var words = StatusWords()
        words.calmHead = "All clear"
        words.watchHead = "Worth a look"
        words.urgentHead = "Needs attention"
        words.staleHead = "No recent report"
        words.staleWhy = "The last report was {ago}. It may be off or disconnected."
        words.justNow = "just now"
        words.minutesAgo = "{n} min ago"
        words.hoursAgo = "{n} h ago"
        words.daysAgo = "{n} days ago"
        words.dayAgo = "a day ago"
        words.uptimeHours = "{n} h"
        words.uptimeDays = "{n} days"
        words.levelWatch = "keep an eye on it"
        words.levelUrgent = "urgent"
        words.belowOnePercent = "under 1%"
        words.spaceLeft = "{size} free"
        words.driveAlmostFull = "almost full"
        words.driveTight = "getting tight"
        words.driveUnknown = "no reading"
        words.temperature = "{n}°C"
        words.processorName = "CPU"
        words.memoryName = "Memory"
        words.graphicsName = "Graphics"
        words.drivesTitle = "Drives (bar shows used space)"
        words.hourLabel = "1 hour"
        words.dayLabel = "1 day"
        words.hourSpeech = "Last hour"
        words.daySpeech = "Last day"
        words.nowLabel = "now"
        words.footerUptime = "Up {up}"
        words.footerReport = "reported {ago}"
        words.footerReportUnknown = "report time unknown"
        return words
    }()
}
