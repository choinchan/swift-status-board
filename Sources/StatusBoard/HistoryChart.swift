import SwiftUI
import StatusRules

/// 선 그래프에 올리는 줄 하나(예: CPU). 굵게(`emphasized`) 그린 줄이 주인공이고 나머지는 가늘게 그립니다.
public struct ChartLine: Identifiable {
    public var name: String
    public var hour: [SeriesPoint]
    public var day: [SeriesPoint]
    public var emphasized: Bool

    public var id: String { name }

    public init(name: String, hour: [SeriesPoint], day: [SeriesPoint], emphasized: Bool = false) {
        self.name = name
        self.hour = hour
        self.day = day
        self.emphasized = emphasized
    }
}

/// 지난 1시간 / 하루를 바꿔 볼 수 있는 선 그래프. 세로 눈금은 0·50·100%.
public struct HistoryChart: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Paint private var paint
    @State private var window: TimeWindow
    private let lines: [ChartLine]
    private let words: StatusWords

    public init(_ lines: [ChartLine], initialWindow: TimeWindow = .hour, words: StatusWords = .korean) {
        self.lines = lines
        self.words = words
        _window = State(initialValue: initialWindow)
    }

    private func points(_ line: ChartLine) -> [SeriesPoint] { window == .hour ? line.hour : line.day }

    public var body: some View {
        // 모든 줄이 같은 폭과 같은 오른쪽 끝을 쓴다. 줄마다 따로 맞추면 먼저 끊긴 줄이 "지금"까지 이어져 보인다
        let everything = lines.flatMap { points($0) }
        let span = StatusMath.span(of: everything, window: window)
        let end = StatusMath.latest(everything)?.minute
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 16))
        VStack(alignment: .leading, spacing: 8) {
            layout {
                HStack(spacing: 16) {
                    ForEach(lines) { line in key(line) }
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                switcher
            }
            ZStack {
                GridLines()
                    .stroke(paint.line, lineWidth: 1)
                ForEach(lines.sorted { !$0.emphasized && $1.emphasized }) { line in
                    Curve(points: StatusMath.plot(points(line), span: span, endingAt: end))
                        .stroke(line.emphasized ? paint.text : paint.secondary,
                                style: StrokeStyle(lineWidth: line.emphasized ? 2.5 : 1.5, lineCap: .round, lineJoin: .round))
                }
            }
            .frame(height: 84)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spokenSummary)
            HStack {
                Text(verbatim: StatusText.from(span: span, words: words))
                Spacer()
                Text(verbatim: words.nowLabel)
            }
            .font(.footnote)
            .foregroundStyle(paint.secondary)
            .accessibilityHidden(true)
        }
    }

    /// 화면 읽기 문장: "지난 1시간: CPU 36%, 메모리 63%" (줄마다 가장 최근 값)
    var spokenSummary: String {
        let names = lines.map { line -> String in
            guard let last = StatusMath.latest(points(line)) else { return line.name }
            return line.name + " " + StatusText.percent(last.value, words: words)
        }
        return (window == .hour ? words.hourSpeech : words.daySpeech) + ": " + names.joined(separator: ", ")
    }

    private func key(_ line: ChartLine) -> some View {
        HStack(spacing: 8) {
            Capsule().fill(line.emphasized ? paint.text : paint.secondary).frame(width: 16, height: line.emphasized ? 3 : 1.5)
            Text(verbatim: line.name).font(.footnote).foregroundStyle(paint.secondary)
        }
        .accessibilityHidden(true)
    }

    private var switcher: some View {
        HStack(spacing: 4) {
            choice(words.hourLabel, .hour)
            choice(words.dayLabel, .day)
        }
        .padding(3)
        .background(paint.track.opacity(0.6), in: Capsule())
    }

    private func choice(_ title: String, _ value: TimeWindow) -> some View {
        Button { window = value } label: {
            Text(verbatim: title)
                .font(.footnote.weight(window == value ? .medium : .regular))
                .foregroundStyle(window == value ? paint.text : paint.secondary)
                .padding(.horizontal, 12)
                .frame(minHeight: 30)
                .background(window == value ? paint.box : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityAddTraits(window == value ? .isSelected : [])
    }
}

/// 0 · 50 · 100% 의 옅은 가로줄
struct GridLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for share in [0.0, 0.5, 1.0] {
            let y = rect.minY + rect.height * CGFloat(share)
            path.move(to: CGPoint(x: rect.minX, y: y))
            path.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        return path
    }
}

struct Curve: Shape {
    let points: [PlotPoint]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for (index, point) in points.enumerated() {
            let place = CGPoint(x: rect.minX + rect.width * CGFloat(point.x), y: rect.maxY - rect.height * CGFloat(point.y))
            if index == 0 { path.move(to: place) } else { path.addLine(to: place) }
        }
        return path
    }
}
