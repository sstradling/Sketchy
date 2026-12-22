import XCTest
import SwiftUI
@testable import Sketchy

/// Builds the render commands `RoughText` would paint for a canvas of `size`.
///
/// The helper uses the view's own drawables and options, then the shared
/// renderer, so a missing `brushProfile` stays on the same path as `RoughView`.
@MainActor
enum RoughTextRenderCommands {
    static func commands(for text: RoughText, in size: CGSize) throws -> [RoughRenderCommand] {
        let generator = Engine().generator(size: size)
        let renderer = SwiftUIRenderer()
        var commands: [RoughRenderCommand] = []
        for drawable in text.drawables {
            let drawing = try XCTUnwrap(
                generator.generate(drawable: drawable, options: text.options),
                "RoughText produced no drawing"
            )
            commands.append(contentsOf: renderer.commands(
                for: drawing,
                options: text.options,
                in: size
            ))
        }
        return commands
    }
}

@MainActor
final class RoughTextBrushProfileTests: XCTestCase {
    private let font = UIFont.systemFont(ofSize: 72, weight: .bold)

    func testUnsetBrushStaysOnTheDefaultStroke() throws {
        let text = letter()
        XCTAssertEqual(text.options.brushProfile, .default)
        XCTAssertFalse(text.options.brushProfile.requiresCustomRendering)

        let plain = try RoughTextRenderCommands.commands(for: text, in: canvas)
        let explicit = try RoughTextRenderCommands.commands(
            for: text.brushProfile(.default),
            in: canvas
        )
        XCTAssertEqual(fingerprint(plain), fingerprint(explicit))
        XCTAssertEqual(text.options, text.brushProfile(.default).options)

        let strokes = plain.filter { command in
            if case .stroke(_, let width) = command.style {
                return width == 8
            }
            return false
        }
        XCTAssertFalse(strokes.isEmpty)
        XCTAssertTrue(strokes.allSatisfy { $0.cap == .round && $0.join == .round })
    }

    func testMarkerProfileFillsGlyphOutlines() throws {
        let text = letter().brushProfile(.marker)
        XCTAssertEqual(text.options.brushProfile.tip, .flat)
        XCTAssertEqual(text.options.brushProfile.cap, .butt)
        XCTAssertEqual(text.options.brushProfile.join, .bevel)
        XCTAssertEqual(text.options.thicknessProfile, .uniform)
        XCTAssertEqual(
            text.options.brushProfile.minimumThickness,
            VariableStrokeWidth.defaultMinimumThickness
        )

        let commands = try RoughTextRenderCommands.commands(for: text, in: canvas)
        XCTAssertFalse(commands.isEmpty)
        XCTAssertTrue(commands.allSatisfy { command in
            if case .fill = command.style { return true }
            return false
        })
        XCTAssertTrue(commands.allSatisfy { $0.fillRule == .evenOdd })
        XCTAssertNotEqual(fingerprint(commands), fingerprint(try commandsOf(letter())))
    }

    func testVariableMarkerKeepsTheClosedGlyphProfile() throws {
        let profile = BrushProfile.marker(
            variation: 0.9,
            minimum: 0.2,
            maximum: 1.6,
            seed: 5
        )
        let text = letter().brushProfile(profile)
        guard case .variable(let width) = text.options.thicknessProfile else {
            return XCTFail("a variable marker should store ThicknessProfile.variable")
        }
        // [0.2, 1.6] is centered on 0.9. Scale 0.05 stores [0.865, 0.935].
        XCTAssertEqual(width.minimum, 0.865, accuracy: 0.0001)
        XCTAssertEqual(width.maximum, 0.935, accuracy: 0.0001)
        XCTAssertEqual(width.taperStart, 0, accuracy: 0.0001)
        XCTAssertEqual(width.taperEnd, 0, accuracy: 0.0001)
        XCTAssertEqual(text.options.brushProfile.minimumThickness, 0.16, accuracy: 0.0001)

        let commands = try RoughTextRenderCommands.commands(for: text, in: canvas)
        let again = try RoughTextRenderCommands.commands(for: text, in: canvas)
        XCTAssertEqual(fingerprint(commands), fingerprint(again))

        let ribbons = commands.filter { $0.fillRule == .winding }
        XCTAssertFalse(ribbons.isEmpty)
        XCTAssertNotEqual(fingerprint(commands), fingerprint(try commandsOf(letter().brushProfile(.marker))))
    }

    func testWidthStopsAfterBrushProfileReplaceOnlyThickness() throws {
        let stopped = letter()
            .brushProfile(.marker(variation: 0.55, seed: 9))
            .widthStops([(0, 3), (0.5, 18), (1, 3)])
        XCTAssertEqual(stopped.options.brushProfile.tip, .flat)
        XCTAssertEqual(stopped.options.brushProfile.cap, .butt)
        XCTAssertEqual(stopped.options.brushProfile.join, .bevel)
        guard case .stops(let stops) = stopped.options.thicknessProfile else {
            return XCTFail("width stops should replace the variable profile")
        }
        XCTAssertEqual(stops.map(\.width), [3, 18, 3])

        let commands = try RoughTextRenderCommands.commands(for: stopped, in: canvas)
        XCTAssertFalse(commands.filter { $0.fillRule == .winding }.isEmpty)
        let markerOnly = letter().brushProfile(.marker(variation: 0.55, seed: 9))
        XCTAssertNotEqual(fingerprint(commands), fingerprint(try commandsOf(markerOnly)))
    }

    func testBrushProfileAfterWidthStopsReplacesTheStops() throws {
        let marker = BrushProfile.marker(variation: 0.55, seed: 9)
        let replaced = letter()
            .widthStops([(0, 4), (1, 16)])
            .brushProfile(marker)
        guard case .variable = replaced.options.thicknessProfile else {
            return XCTFail("a later brush profile replaces width stops")
        }
        XCTAssertEqual(replaced.options.brushProfile, marker)

        let direct = letter().brushProfile(marker)
        XCTAssertEqual(
            fingerprint(try commandsOf(replaced)),
            fingerprint(try commandsOf(direct))
        )
    }

    func testBrushProfileReplacesAnEarlierCapAndJoin() {
        let text = letter()
            .strokeCap(.square)
            .strokeJoin(.miter)
            .brushProfile(.calligraphic)
        XCTAssertEqual(text.options.brushProfile, .calligraphic)
        XCTAssertEqual(text.options.strokeCap, .round)
        XCTAssertEqual(text.options.strokeJoin, .round)
    }

    func testCrayonProfilePaintsTheGlyphOutlines() throws {
        let wax = letter()
            .strokeWidth(6)
            .brushProfile(.crayon(seed: 4))
        XCTAssertEqual(wax.options.brushProfile.crayon?.seed, 4)
        let commands = try RoughTextRenderCommands.commands(for: wax, in: canvas)
        let plain = try commandsOf(letter())
        XCTAssertGreaterThan(commands.count, plain.count)
        XCTAssertTrue(commands.allSatisfy { command in
            if case .fill = command.style { return true }
            return false
        })
    }

    func testGlyphContoursStayOneSubpath() throws {
        let font = UIFont.systemFont(ofSize: 64, weight: .bold)
        let text = RoughText("O", font: font)
            .fill(UIColor.clear)
            .fillStyle(.solid)
            .roughness(0)
            .bowing(0)
            .maxRandomnessOffset(0)
            .seed(3)
        let size = TextPathConverter.typographicSize(for: "O", font: font)
        let drawing = try XCTUnwrap(
            Engine().generator(size: size).generate(drawable: text.drawables[0], options: text.options)
        )
        let operations = drawing.sets.filter { $0.type == .path }.flatMap(\.operations)
        let moves = operations.compactMap { $0 as? Move }.count
        let segments = operations.filter { $0 is BezierCurveTo || $0 is QuadraticCurveTo || $0 is LineTo }.count
        XCTAssertGreaterThan(segments, moves * 3)
        XCTAssertLessThanOrEqual(moves, 8)
    }

    func testStickerSheetStaysPutWhenTheBrushChanges() throws {
        let ink = letter()
        let backed = ink.stickerBacking(width: 12, color: Color.white)
        let inkCommands = try commandsOf(ink)
        let backedCommands = try commandsOf(backed)
        XCTAssertGreaterThan(backedCommands.count, inkCommands.count)
        let sheetCount = backedCommands.count - inkCommands.count
        XCTAssertEqual(
            fingerprint(Array(backedCommands.suffix(inkCommands.count))),
            fingerprint(inkCommands)
        )

        let marker = BrushProfile.marker(variation: 0.8, seed: 4)
        let marked = ink.brushProfile(marker)
        let markedBacked = backed.brushProfile(marker)
        XCTAssertEqual(markedBacked.options.brushProfile, marker)
        XCTAssertEqual(markedBacked.options.stickerBacking?.width, 12)

        let markedInk = try commandsOf(marked)
        let markedSheet = try commandsOf(markedBacked)
        XCTAssertEqual(markedSheet.count - markedInk.count, sheetCount)
        XCTAssertEqual(
            fingerprint(Array(backedCommands.prefix(sheetCount))),
            fingerprint(Array(markedSheet.prefix(sheetCount)))
        )
        XCTAssertEqual(
            fingerprint(Array(markedSheet.suffix(markedInk.count))),
            fingerprint(markedInk)
        )
        XCTAssertNotEqual(fingerprint(markedInk), fingerprint(inkCommands))
    }

    private func letter() -> RoughText {
        RoughText("O", font: font)
            .stroke(UIColor.black)
            .strokeWidth(8)
            .fill(UIColor.clear)
            .fillStyle(.solid)
            .roughness(0)
            .bowing(0)
            .maxRandomnessOffset(0)
            .seed(11)
    }

    private var canvas: CGSize {
        TextPathConverter.typographicSize(for: "O", font: font)
    }

    private func commandsOf(_ text: RoughText) throws -> [RoughRenderCommand] {
        try RoughTextRenderCommands.commands(for: text, in: canvas)
    }

    private func fingerprint(_ commands: [RoughRenderCommand]) -> [CommandFingerprint] {
        commands.map(CommandFingerprint.init)
    }
}

/// Stable geometry of one render command, including path element coordinates.
private struct CommandFingerprint: Equatable {
    enum Kind: Equatable {
        case stroke(CGFloat)
        case fill
    }

    enum Token: Equatable {
        case move(CGPoint)
        case line(CGPoint)
        case quad(CGPoint, CGPoint)
        case cubic(CGPoint, CGPoint, CGPoint)
        case close
    }

    var kind: Kind
    var cap: BrushCap
    var join: BrushJoin
    var miterLimit: CGFloat
    var fillRule: RoughFillRule
    var hasClip: Bool
    var inverseClip: Bool
    var tokens: [Token]

    init(_ command: RoughRenderCommand) {
        switch command.style {
        case .stroke(_, let lineWidth):
            kind = .stroke(lineWidth)
        case .fill:
            kind = .fill
        }
        cap = command.cap
        join = command.join
        miterLimit = command.miterLimit
        fillRule = command.fillRule
        hasClip = command.clipPath != nil
        inverseClip = command.inverseClip
        var tokens: [Token] = []
        command.path.cgPath.applyWithBlock { element in
            let points = element.pointee.points
            switch element.pointee.type {
            case .moveToPoint:
                tokens.append(.move(points[0]))
            case .addLineToPoint:
                tokens.append(.line(points[0]))
            case .addQuadCurveToPoint:
                tokens.append(.quad(points[0], points[1]))
            case .addCurveToPoint:
                tokens.append(.cubic(points[0], points[1], points[2]))
            case .closeSubpath:
                tokens.append(.close)
            @unknown default:
                break
            }
        }
        self.tokens = tokens
    }
}
