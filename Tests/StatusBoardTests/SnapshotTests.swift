#if canImport(SwiftUI)
import XCTest
import SwiftUI
import ImageIO
import StatusRules
@testable import StatusBoard

/// ImageRenderer로 화면을 그림 파일로 만들어 본다. 비어 있지 않은지, 크기가 맞는지, 색이 원칙대로 쓰였는지를 본다.
/// 그림은 `STATUS_BOARD_SHOTS` 폴더(없으면 임시 폴더의 status-board-shots)에 PNG로 남는다.
@MainActor
final class SnapshotTests: XCTestCase {
    private struct Shot {
        let image: CGImage
        let pixels: [UInt8]
    }

    private func folder() -> URL {
        if let path = ProcessInfo.processInfo.environment["STATUS_BOARD_SHOTS"], !path.isEmpty {
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        return FileManager.default.temporaryDirectory.appendingPathComponent("status-board-shots", isDirectory: true)
    }

    private func render(_ name: String, _ status: ServerStatus, scheme: ColorScheme = .light, size: DynamicTypeSize = .large,
                        words: StatusWords = .korean) throws -> Shot {
        let palette = StatusTheme.standard.palette(for: scheme)
        let content = StatusBoardView(status, words: words)
            .padding(16)
            .frame(width: 390)
            .background(palette.background)
            .environment(\.colorScheme, scheme)
            .environment(\.dynamicTypeSize, size)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.cgImage, "\(name): 그림이 만들어지지 않았다")

        let dir = folder()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(name + ".png")
        let destination = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, image, nil)
        XCTAssertTrue(CGImageDestinationFinalize(destination), "\(name): PNG를 쓰지 못했다")

        return Shot(image: image, pixels: Self.pixels(of: image))
    }

    private static func pixels(of image: CGImage) -> [UInt8] {
        let width = image.width, height = image.height
        var data = [UInt8](repeating: 0, count: width * height * 4)
        data.withUnsafeMutableBytes { raw in
            guard let context = CGContext(data: raw.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                          space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return data
    }

    /// 첫 점(배경)과 다른 점의 비율 0~1
    private func inkShare(_ shot: Shot) -> Double {
        let r = Int(shot.pixels[0]), g = Int(shot.pixels[1]), b = Int(shot.pixels[2])
        var different = 0
        for index in stride(from: 0, to: shot.pixels.count, by: 4) {
            if abs(Int(shot.pixels[index]) - r) > 8 || abs(Int(shot.pixels[index + 1]) - g) > 8 || abs(Int(shot.pixels[index + 2]) - b) > 8 {
                different += 1
            }
        }
        return Double(different) / Double(shot.pixels.count / 4)
    }

    /// 그 색(0xRRGGBB)에 가까운 점의 수
    private func count(_ shot: Shot, near hex: UInt32, tolerance: Int = 24) -> Int {
        let target = [Int((hex >> 16) & 0xFF), Int((hex >> 8) & 0xFF), Int(hex & 0xFF)]
        var found = 0
        for index in stride(from: 0, to: shot.pixels.count, by: 4) where shot.pixels[index + 3] == 255 {
            if abs(Int(shot.pixels[index]) - target[0]) <= tolerance && abs(Int(shot.pixels[index + 1]) - target[1]) <= tolerance
                && abs(Int(shot.pixels[index + 2]) - target[2]) <= tolerance { found += 1 }
        }
        return found
    }

    func testLightCalmIsNotBlankAndHasPhoneWidth() throws {
        let shot = try render("light-calm", .sample)
        XCTAssertEqual(shot.image.width, 390 * 2, "폭 390pt x 배율 2")
        XCTAssertGreaterThan(shot.image.height, 700)
        XCTAssertGreaterThan(inkShare(shot), 0.05, "배경 말고 그려진 것이 거의 없다")
    }

    func testCalmUsesNoWarningColors() throws {
        let light = try render("light-calm-colors", .sample)
        XCTAssertEqual(count(light, near: 0x8A5000), 0)
        XCTAssertEqual(count(light, near: 0xB3261E), 0)
        let dark = try render("dark-calm", .sample, scheme: .dark)
        XCTAssertEqual(count(dark, near: 0xF0A94A), 0)
        XCTAssertEqual(count(dark, near: 0xFF8A80), 0)
        XCTAssertGreaterThan(inkShare(dark), 0.05)
    }

    func testUrgentShowsWarningColorsInBothModes() throws {
        let light = try render("light-urgent", .sampleBusy)
        XCTAssertGreaterThan(count(light, near: 0xB3261E), 50)
        let dark = try render("dark-urgent", .sampleBusy, scheme: .dark)
        XCTAssertGreaterThan(count(dark, near: 0xFF8A80), 50)
    }

    func testLargeTextMakesItTallerAndStillRenders() throws {
        let normal = try render("light-calm-normal", .sample)
        let large = try render("light-large-text", .sample, size: .accessibility3)
        XCTAssertEqual(large.image.width, normal.image.width)
        XCTAssertGreaterThan(large.image.height, normal.image.height, "가로 배치가 세로로 쌓여 더 길어져야 한다")
        XCTAssertGreaterThan(inkShare(large), 0.03)
    }

    func testStaleScreenAndEnglishRender() throws {
        XCTAssertGreaterThan(inkShare(try render("light-stale", .sampleStale)), 0.03)
        XCTAssertGreaterThan(inkShare(try render("light-english", .sample, words: .english)), 0.05)
    }

    func testEmptyDrivesAndSeriesStillRender() throws {
        let shot = try render("light-bare", ServerStatus(processorPercent: 5, memoryPercent: 10))
        XCTAssertGreaterThan(shot.image.height, 100)
        XCTAssertGreaterThan(inkShare(shot), 0.02)
    }

    func testOddValuesDoNotCrashRendering() throws {
        let odd = ServerStatus(processorPercent: 180, memoryPercent: -3, memoryUsedGB: .nan, memoryTotalGB: 0,
                               graphics: GraphicsReading(usePercent: .nan, temperatureC: .infinity),
                               drives: [DriveReading(name: "X", freeGB: 5, totalGB: 0)], uptimeHours: .nan)
        XCTAssertGreaterThan(inkShare(try render("light-odd", odd)), 0.02)
    }
}

final class ThemeTests: XCTestCase {
    func testPaletteFollowsScheme() {
        XCTAssertNotEqual(StatusTheme.standard.palette(for: .light).background, StatusTheme.standard.palette(for: .dark).background)
    }

    func testCalmUsesTextColorOnly() {
        let palette = StatusPalette.light
        XCTAssertEqual(palette.tint(.calm), palette.text)
        XCTAssertEqual(palette.tint(.watch), palette.watch)
        XCTAssertEqual(palette.tint(.urgent), palette.urgent)
    }
}
#endif
