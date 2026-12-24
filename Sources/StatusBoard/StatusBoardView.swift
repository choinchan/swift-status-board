import SwiftUI
import StatusRules

/// 한 서버(PC)의 상태를 한 화면에 모은 예시 판:
/// 맨 위 한 줄 판단 → 큰 동그라미와 막대 → 드라이브 → 지난 1시간/하루 선 그래프 → 마지막 소식.
///
/// 스크롤은 넣지 않았습니다. `ScrollView`나 위젯 안에 넣어 쓰세요.
/// 소식이 끊겼으면(`status.ageSeconds`) 값을 흐리게 하고 한 줄 판단이 "소식이 끊겼어요"로 바뀝니다.
public struct StatusBoardView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Paint private var paint
    private let status: ServerStatus
    private let words: StatusWords
    private let staleAfter: Int

    public init(_ status: ServerStatus, words: StatusWords = .korean, staleAfter: Int = StatusMath.defaultStaleAfter) {
        self.status = status
        self.words = words
        self.staleAfter = staleAfter
    }

    public var body: some View {
        let stale = status.isStale(after: staleAfter)
        VStack(alignment: .leading, spacing: 20) {
            VerdictHeader(status.verdict(words: words, staleAfter: staleAfter))
                .padding(.horizontal, 8)
            VStack(alignment: .leading, spacing: 20) {
                now(stale: stale)
                if !status.drives.isEmpty {
                    Panel(title: words.drivesTitle) {
                        DriveGrid(status.drives, words: words)
                    }
                }
                Panel(title: nil) {
                    HistoryChart([
                        ChartLine(name: words.processorName, hour: status.processorSeries.hour, day: status.processorSeries.day, emphasized: true),
                        ChartLine(name: words.memoryName, hour: status.memorySeries.hour, day: status.memorySeries.day),
                    ], words: words)
                }
            }
            .opacity(stale ? 0.45 : 1)
            Text(verbatim: footer)
                .font(.footnote)
                .foregroundStyle(paint.secondary)
                .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: String {
        words.footer
            .replacingOccurrences(of: "{up}", with: StatusText.uptime(status.uptimeHours, words: words))
            .replacingOccurrences(of: "{ago}", with: StatusText.ago(status.ageSeconds ?? 0, words: words))
    }

    /// 동그라미 옆에 막대 둘. 글자를 아주 크게 하면 동그라미 아래로 내립니다.
    private func now(stale: Bool) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 20)) : AnyLayout(HStackLayout(spacing: 20))
        return layout {
            DialGauge(status.processorMeter(words: words), words: words, dimmed: stale)
            VStack(spacing: 16) {
                MeterRow(status.memoryMeter(words: words), words: words)
                if let graphics = status.graphicsMeter(words: words) {
                    MeterRow(graphics, words: words)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(paint.box, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
