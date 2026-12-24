import SwiftUI
import StatusRules

/// 찬 만큼 채우는 막대. 값이 있으면 아주 작아도 둥근 끝이 보이게 높이만큼은 채웁니다.
struct FillBar: View {
    @Paint private var paint
    let share: Double
    let tint: Color
    let height: CGFloat

    var body: some View {
        GeometryReader { place in
            ZStack(alignment: .leading) {
                Capsule().fill(paint.track)
                Capsule()
                    .fill(tint)
                    .frame(width: max(share > 0 ? place.size.height : 0, place.size.width * CGFloat(min(1, max(0, share)))))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// 이름 붙은 묶음 상자
struct Panel<Content: View>: View {
    @Paint private var paint
    let title: String?
    let content: Content

    init(title: String?, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Text(verbatim: title).font(.subheadline).foregroundStyle(paint.secondary)
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(paint.box, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// 이름과 값, 그 아래 막대 한 줄
public struct MeterRow: View {
    @Paint private var paint
    private let reading: MeterReading
    private let words: StatusWords
    private let thin: Bool

    public init(_ reading: MeterReading, words: StatusWords = .korean, thin: Bool = false) {
        self.reading = reading
        self.words = words
        self.thin = thin
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: reading.name).font(.callout).foregroundStyle(paint.text).lineLimit(2)
                if let tag = reading.tag {
                    Text(verbatim: tag).font(.footnote).foregroundStyle(paint.secondary).lineLimit(1).layoutPriority(1)
                }
                Spacer(minLength: 8)
                Text(verbatim: reading.valueText)
                    .font(.callout)
                    .monospacedDigit()
                    .foregroundStyle(reading.level == .calm ? paint.secondary : paint.tint(reading.level))
                    .lineLimit(1)
                    .layoutPriority(2)
            }
            FillBar(share: reading.fraction, tint: paint.tint(reading.level), height: thin ? 7 : 11)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(reading.spoken(words: words))
    }
}

/// 동그라미 게이지. 가운데에 값, 아래에 이름.
public struct DialGauge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Paint private var paint
    private let reading: MeterReading
    private let words: StatusWords
    private let dimmed: Bool

    /// - Parameter dimmed: 값이 옛것일 때(소식이 끊김) 색을 빼고 흐리게 그립니다.
    public init(_ reading: MeterReading, words: StatusWords = .korean, dimmed: Bool = false) {
        self.reading = reading
        self.words = words
        self.dimmed = dimmed
    }

    public var body: some View {
        ZStack {
            Circle().stroke(paint.track, lineWidth: 12)
            Circle()
                .trim(from: 0, to: CGFloat(StatusMath.fraction(reading.fraction, of: 1)))
                .stroke(dimmed ? paint.secondary : paint.tint(reading.level), style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: reading.fraction)
            VStack(spacing: 0) {
                Text(verbatim: reading.valueText).font(.system(size: 34, weight: .medium)).monospacedDigit().foregroundStyle(paint.text)
                Text(verbatim: reading.name).font(.footnote).foregroundStyle(paint.secondary)
            }
        }
        .frame(width: 122, height: 122)
        .padding(6)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(reading.spoken(words: words))
    }
}

/// 맨 위 한 줄 판단: 색 점 + 결론 + 까닭
public struct VerdictHeader: View {
    @Paint private var paint
    private let verdict: StatusVerdict

    public init(_ verdict: StatusVerdict) { self.verdict = verdict }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Circle()
                .fill(verdict.isStale ? paint.secondary : paint.tint(verdict.level))
                .frame(width: 11, height: 11)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: verdict.head)
                    .font(verdict.why.isEmpty ? Font.body : Font.title2.weight(.medium))
                    .foregroundStyle(paint.text)
                if !verdict.why.isEmpty {
                    Text(verbatim: verdict.why).font(.body).foregroundStyle(paint.secondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
