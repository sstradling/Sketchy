import SwiftUI
import XCTest
@testable import Sketchy

/// Wordmark of width stops, the previous unlimited marker, and the limited marker.
///
/// Skipped unless `BRUSH_PREVIEW=1` (or `TEST_RUNNER_BRUSH_PREVIEW=1`) is in
/// the test process environment. Writes one PNG under `BRUSH_PREVIEW_OUTPUT`.
@MainActor
final class RoughTextBrushPreviewTests: XCTestCase {
    func testRenderSlapDuckBrushComparison() throws {
        guard previewsEnabled() else {
            throw XCTSkip("Set BRUSH_PREVIEW=1 to write the RoughText brush preview.")
        }
        let font = try XCTUnwrap(FredokaFixture.font(size: 68), "Fredoka SemiBold did not load")
        let measured = TextPathConverter.typographicSize(for: "SlapDuck", font: font)
        let cell = CGSize(width: measured.width + 56, height: measured.height + 64)
        let cardWidth = cell.width * 3 + 28 * 2 + 32 * 2
        let cardHeight = cell.height + 28 + 36 + 28
        let card = comparison(font: font, cell: cell)
            .frame(width: cardWidth, height: cardHeight, alignment: .top)
        let directory = try outputDirectory()
        try write(card, name: "roughtext-slapduck-brush.png", width: cardWidth, height: cardHeight, to: directory)
    }

    private func comparison(font: UIFont, cell: CGSize) -> some View {
        let paper = Color(red: 0.97, green: 0.95, blue: 0.90)
        let ink = Color(red: 0.16, green: 0.13, blue: 0.11)
        return VStack(alignment: .leading, spacing: 16) {
            Text("RoughText  ·  SlapDuck")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(ink.opacity(0.72))
            HStack(alignment: .top, spacing: 32) {
                column(
                    "widthStops",
                    cell: cell,
                    word: word(font: font, ink: ink).widthStops([
                        (0, 3), (0.12, 15), (0.48, 6), (0.78, 16), (1, 4)
                    ])
                )
                column(
                    "marker (previous)",
                    cell: cell,
                    word: word(font: font, ink: ink).brushProfile(.marker(
                        variation: 1,
                        minimum: 0.28,
                        maximum: 1.55,
                        taperStart: 0.07,
                        taperEnd: 0.09,
                        seed: 19,
                        frequency: 3,
                        wavelength: nil,
                        maxSlew: .infinity
                    ))
                )
                column(
                    "marker (limited)",
                    cell: cell,
                    word: word(font: font, ink: ink).brushProfile(.marker(
                        variation: 1,
                        minimum: 0.28,
                        maximum: 1.55,
                        taperStart: 0.07,
                        taperEnd: 0.09,
                        seed: 19
                    ))
                )
            }
        }
        .padding(28)
        .background(paper)
    }

    private func column<Word: View>(_ title: String, cell: CGSize, word: Word) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .foregroundStyle(Color(red: 0.16, green: 0.13, blue: 0.11).opacity(0.62))
            word
                .frame(width: cell.width, height: cell.height)
        }
    }

    private func word(font: UIFont, ink: Color) -> RoughText {
        RoughText("SlapDuck", font: font)
            .fill(Color(red: 0.95, green: 0.62, blue: 0.16))
            .fillStyle(.solid)
            .stroke(ink)
            .strokeWidth(11)
            .roughness(0.45)
            .bowing(0.35)
            .maxRandomnessOffset(1.2)
            .seed(21)
            .stickerBacking(width: 10, smoothness: 0.65, color: Color.white)
    }

    private func previewsEnabled() -> Bool {
        let environment = ProcessInfo.processInfo.environment
        return environment["BRUSH_PREVIEW"] == "1"
            || environment["TEST_RUNNER_BRUSH_PREVIEW"] == "1"
    }

    private func outputDirectory() throws -> URL {
        let environment = ProcessInfo.processInfo.environment
        let path = environment["BRUSH_PREVIEW_OUTPUT"]
            ?? environment["TEST_RUNNER_BRUSH_PREVIEW_OUTPUT"]
            ?? FileManager.default.temporaryDirectory.appendingPathComponent("roughtext-brush-preview").path
        let url = URL(fileURLWithPath: path, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func write<Content: View>(
        _ content: Content,
        name: String,
        width: CGFloat,
        height: CGFloat,
        to directory: URL
    ) throws {
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        renderer.proposedSize = ProposedViewSize(width: width, height: height)
        renderer.isOpaque = true
        let image = try XCTUnwrap(renderer.uiImage, "No image for \(name)")
        let data = try XCTUnwrap(image.pngData(), "No PNG for \(name)")
        XCTAssertLessThan(data.count, 10 * 1024 * 1024, "\(name) exceeds 10 MB")
        XCTAssertGreaterThan(data.count, 8 * 1024, "\(name) looks empty")
        let url = directory.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)
        NSLog("BRUSH_PREVIEW %@", url.path)
    }
}
