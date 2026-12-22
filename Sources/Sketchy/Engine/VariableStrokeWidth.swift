//
//  VariableStrokeWidth.swift
//  Sketchy
//
//  Seeded along-stroke width for the marker brush.
//  The lattice hash is the splitmix mix from the earlier width-jitter draft,
//  indexed by normalized position so it lives on `ThicknessProfile`.
//

import CoreGraphics
import Foundation

/// Width multiplier along one open stroke.
///
/// Values are fractions of `strokeWidth`. `ThicknessProfile` already tapers
/// and interpolates pressure. This type adds a seeded wobble and keeps the
/// result inside a minimum and maximum.
///
/// `wavelength`, when set, is the noise cycle in points, so a short glyph
/// contour does not receive as many swings as a long stroke. `nil` uses
/// `frequency`, which counts cycles along that one contour. `maxSlew` is the
/// fastest the multiplier may change per point of arc length. `.infinity`
/// leaves neighboring samples unsmoothed.
///
/// `BrushProfile.marker()` with the default arguments is the uniform marker.
/// A non-zero `variation`, an explicit bound, a taper, or a pressure curve
/// builds `ThicknessProfile.variable`.
///
/// A closed contour keeps this profile. The renderer blends the end of the
/// loop back to the width at the start so the join does not step.
///
/// `.stops` is a different profile. It does not multiply this noise: a brush
/// stores one thickness profile, and `.widthStops` replaces `.variable`. The
/// brush tip still runs on whichever width that profile produces.
public struct VariableStrokeWidth: Equatable, Hashable, Sendable {
    /// Fraction of `[minimum, maximum]` used by the noise, centered on the span.
    /// `1` uses the whole span. `0` leaves the body at multiplier 1.
    public private(set) var amount: CGFloat

    /// Lowest body multiplier. Taper may go below this, down to 0.
    public private(set) var minimum: CGFloat

    /// Highest multiplier. Noise, pressure, and taper never exceed it.
    public private(set) var maximum: CGFloat

    /// Length of the start taper as a fraction of the stroke, 0...1.
    public private(set) var taperStart: CGFloat

    /// Length of the end taper as a fraction of the stroke, 0...1.
    public private(set) var taperEnd: CGFloat

    /// Pressure multipliers, interpolated the same way as `ThicknessProfile.pressure`.
    /// Empty means no pressure shaping.
    public private(set) var pressure: [CGFloat]

    /// Repeats the same wobble. Any `UInt64` is valid, including 0.
    public private(set) var seed: UInt64

    /// Noise cycles from the start of the stroke to the end when `wavelength` is nil.
    /// Clamped to at least 0.5.
    public private(set) var frequency: CGFloat

    /// Points per noise cycle. `nil` uses `frequency` over the whole subpath.
    ///
    /// A set value replaces `frequency` once the stroke length is known. Short
    /// contours then change more slowly than long ones. Clamped to at least 8
    /// when set. The direct initializer defaults to `nil`. `BrushProfile.marker`
    /// defaults to `defaultWavelength`.
    public private(set) var wavelength: CGFloat?

    /// Maximum change in the width multiplier per point of arc length.
    ///
    /// `.infinity` does not smooth neighboring samples. A finite value is
    /// applied to the noisy body after the brush tip, and the taper is applied
    /// after that, so a corner cannot jump from thick to thin and the ends can
    /// still reach a point. Negative values clamp to 0.
    /// The direct initializer defaults to `.infinity`. `BrushProfile.marker`
    /// defaults to `defaultMaxSlew`.
    public private(set) var maxSlew: CGFloat

    /// Cycle length `BrushProfile.marker` uses when `wavelength` is omitted.
    ///
    /// A glyph contour is often shorter than this, so the noise barely turns
    /// over one letter. A long open stroke still gets a slow swell.
    public static let defaultWavelength: CGFloat = 240

    /// Slew `BrushProfile.marker` uses when `maxSlew` is omitted.
    ///
    /// The multiplier may change by this much per point of travel. At
    /// `strokeWidth` 12 that is under a fifth of a point of width per point,
    /// so a corner cannot snap from thick to thin.
    public static let defaultMaxSlew: CGFloat = 0.015

    /// Fraction of the resolved span `BrushProfile.marker` keeps.
    ///
    /// `0.05` keeps a twentieth of the deviation from the center of
    /// `[minimum, maximum]`. A direct `VariableStrokeWidth` does not apply this scale.
    public static let markerVarianceScale: CGFloat = 0.05

    /// Painted-width floor `BrushProfile.marker` uses, as a fraction of `strokeWidth`.
    ///
    /// Applied after the flat tip and the taper. With tip angle 0, a vertical
    /// stroke is `roundness` 0.2 of the width it receives, and a horizontal
    /// stroke stays the full width. `0.16` sits under that nominal vertical
    /// width, so the marker keeps its contrast, and it stops a low body
    /// sample or a tapered end from collapsing. `0` disables the floor.
    public static let defaultMinimumThickness: CGFloat = 0.16

    /// Creates a width profile.
    ///
    /// - Parameters:
    ///   - variation: Wander as a fraction of `strokeWidth` when `minimum` and
    ///     `maximum` are omitted. `0.35` keeps the noisy body in `[0.65, 1.35]`.
    ///     Clamped to `0...1`. Default 0.
    ///   - minimum: Lower body multiplier. Omitted with `variation` becomes
    ///     `1 - variation`. When both bounds are set and `variation` is 0, the
    ///     noise uses the whole span.
    ///   - maximum: Upper multiplier. Omitted with `variation` becomes
    ///     `1 + variation`.
    ///   - taperStart: How far along the stroke the start thins to a point. Default 0.
    ///   - taperEnd: How far from the end the stroke thins to a point. Default 0.
    ///   - pressure: Pressure multipliers along the stroke. Multiplied by the
    ///     noisy body. Empty skips pressure. Default empty.
    ///   - seed: Stable noise seed. Default 1.
    ///   - frequency: Noise cycles along the stroke when `wavelength` is nil. Default 3.
    ///   - wavelength: Points per noise cycle. `nil` keeps `frequency`. Default nil.
    ///   - maxSlew: Maximum multiplier change per point of arc length. `.infinity` is unsmoothed. Default `.infinity`.
    public init(
        variation: CGFloat = 0,
        minimum: CGFloat? = nil,
        maximum: CGFloat? = nil,
        taperStart: CGFloat = 0,
        taperEnd: CGFloat = 0,
        pressure: [CGFloat] = [],
        seed: UInt64 = 1,
        frequency: CGFloat = 3,
        wavelength: CGFloat? = nil,
        maxSlew: CGFloat = .infinity
    ) {
        let variation = min(1, max(0, variation))
        let explicitBounds = minimum != nil || maximum != nil
        let resolved: (low: CGFloat, high: CGFloat, amount: CGFloat)

        if explicitBounds || variation > 0 {
            let lower = minimum ?? (1 - variation)
            let upper = maximum ?? (1 + variation)
            let low = max(0, min(lower, upper))
            let high = max(low, max(lower, upper))
            // Bounds already describe the span. `variation` then scales that
            // span. Variation alone is the span, so the noise uses all of it.
            let amount: CGFloat = explicitBounds ? (variation > 0 ? variation : 1) : 1
            resolved = (low, high, amount)
        } else if !pressure.isEmpty || taperStart > 0 || taperEnd > 0 {
            let peak = pressure.max() ?? 1
            resolved = (0, max(1, peak), 0)
        } else {
            resolved = (1, 1, 0)
        }

        self.amount = resolved.amount
        self.minimum = resolved.low
        self.maximum = resolved.high
        self.taperStart = min(1, max(0, taperStart))
        self.taperEnd = min(1, max(0, taperEnd))
        self.pressure = pressure
        self.seed = seed
        self.frequency = max(0.5, frequency)
        self.wavelength = wavelength.map { max(8, $0) }
        self.maxSlew = maxSlew < 0 ? 0 : maxSlew
    }

    /// Same span pulled toward its center.
    ///
    /// `scale` `1` leaves `[minimum, maximum]`. `0.5` halves the deviation
    /// from the center, and `amount` still selects the same fraction of the
    /// new span. The center stays put. `minimum` stays at least 0.
    func scaledVariance(_ scale: CGFloat) -> VariableStrokeWidth {
        let scale = min(1, max(0, scale))
        guard amount > 0, maximum > minimum, scale < 1 else { return self }
        let center = (minimum + maximum) / 2
        let usedHalf = (maximum - minimum) / 2 * min(amount, 1) * scale
        let storedHalf = usedHalf / min(amount, 1)
        var copy = self
        copy.minimum = max(0, center - storedHalf)
        copy.maximum = max(copy.minimum, center + storedHalf)
        return copy
    }

    /// Same wobble with a different seed.
    ///
    /// Watercolor uses this when `Options.seed` replaces a default style seed.
    /// The marker factory does not call it, so an existing marker seed stays put.
    func with(seed: UInt64) -> VariableStrokeWidth {
        var copy = self
        copy.seed = seed
        return copy
    }

    /// True when the multiplier is not identically 1.
    var changesWidth: Bool {
        if taperStart > 0 || taperEnd > 0 || !pressure.isEmpty {
            return true
        }
        if amount <= 0 {
            return false
        }
        return abs(minimum - 1) > 0.000_001 || abs(maximum - 1) > 0.000_001
    }

    /// Thickness multiplier at `t`, from 0 at the start to 1 at the end.
    ///
    /// Uses `frequency` cycles along the stroke, even when `wavelength` is set.
    /// The renderer calls `multiplier(at:arcLength:)` so a set wavelength can
    /// count cycles in points. Without a taper the result stays in
    /// `[minimum, maximum]`. A taper may fall to 0 and still does not exceed
    /// `maximum`.
    public func multiplier(at t: CGFloat) -> CGFloat {
        evaluated(at: t, cycles: frequency)
    }

    /// Noise and pressure at `t`, before the taper ramp.
    ///
    /// The renderer slews this width, then multiplies by `taperFactor(at:)`.
    /// The taper can still reach a point when `maxSlew` would otherwise
    /// hold the stroke open.
    func multiplierWithoutTaper(at t: CGFloat, arcLength: CGFloat) -> CGFloat {
        untapered(at: t, cycles: cycleCount(arcLength: arcLength))
    }

    /// Taper multiplier in `0...1`. `1` when both tapers are 0.
    func taperFactor(at t: CGFloat) -> CGFloat {
        let clampedT = min(1, max(0, t))
        guard taperStart > 0 || taperEnd > 0 else { return 1 }
        return min(
            ThicknessProfile.taperIn(start: taperStart).multiplier(at: clampedT),
            ThicknessProfile.taperOut(end: taperEnd).multiplier(at: clampedT)
        )
    }

    /// Thickness multiplier using the stroke's arc length.
    ///
    /// A set `wavelength` replaces `frequency`: the cycle count is
    /// `arcLength / wavelength`. `nil` matches `multiplier(at:)`.
    ///
    /// - Parameters:
    ///   - t: Position from 0 at the start to 1 at the end.
    ///   - arcLength: Length of this subpath in points.
    public func multiplier(at t: CGFloat, arcLength: CGFloat) -> CGFloat {
        evaluated(at: t, cycles: cycleCount(arcLength: arcLength))
    }

    /// Cycles along this subpath. A set wavelength uses the arc length.
    private func cycleCount(arcLength: CGFloat) -> CGFloat {
        if let wavelength, wavelength > 0 {
            return max(0, arcLength) / wavelength
        }
        return frequency
    }

    /// Clamps `body * pressure * taper` into the stored range.
    private func evaluated(at t: CGFloat, cycles: CGFloat) -> CGFloat {
        let shaped = untapered(at: t, cycles: cycles)
        let raw = shaped * taperFactor(at: t)
        let floor: CGFloat = (taperStart > 0 || taperEnd > 0) ? 0 : minimum
        return min(maximum, max(floor, raw))
    }

    /// Noise and pressure, clamped to `[minimum, maximum]`, with no taper.
    private func untapered(at t: CGFloat, cycles: CGFloat) -> CGFloat {
        let clampedT = min(1, max(0, t))
        let body = noisyBody(at: clampedT, cycles: cycles)
        let pressureValue = pressure.isEmpty
            ? 1
            : ThicknessProfile.pressure(pressure).multiplier(at: clampedT)
        return min(maximum, max(minimum, body * pressureValue))
    }

    /// Noisy body before pressure and taper. `1` when `amount` is 0.
    private func noisyBody(at t: CGFloat, cycles: CGFloat) -> CGFloat {
        guard amount > 0 else { return 1 }
        guard maximum > minimum else { return minimum }
        let noise = Self.signedNoise(at: t * cycles, seed: seed)
        let center = (minimum + maximum) / 2
        let half = (maximum - minimum) / 2
        return center + noise * half * min(amount, 1)
    }

    /// 1-D value noise in `[-1, 1]`, smooth between lattice points.
    private static func signedNoise(at x: CGFloat, seed: UInt64) -> CGFloat {
        let noise = valueNoise1D(at: Float(x), seed: seed)
        return CGFloat(noise * 2 - 1)
    }

    /// Hashes integer lattice points into `[0, 1]` and smoothsteps between them.
    private static func valueNoise1D(at x: Float, seed: UInt64) -> Float {
        let i = floor(x)
        let fraction = x - i
        let fade = fraction * fraction * (3 - 2 * fraction)
        let left = hash(Int64(i), seed: seed)
        let right = hash(Int64(i) + 1, seed: seed)
        return left + (right - left) * fade
    }

    /// Splitmix mix of `(seed, lattice index)` mapped into `[0, 1)`.
    private static func hash(_ index: Int64, seed: UInt64) -> Float {
        var z = seed &+ UInt64(bitPattern: index) &* 0x9E3779B97F4A7C15
        z = (z ^ (z &>> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z &>> 27)) &* 0x94D049BB133111EB
        z = z ^ (z &>> 31)
        return Float(z >> 40) / Float(1 << 24)
    }
}

/// Limits how fast a sequence of widths may change along a polyline.
///
/// `StrokeToFillConverter` runs this after the brush tip, so a corner cannot
/// jump from a wide sample to a thin one. `.infinity` returns `values`.
enum WidthSlew {
    static func limit(
        _ values: [CGFloat],
        points: [CGPoint],
        closed: Bool,
        maxDeltaPerPoint: CGFloat
    ) -> [CGFloat] {
        guard values.count == points.count, values.count > 1, maxDeltaPerPoint.isFinite else {
            return values
        }
        let capPerPoint = max(0, maxDeltaPerPoint)

        func step(_ current: CGFloat, toward target: CGFloat, ds: CGFloat) -> CGFloat {
            let cap = capPerPoint * max(0, ds)
            if target > current {
                return min(target, current + cap)
            }
            return max(target, current - cap)
        }

        func distance(_ start: Int, _ end: Int) -> CGFloat {
            let from = points[start]
            let to = points[end]
            return hypot(to.x - from.x, to.y - from.y)
        }

        var forward = values
        for index in 1..<values.count {
            forward[index] = step(forward[index - 1], toward: values[index], ds: distance(index - 1, index))
        }
        if closed {
            let last = values.count - 1
            forward[0] = step(forward[last], toward: forward[0], ds: distance(last, 0))
            for index in 1..<values.count {
                forward[index] = step(forward[index - 1], toward: forward[index], ds: distance(index - 1, index))
            }
        }

        var backward = forward
        for index in stride(from: values.count - 2, through: 0, by: -1) {
            backward[index] = step(backward[index + 1], toward: forward[index], ds: distance(index, index + 1))
        }
        if closed {
            let last = values.count - 1
            backward[last] = step(backward[0], toward: backward[last], ds: distance(last, 0))
        }
        return backward
    }
}
