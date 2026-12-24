import SwiftUI
import StatusRules

/// 화면에 쓰는 색 한 벌. 좋을 때는 `text`(무채색)로 그리고, 살펴볼 때(`watch`)와 급할 때(`urgent`)만 색이 듭니다.
public struct StatusPalette {
    public var background: Color
    public var box: Color
    public var track: Color
    public var text: Color
    public var secondary: Color
    public var line: Color
    public var watch: Color
    public var urgent: Color

    public init(background: Color, box: Color, track: Color, text: Color, secondary: Color, line: Color, watch: Color, urgent: Color) {
        self.background = background
        self.box = box
        self.track = track
        self.text = text
        self.secondary = secondary
        self.line = line
        self.watch = watch
        self.urgent = urgent
    }

    /// 판단에 맞는 색. 좋을 때는 글자색 그대로입니다.
    public func tint(_ level: StatusLevel) -> Color {
        switch level {
        case .calm: return text
        case .watch: return watch
        case .urgent: return urgent
        }
    }

    public static let light = StatusPalette(
        background: Color(hex: 0xF6F6F4), box: Color(hex: 0xFFFFFF), track: Color(hex: 0xDADAD6), text: Color(hex: 0x16171A),
        secondary: Color(hex: 0x55585E), line: Color(hex: 0xD2D2CE), watch: Color(hex: 0x8A5000), urgent: Color(hex: 0xB3261E))

    public static let dark = StatusPalette(
        background: Color(hex: 0x101113), box: Color(hex: 0x1A1B1E), track: Color(hex: 0x34373C), text: Color(hex: 0xF4F4F2),
        secondary: Color(hex: 0xA3A5AA), line: Color(hex: 0x2C2E33), watch: Color(hex: 0xF0A94A), urgent: Color(hex: 0xFF8A80))
}

/// 밝은 화면용과 어두운 화면용 색 한 쌍. `.statusTheme(_:)`로 바꿔 끼웁니다.
public struct StatusTheme {
    public var light: StatusPalette
    public var dark: StatusPalette

    public init(light: StatusPalette, dark: StatusPalette) {
        self.light = light
        self.dark = dark
    }

    public static let standard = StatusTheme(light: .light, dark: .dark)

    public func palette(for scheme: ColorScheme) -> StatusPalette { scheme == .dark ? dark : light }
}

private struct StatusThemeKey: EnvironmentKey {
    static let defaultValue = StatusTheme.standard
}

extension EnvironmentValues {
    public var statusTheme: StatusTheme {
        get { self[StatusThemeKey.self] }
        set { self[StatusThemeKey.self] = newValue }
    }
}

extension View {
    /// 이 아래 화면들이 쓸 색을 바꿉니다.
    public func statusTheme(_ theme: StatusTheme) -> some View {
        environment(\.statusTheme, theme)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}

/// 지금 화면 모드(밝음·어두움)에 맞는 색을 꺼내 오는 도우미
@propertyWrapper
struct Paint: DynamicProperty {
    @Environment(\.statusTheme) private var theme
    @Environment(\.colorScheme) private var scheme

    var wrappedValue: StatusPalette { theme.palette(for: scheme) }
}
