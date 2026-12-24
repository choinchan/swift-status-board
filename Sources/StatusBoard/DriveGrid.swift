import SwiftUI
import StatusRules

/// 드라이브(저장 공간) 격자. 보통은 두 칸씩, 글자를 아주 크게 하면 한 칸씩 세로로 쌓입니다.
public struct DriveGrid: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private let drives: [DriveReading]
    private let thresholds: Thresholds
    private let words: StatusWords

    public init(_ drives: [DriveReading], thresholds: Thresholds = .diskFilled, words: StatusWords = .korean) {
        self.drives = drives
        self.thresholds = thresholds
        self.words = words
    }

    public var body: some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        // 처음부터 줄로 나눠서 그린다(느긋하게 그리는 격자는 그림 만들기에서 비는 경우가 있어서)
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(stride(from: 0, to: drives.count, by: columns)), id: \.self) { start in
                HStack(alignment: .top, spacing: 20) {
                    ForEach(drives[start..<min(start + columns, drives.count)]) { drive in
                        DriveCell(drive: drive, thresholds: thresholds, words: words)
                    }
                    if drives.count - start < columns {
                        Color.clear.frame(maxWidth: .infinity, maxHeight: 0)
                    }
                }
            }
        }
    }
}

struct DriveCell: View {
    @Paint private var paint
    let drive: DriveReading
    let thresholds: Thresholds
    let words: StatusWords

    var body: some View {
        let level = drive.level(thresholds: thresholds)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: drive.name).font(.body.weight(.medium)).foregroundStyle(paint.text)
                Text(verbatim: StatusText.size(drive.totalGB, words: words)).font(.footnote).foregroundStyle(paint.secondary)
            }
            Text(verbatim: drive.summary(thresholds: thresholds, words: words))
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(level == .calm ? paint.secondary : paint.tint(level))
            FillBar(share: drive.filledFraction, tint: paint.tint(level), height: 7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(drive.spoken(thresholds: thresholds, words: words))
    }
}
