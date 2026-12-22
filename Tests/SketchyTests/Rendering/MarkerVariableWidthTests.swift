import XCTest
import SwiftUI
@testable import Sketchy

@MainActor
final class MarkerVariableWidthTests: XCTestCase {
    func testDefaultMarkerFactoryMatchesUniformPreset() {
        let profile = BrushProfile.marker()

        XCTAssertEqual(profile, .marker)
        XCTAssertEqual(profile.tip, .flat)
        XCTAssertEqual(profile.cap, .butt)
        XCTAssertEqual(profile.join, .bevel)
        XCTAssertEqual(profile.thicknessProfile, .uniform)
        XCTAssertEqual(BrushProfile.marker(variation: 0, seed: 99), .marker)
        XCTAssertEqual(BrushProfile.marker(minimum: 1, maximum: 1), .marker)
        XCTAssertEqual(BrushProfile.marker.minimumThickness, VariableStrokeWidth.defaultMinimumThickness)
    }

    func testMarkerFactoryKeepsTheFlatTip() {
        let profile = BrushProfile.marker(variation: 0.35, taperStart: 0.1, seed: 4)

        XCTAssertEqual(profile.tip, .flat)
        XCTAssertEqual(profile.cap, .butt)
        XCTAssertEqual(profile.join, .bevel)
        guard case .variable(let width) = profile.thicknessProfile else {
            return XCTFail("expected a variable thickness profile")
        }
        XCTAssertEqual(width.seed, 4)
        XCTAssertEqual(width.taperStart, 0.1, accuracy: 0.0001)
    }

    func testVariationStaysInsideDerivedBounds() {
        let width = VariableStrokeWidth(variation: 0.4, seed: 7)
        XCTAssertEqual(width.minimum, 0.6, accuracy: 0.0001)
        XCTAssertEqual(width.maximum, 1.4, accuracy: 0.0001)

        let samples = samples(of: width)
        assertWithin(samples, minimum: 0.6, maximum: 1.4)
        XCTAssertGreaterThan(samples.max()! - samples.min()!, 0.15)
    }

    func testExplicitBoundsContainTheBodyAndSwapWhenReversed() {
        let width = VariableStrokeWidth(minimum: 1.5, maximum: 0.4, seed: 3)
        XCTAssertEqual(width.minimum, 0.4, accuracy: 0.0001)
        XCTAssertEqual(width.maximum, 1.5, accuracy: 0.0001)
        XCTAssertEqual(width.amount, 1, accuracy: 0.0001)

        let scaled = VariableStrokeWidth(variation: 0.5, minimum: 0.2, maximum: 1.8, seed: 3)
        let samples = samples(of: scaled)
        assertWithin(samples, minimum: scaled.minimum, maximum: scaled.maximum)
        let fullSpan = scaled.maximum - scaled.minimum
        XCTAssertLessThan(samples.max()! - samples.min()!, fullSpan * 0.5 + 0.02)
    }

    func testSameSeedRepeatsAndADifferentSeedDiverges() {
        let first = samples(of: VariableStrokeWidth(variation: 0.45, seed: 11))
        let second = samples(of: VariableStrokeWidth(variation: 0.45, seed: 11))
        let other = samples(of: VariableStrokeWidth(variation: 0.45, seed: 12))

        XCTAssertEqual(first, second)
        XCTAssertNotEqual(first, other)
    }

    func testTaperReachesZeroWhileTheBodyStaysInsideBounds() {
        let width = VariableStrokeWidth(
            variation: 0.25,
            taperStart: 0.2,
            taperEnd: 0.2,
            seed: 5
        )

        XCTAssertEqual(width.multiplier(at: 0), 0, accuracy: 0.0001)
        XCTAssertEqual(width.multiplier(at: 1), 0, accuracy: 0.0001)

        let samples = samples(of: width)
        assertWithin(samples, minimum: 0, maximum: width.maximum)

        let body = stride(from: 0.25, through: 0.75, by: 0.05).map { width.multiplier(at: $0) }
        assertWithin(body, minimum: width.minimum, maximum: width.maximum)
    }

    func testPressureCurveIsPreservedWithoutVariation() {
        let curve: [CGFloat] = [0.2, 1.0, 0.4]
        let width = VariableStrokeWidth(pressure: curve, seed: 8)
        let profile = ThicknessProfile.pressure(curve)

        for t in stride(from: 0.0, through: 1.0, by: 0.125) {
            XCTAssertEqual(
                width.multiplier(at: t),
                profile.multiplier(at: t),
                accuracy: 0.0001,
                "pressure at \(t)"
            )
        }

        let marker = BrushProfile.marker(pressure: curve, seed: 8)
        guard case .variable = marker.thicknessProfile else {
            return XCTFail("pressure should select the variable profile")
        }
    }

    func testPressureAndVariationStayWithinTheRequestedMaximum() {
        let width = VariableStrokeWidth(
            variation: 0.2,
            minimum: 0.5,
            maximum: 1.2,
            pressure: [0.5, 2.0, 0.25],
            seed: 6
        )
        assertWithin(samples(of: width), minimum: 0.5, maximum: 1.2)
    }

    func testNegativeVariationClampsToTheUniformMarker() {
        XCTAssertEqual(BrushProfile.marker(variation: -0.4, seed: 1), .marker)
        XCTAssertFalse(VariableStrokeWidth(variation: -1).changesWidth)
    }

    func testOutlineOfTheDefaultMarkerIsUnchanged() {
        let uniform = outline(profile: .marker)
        let factory = outline(profile: .marker())
        XCTAssertEqual(points(in: uniform), points(in: factory))
    }

    func testOutlineWidthsStayInsideTheMaximumAndRepeatPerSeed() {
        let profile = BrushProfile.marker(variation: 0.45, seed: 21)
        guard case .variable(let width) = profile.thicknessProfile else {
            return XCTFail("variation should store a variable profile")
        }
        let again = BrushProfile.marker(variation: 0.45, seed: 21)
        let other = BrushProfile.marker(variation: 0.45, seed: 22)

        let first = points(in: outline(profile: profile))
        let second = points(in: outline(profile: again))
        let diverged = points(in: outline(profile: other))
        XCTAssertEqual(first, second)
        XCTAssertNotEqual(first, diverged)

        let halfMaximum = 20 * width.maximum / 2
        for point in first {
            XCTAssertLessThanOrEqual(abs(point.y - 80), halfMaximum + 0.01)
        }

        // Angle 0 keeps a horizontal line at the full width. A vertical line
        // is the thin axis, so the swell shows there and the floor still holds.
        let uniformHeight = verticalOutline(profile: .marker).boundingRect.width
        let variedHeight = verticalOutline(profile: profile).boundingRect.width
        XCTAssertGreaterThan(variedHeight, uniformHeight)
        XCTAssertLessThanOrEqual(variedHeight, 20 * width.maximum + 0.5)
    }

    func testMarkerFloorKeepsAHorizontalBarAndATaperAboveTheMinimum() {
        let stroke: CGFloat = 20
        let floor = stroke * VariableStrokeWidth.defaultMinimumThickness
        // Angle 0 keeps a horizontal stroke at the full width. The thin axis
        // is vertical, where the flat tip is roundness 0.2.
        let horizontal = outline(profile: .marker).boundingRect.height
        XCTAssertGreaterThan(horizontal, floor + 4)
        let vertical = verticalOutline(profile: .marker).boundingRect.width
        XCTAssertGreaterThanOrEqual(vertical, floor - 0.05)
        XCTAssertLessThan(vertical, stroke * 0.35)

        let tapered = BrushProfile.marker(
            variation: 1,
            minimum: 0.25,
            maximum: 1.45,
            taperStart: 0.2,
            taperEnd: 0.2,
            seed: 19
        )
        let path = StrokeToFillConverter.convert(
            operations: [
                Move(data: [0, 80]),
                LineTo(data: [240, 80])
            ],
            baseWidth: stroke,
            profile: tapered
        )
        let drawn = points(in: path)
        let end = drawn.filter { $0.x > 236 }
        XCTAssertFalse(end.isEmpty)
        let endSpread = (end.map(\.y).max() ?? 0) - (end.map(\.y).min() ?? 0)
        XCTAssertGreaterThanOrEqual(endSpread, floor - 0.05)
    }

    func testDirectVariableStrokeWidthKeepsTheFullSpan() {
        let width = VariableStrokeWidth(variation: 0.4, seed: 7)
        XCTAssertEqual(width.minimum, 0.6, accuracy: 0.0001)
        XCTAssertEqual(width.maximum, 1.4, accuracy: 0.0001)
        XCTAssertEqual(BrushProfile().minimumThickness, 0)
    }

    func testOpenVariableMarkerFillsWithWindingAndTheUniformMarkerDoesNot() {
        let open = brushCommands(profile: .marker(variation: 0.4, seed: 3), closed: false)
        let uniform = brushCommands(profile: .marker, closed: false)
        let closed = brushCommands(profile: .marker(variation: 0.4, seed: 3), closed: true)

        XCTAssertEqual(open.first?.fillRule, .winding)
        XCTAssertEqual(uniform.first?.fillRule, .evenOdd)
        XCTAssertEqual(closed.first?.fillRule, .winding)
        XCTAssertNotEqual(
            points(in: closed.first?.path ?? SwiftUI.Path()),
            points(in: brushCommands(profile: .marker, closed: true).first?.path ?? SwiftUI.Path())
        )
    }

    func testMinimumAndMaximumClampToANonNegativeRange() {
        let reversed = VariableStrokeWidth(minimum: -2, maximum: 1.4, seed: 2)
        XCTAssertEqual(reversed.minimum, 0, accuracy: 0.0001)
        XCTAssertEqual(reversed.maximum, 1.4, accuracy: 0.0001)
        assertWithin(samples(of: reversed), minimum: 0, maximum: 1.4)

        let bothNegative = VariableStrokeWidth(minimum: -4, maximum: -1, seed: 2)
        XCTAssertEqual(bothNegative.minimum, 0, accuracy: 0.0001)
        XCTAssertEqual(bothNegative.maximum, 0, accuracy: 0.0001)
        XCTAssertEqual(bothNegative.multiplier(at: 0.4), 0, accuracy: 0.0001)
    }

    func testMarkerDefaultsUseWavelengthAndSlew() {
        guard case .variable(let width) = BrushProfile.marker(variation: 0.4, seed: 6).thicknessProfile else {
            return XCTFail("variation should store a variable profile")
        }
        XCTAssertEqual(width.wavelength, VariableStrokeWidth.defaultWavelength)
        XCTAssertEqual(width.maxSlew, VariableStrokeWidth.defaultMaxSlew)
        XCTAssertEqual(width.frequency, 3, accuracy: 0.0001)
        XCTAssertEqual(VariableStrokeWidth.markerVarianceScale, 0.05, accuracy: 0.0001)
        // variation 0.4 resolves to [0.6, 1.4]. The marker keeps 0.05 of that
        // deviation from the center, so the stored span is [0.98, 1.02].
        XCTAssertEqual(width.minimum, 0.98, accuracy: 0.0001)
        XCTAssertEqual(width.maximum, 1.02, accuracy: 0.0001)
        XCTAssertEqual(width.taperStart, 0, accuracy: 0.0001)
        XCTAssertEqual(width.taperEnd, 0, accuracy: 0.0001)
        XCTAssertEqual(
            BrushProfile.marker(variation: 0.4, seed: 6).minimumThickness,
            VariableStrokeWidth.defaultMinimumThickness
        )

        guard case .variable(let previous) = BrushProfile.marker(
            variation: 0.4,
            seed: 6,
            frequency: 3,
            wavelength: nil,
            maxSlew: .infinity
        ).thicknessProfile else {
            return XCTFail("an explicit unlimited marker should still be variable")
        }
        XCTAssertNil(previous.wavelength)
        XCTAssertTrue(previous.maxSlew.isInfinite)
        XCTAssertEqual(previous.multiplier(at: 0.35), width.multiplier(at: 0.35), accuracy: 0.0001)
    }

    func testWavelengthKeepsAShortContourQuieterThanPerContourFrequency() {
        let length: CGFloat = 36
        let limited = VariableStrokeWidth(
            variation: 1,
            minimum: 0.25,
            maximum: 1.6,
            seed: 4,
            wavelength: VariableStrokeWidth.defaultWavelength,
            maxSlew: VariableStrokeWidth.defaultMaxSlew
        )
        let packed = VariableStrokeWidth(
            variation: 1,
            minimum: 0.25,
            maximum: 1.6,
            seed: 4,
            frequency: 3,
            wavelength: nil,
            maxSlew: .infinity
        )
        XCTAssertLessThan(span(of: limited, arcLength: length), span(of: packed, arcLength: length) * 0.55)
        assertWithin(arcSamples(of: limited, arcLength: length), minimum: limited.minimum, maximum: limited.maximum)
        assertWithin(arcSamples(of: packed, arcLength: length), minimum: packed.minimum, maximum: packed.maximum)
    }

    func testSlewLimitStillLetsATaperReachAPoint() {
        let profile = BrushProfile.marker(
            variation: 1,
            minimum: 0.25,
            maximum: 1.45,
            taperStart: 0.12,
            taperEnd: 0.16,
            seed: 19,
            minimumThickness: 0
        )
        let path = StrokeToFillConverter.convert(
            operations: [
                Move(data: [24, 100]),
                LineTo(data: [168, 100])
            ],
            baseWidth: 18,
            profile: profile
        )
        let drawn = points(in: path)
        let end = drawn.filter { $0.x > 164 }
        let middle = drawn.filter { $0.x > 80 && $0.x < 110 }
        XCTAssertFalse(end.isEmpty)
        XCTAssertFalse(middle.isEmpty)
        let endSpread = (end.map(\.y).max() ?? 0) - (end.map(\.y).min() ?? 0)
        let middleSpread = (middle.map(\.y).max() ?? 0) - (middle.map(\.y).min() ?? 0)
        XCTAssertLessThan(endSpread, 2)
        XCTAssertGreaterThan(middleSpread, 8)
    }

    func testSlewLimitStopsANeighboringSampleFromJumping() {
        let points = (0..<5).map { CGPoint(x: CGFloat($0) * 10, y: 0) }
        let spike: [CGFloat] = [2, 2, 14, 14, 2]
        let limited = WidthSlew.limit(spike, points: points, closed: false, maxDeltaPerPoint: 0.3)
        XCTAssertEqual(WidthSlew.limit(spike, points: points, closed: false, maxDeltaPerPoint: .infinity), spike)
        for index in 1..<limited.count {
            XCTAssertLessThanOrEqual(abs(limited[index] - limited[index - 1]), 0.3 * 10 + 0.0001)
        }
        XCTAssertLessThan(limited.max() ?? 0, spike.max() ?? 0)
    }

    func testUnlimitedVariableOutlineMatchesTheUnsmoothedProfile() {
        let unlimited = BrushProfile.marker(
            variation: 0.45,
            seed: 21,
            frequency: 3,
            wavelength: nil,
            maxSlew: .infinity
        )
        let again = BrushProfile.marker(
            variation: 0.45,
            seed: 21,
            frequency: 3,
            wavelength: nil,
            maxSlew: .infinity
        )
        XCTAssertEqual(points(in: outline(profile: unlimited)), points(in: outline(profile: again)))

        let limited = BrushProfile.marker(variation: 0.45, seed: 21)
        let short = StrokeToFillConverter.convert(
            operations: square(side: 28),
            baseWidth: 8,
            profile: limited
        )
        let packed = StrokeToFillConverter.convert(
            operations: square(side: 28),
            baseWidth: 8,
            profile: BrushProfile.marker(
                variation: 0.45,
                seed: 21,
                frequency: 3,
                wavelength: nil,
                maxSlew: .infinity
            )
        )
        XCTAssertNotEqual(points(in: short), points(in: packed))
    }

    func testOptionsCacheHashIncludesTheVariableMarker() {
        var uniform = Options()
        uniform.brushProfile = .marker
        var varied = Options()
        varied.brushProfile = .marker(variation: 0.3, seed: 2)
        XCTAssertNotEqual(uniform.cacheHash, varied.cacheHash)
    }

    private func arcSamples(of width: VariableStrokeWidth, arcLength: CGFloat, count: Int = 32) -> [CGFloat] {
        (0..<count).map { index in
            width.multiplier(at: CGFloat(index) / CGFloat(count - 1), arcLength: arcLength)
        }
    }

    private func span(of width: VariableStrokeWidth, arcLength: CGFloat) -> CGFloat {
        let values = arcSamples(of: width, arcLength: arcLength)
        return (values.max() ?? 0) - (values.min() ?? 0)
    }

    private func square(side: CGFloat) -> [Sketchy.Operation] {
        [
            Move(data: [10, 10]),
            LineTo(data: [10 + Float(side), 10]),
            LineTo(data: [10 + Float(side), 10 + Float(side)]),
            LineTo(data: [10, 10 + Float(side)]),
            Close()
        ]
    }

    private func samples(of width: VariableStrokeWidth, count: Int = 64) -> [CGFloat] {
        (0..<count).map { index in
            width.multiplier(at: CGFloat(index) / CGFloat(count - 1))
        }
    }

    private func assertWithin(
        _ samples: [CGFloat],
        minimum: CGFloat,
        maximum: CGFloat,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        for sample in samples {
            XCTAssertGreaterThanOrEqual(sample, minimum - 0.0001, file: file, line: line)
            XCTAssertLessThanOrEqual(sample, maximum + 0.0001, file: file, line: line)
        }
    }

    private func brushCommands(profile: BrushProfile, closed: Bool) -> [RoughRenderCommand] {
        var operations: [Sketchy.Operation] = [
            Move(data: [10, 10]),
            LineTo(data: [80, 10])
        ]
        if closed {
            operations.append(LineTo(data: [80, 60]))
            operations.append(LineTo(data: [10, 60]))
            operations.append(Close())
        }
        var options = Options()
        options.brushProfile = profile
        options.strokeWidth = 12
        let pathSet = OperationSet(type: .path, operations: operations, path: nil, size: nil)
        let drawing = Drawing(shape: "line", sets: [pathSet], options: options)
        return SwiftUIRenderer().commands(for: drawing, options: options, in: CGSize(width: 120, height: 80))
    }

    private func verticalOutline(profile: BrushProfile) -> SwiftUI.Path {
        let operations: [Sketchy.Operation] = [
            Move(data: [80, 0]),
            LineTo(data: [80, 240])
        ]
        return StrokeToFillConverter.convert(
            operations: operations,
            baseWidth: 20,
            profile: profile
        )
    }

    private func outline(profile: BrushProfile) -> SwiftUI.Path {
        let operations: [Sketchy.Operation] = [
            Move(data: [0, 80]),
            LineTo(data: [240, 80])
        ]
        return StrokeToFillConverter.convert(
            operations: operations,
            baseWidth: 20,
            profile: profile
        )
    }

    private func points(in path: SwiftUI.Path) -> [CGPoint] {
        var collected: [CGPoint] = []
        path.forEach { element in
            switch element {
            case .move(let point):
                collected.append(point)
            case .line(let point):
                collected.append(point)
            case .quadCurve(let point, let control):
                collected.append(control)
                collected.append(point)
            case .curve(let point, let control1, let control2):
                collected.append(control1)
                collected.append(control2)
                collected.append(point)
            case .closeSubpath:
                break
            }
        }
        return collected
    }
}
