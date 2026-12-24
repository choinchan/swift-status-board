# 위젯 타임라인 예제

이 파일은 문서입니다. 별도 위젯 앱 타깃(Widget Extension)에 붙여 넣어 쓰는 예이고, **이 저장소에서는 컴파일해 보지 않았습니다**(WidgetKit은 맥에서 위젯 타깃이 있어야 빌드됩니다).

## 붙이는 법

1. Xcode에서 앱에 `Widget Extension` 타깃을 하나 추가합니다.
2. 앱과 위젯 타깃 모두에 이 패키지를 추가하고 `StatusRules`, `StatusBoard` 라이브러리를 연결합니다.
3. 아래 코드의 `fetchStatus()` 안을 자기 서버에서 값을 받아 `ServerStatus`로 채우는 코드로 바꿉니다. 이 패키지에는 네트워크 코드가 없습니다.

## 코드

```swift
import SwiftUI
import WidgetKit
import StatusRules
import StatusBoard

struct StatusEntry: TimelineEntry {
    let date: Date
    let status: ServerStatus?
}

/// 값을 가져오는 곳. 자기 서버에 맞게 채우세요.
func fetchStatus() async -> ServerStatus? {
    nil   // 예: URLSession으로 받아서 ServerStatus(...)로 바꿔 돌려줍니다
}

struct StatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> StatusEntry { StatusEntry(date: Date(), status: .sample) }

    func getSnapshot(in context: Context, completion: @escaping (StatusEntry) -> Void) {
        if context.isPreview { return completion(StatusEntry(date: Date(), status: .sample)) }
        Task { completion(StatusEntry(date: Date(), status: await fetchStatus())) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StatusEntry>) -> Void) {
        Task {
            let status = await fetchStatus()
            // 받았으면 20분 뒤, 못 받았으면 10분 뒤에 다시. 위젯은 시스템이 아끼므로 이보다 자주는 안 됩니다.
            let wait: TimeInterval = status == nil ? 600 : 1200
            completion(Timeline(entries: [StatusEntry(date: Date(), status: status)], policy: .after(Date().addingTimeInterval(wait))))
        }
    }
}

struct StatusWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let entry: StatusEntry

    var body: some View {
        Group {
            if let status = entry.status {
                switch family {
                case .accessoryRectangular: lock(status)
                case .systemSmall: small(status)
                default: medium(status)
                }
            } else {
                Text("아직 못 받았어요").font(.footnote).multilineTextAlignment(.center)
            }
        }
        .containerBackground(for: .widget) { StatusTheme.standard.palette(for: scheme).background }
        .statusTheme(.standard)
    }

    /// 작은 위젯: 동그라미 하나와 한 줄 판단
    private func small(_ status: ServerStatus) -> some View {
        VStack(spacing: 4) {
            DialGauge(status.processorMeter(), dimmed: status.isStale())
                .scaleEffect(0.7)
                .frame(height: 100)
            Text(verbatim: status.verdict().head).font(.footnote).lineLimit(2).multilineTextAlignment(.center)
        }
    }

    /// 중간 위젯: 동그라미 옆에 막대 둘
    private func medium(_ status: ServerStatus) -> some View {
        HStack(spacing: 12) {
            DialGauge(status.processorMeter(), dimmed: status.isStale()).scaleEffect(0.75).frame(width: 100)
            VStack(spacing: 10) {
                MeterRow(status.memoryMeter())
                if let graphics = status.graphicsMeter() { MeterRow(graphics) }
                Text(verbatim: status.verdict().head).font(.footnote).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// 잠금 화면(직사각형): 색을 쓰지 않는 한 줄과 막대. 잠금 화면은 색이 거의 없어서 글자로 말합니다.
    private func lock(_ status: ServerStatus) -> some View {
        let verdict = status.verdict()
        return VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: verdict.head).font(.headline)
            Text(verbatim: verdict.why.isEmpty ? status.processorMeter().spoken() : verdict.why).font(.caption)
            ProgressView(value: status.processorMeter().fraction)
        }
        .accessibilityElement(children: .combine)
    }
}

struct StatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StatusWidget", provider: StatusProvider()) { entry in
            StatusWidgetView(entry: entry)
        }
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
```

## 알아 둘 것

- `containerBackground`는 iOS 17부터입니다. 그 아래 버전을 지원하면 `#available`로 나눠야 합니다.
- 위젯에서는 `DialGauge`의 움직임이 보이지 않습니다(타임라인은 정지 화면). 움직임 줄이기 설정과 상관없습니다.
- 잠금 화면 위젯은 시스템이 색을 입히므로 `statusTheme` 색은 거의 쓰이지 않습니다. 그래서 급한 상태는 색이 아니라 글(`verdict.head`, `why`)로 전해집니다.
