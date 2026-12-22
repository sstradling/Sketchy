# Sketchy API Documentation

> **Optimized for coding agents and LLMs.** This document provides structured, comprehensive API reference for the Sketchy package.

The sample app is `Example/SketchyDemo`. Open `SketchyDemoApp.xcodeproj` and run the `SketchyDemoApp` scheme. It links the local package product `Sketchy`.

## Table of Contents

1. [Quick Start](#quick-start)
2. [Core Types](#core-types)
3. [RoughView API](#roughview-api)
4. [Drawable Types](#drawable-types)
5. [Options Reference](#options-reference)
6. [Fill Styles](#fill-styles)
7. [Interior Shades](#interior-shades)
8. [Text Rendering](#text-rendering)
9. [Brush Profiles](#brush-profiles)
10. [Sticker Backing](#sticker-backing)
11. [Animation](#animation)
12. [Stroke Continuity](#stroke-continuity)
13. [Engine & Caching](#engine--caching)
14. [Common Patterns](#common-patterns)
15. [Troubleshooting](#troubleshooting)

---

## Quick Start

### Minimal Example

```swift
import SwiftUI
import Sketchy

struct ContentView: View {
    var body: some View {
        RoughView()
            .fill(.yellow)
            .stroke(.black)
            .strokeWidth(2)
            .rectangle()
            .frame(width: 200, height: 100)
    }
}
```

### Import Statement

```swift
import Sketchy
```

### Platform Requirements

- **iOS 17.0+**
- **tvOS 17.0+**
- Swift 5.9+

---

## Core Types

### Type Summary Table

| Type | Purpose | Usage |
|------|---------|-------|
| `RoughView` | Main SwiftUI view for rendering rough shapes | Builder pattern with modifiers |
| `Options` | Rendering configuration | Set via modifiers or directly |
| `Drawable` | Protocol for all drawable shapes | Passed to `.draw()` |
| `Point` | 2D coordinate | `Point(x: Float, y: Float)` |
| `Size` | Dimensions | `Size(width: Float, height: Float)` |
| `FillStyle` | Fill pattern enumeration | `.hachure`, `.solid`, etc. |
| `BrushProfile` | Stroke styling configuration | Calligraphic, pen, crayon, opacity, and watercolor |
| `WidthStop` | Absolute stroke width at one position | `position` 0...1, `width` in points |
| `CrayonStyle` | Wax-crayon grain, edge, and seed | Used by `BrushProfile.crayon` |
| `OpacityProfile` | Opacity along a stroke | Uniform, values, stops, or seeded noise |
| `WatercolorStyle` | Wet-wash pigment, rim, and seed | Used by `BrushProfile.watercolor` and `.fillStyle(.watercolor)` |
| `StickerBacking` | Die-cut paper behind a shape | `nil` draws none. Width, smoothness, edge, color, fibers, image |
| `StickerEdge` | Paper edge | `.smooth`, `.fullySmooth()`, or `.torn(StickerTear)` |
| `StickerTear` | Chopped-edge depth, length, jaggedness | Depth `0` follows the backing width |
| `StickerImage` | Image masked by the sheet | Tile, stretch, or fill. Caller supplies a decoded image |
| `NativeStrokeOutline` | Filled outline of a uniform-width stroke | `NativeStrokeOutline.path(from:width:cap:join:miterLimit:)` |
| `AnimationConfig` | Animation settings | Steps, speed, variance |

### Point

```swift
public struct Point: Equatable {
    public let x: Float
    public let y: Float
    
    public init(x: Float, y: Float)
}
```

---

## RoughView API

### Constructor

```swift
public struct RoughView: View {
    public init()
}
```

### Shape Modifiers (Auto-Sizing)

These modifiers add shapes that automatically fill the available space:

| Modifier | Parameters | Description |
|----------|------------|-------------|
| `.rectangle()` | None | Full-size rectangle |
| `.circle()` | None | Full-size circle (uses min dimension) |
| `.roundedRectangle(cornerRadius:)` | `cornerRadius: Float = 8` | Rounded rectangle |
| `.egg(tilt:)` | `tilt: Float = 0.3` | Egg/ovoid shape |

### Custom Shape Modifier

```swift
func draw(_ drawable: Drawable) -> Self
```

Pass any `Drawable` type for precise positioning.

### Color Modifiers

| Modifier | Parameter Type | Description |
|----------|----------------|-------------|
| `.fill(_ value:)` | `UIColor` or `Color` | Interior fill color |
| `.stroke(_ value:)` | `UIColor` or `Color` | Border stroke color |
| `.fillOpacity(_ value:)` | `Float` (0-100) | Fill transparency |
| `.strokeOpacity(_ value:)` | `Float` (0-100) | Stroke transparency |

### Stroke Modifiers

| Modifier | Parameter | Default | Description |
|----------|-----------|---------|-------------|
| `.strokeWidth(_ value:)` | `Float` | 1 | Line width in points |
| `.strokeCap(_ cap:)` | `BrushCap` | `.round` | Line ending style. Also on `RoughText` |
| `.strokeJoin(_ join:)` | `BrushJoin` | `.round` | Corner style: `.miter`, `.round`, `.bevel`, `.curvedBevel(bulge:)`. Also on `RoughText` |
| `.strokeMiterLimit(_ value:)` | `CGFloat` | 10 | Maximum miter spike ratio before bevel fallback. Also on `RoughText`. Values below 1 clamp to 1 |

### Roughness Modifiers

| Modifier | Parameter | Default | Range | Description |
|----------|-----------|---------|-------|-------------|
| `.roughness(_ value:)` | `Float` | 1 | 0+ | Hand-drawn wobble amount |
| `.bowing(_ value:)` | `Float` | 1 | 0+ | Line bending amount |
| `.maxRandomnessOffset(_ value:)` | `Float` | 2 | 0+ | Maximum random offset |

### Fill Style Modifiers

| Modifier | Parameter | Description |
|----------|-----------|-------------|
| `.fillStyle(_ value:)` | `FillStyle` | Pattern type (hachure, solid, etc.) |
| `.fillWeight(_ value:)` | `Float` | Fill line thickness |
| `.fillAngle(_ value:)` | `Float` | Fill line angle in degrees. 0° is horizontal, 90° is vertical |
| `.seed(_ value:)` | `UInt64?` | Stable random seed. `nil` keeps unseeded randomness |
| `.fillSpacing(_ value:)` | `Float` (0.5-100) | Gap between fill lines |
| `.fillSpacingPattern(_ pattern:)` | `[Float]` | Variable spacing for gradients |
| `.fillPadding(_ value:)` | `CGFloat` | Inset of the fill from the outline. Default `0`. Negative grows the fill |
| `.fillOffset(_ value:)` | `CGSize` | Shifts the fill. Default `.zero`. Also `.fillOffset(x:y:)` |
| `.interiorShades(_ shades:)` | `[InteriorShade]` | Replaces shades clipped inside the shape, and halos outside it |
| `.interiorShade(_ shade:)` | `InteriorShade` | Appends one shade |
| `.contourGuide(_:)` | `ContourGuide` | Arc or polyline the `.contour` strokes follow |
| `.contourIntensity(_:)` | `Float` | `0` straight, `1` follows the guide, above `1` exaggerates |
| `.contourIntensity(from:to:angle:easing:)` | start, end, degrees, `ContourEasing` | Curvature ramp. `90` runs top to bottom |
| `.contourFalloff(_:)` | `Float` `0...1` | Shrinks spacing and width toward the guide |
| `.contourDrift(angle:speed:phase:)` | degrees, points/second, points | Pins the scrolling field. `speed` `0` stays cached |
| `.animatedContour(angle:speed:)` | degrees, points/second | Plays the drift. Returns `ContourDriftView` |

### Curve Modifiers

| Modifier | Parameter | Default | Description |
|----------|-----------|---------|-------------|
| `.curveTightness(_ value:)` | `Float` | 0 | Curve tension |
| `.curveStepCount(_ value:)` | `Float` | 9 | Curve smoothness |
| `.strokeContinuity(_ value:)` | `StrokeContinuity` | `.continuous` | `.legacy` samples native outlines at `curveStepCount` |

### Dash Modifiers

| Modifier | Parameter | Description |
|----------|-----------|-------------|
| `.dashOffset(_ value:)` | `Float` | Dash pattern offset |
| `.dashGap(_ value:)` | `Float` | Gap between dashes |
| `.zigzagOffset(_ value:)` | `Float` | Zigzag pattern offset |

### Text Modifiers

```swift
// Basic text (auto-centered)
func text(
    _ string: String,
    font: UIFont,
    horizontalAlignment: RoughTextHorizontalAlignment = .center,
    verticalAlignment: RoughTextVerticalAlignment = .center,
    offsetX: CGFloat = 0,
    offsetY: CGFloat = 0
) -> Self

// Attributed text
func text(
    attributedString: NSAttributedString,
    horizontalAlignment: RoughTextHorizontalAlignment = .center,
    verticalAlignment: RoughTextVerticalAlignment = .center,
    offsetX: CGFloat = 0,
    offsetY: CGFloat = 0
) -> Self

// Named font
func text(
    _ string: String,
    fontName: String,
    fontSize: CGFloat,
    horizontalAlignment: RoughTextHorizontalAlignment = .center,
    verticalAlignment: RoughTextVerticalAlignment = .center,
    offsetX: CGFloat = 0,
    offsetY: CGFloat = 0
) -> Self
```

### SVG Modifiers

| Modifier | Parameter | Description |
|----------|-----------|-------------|
| `.svgStrokeWidth(_ value:)` | `Float` | Override stroke width for SVG |
| `.svgFillWeight(_ value:)` | `Float` | Override fill weight for SVG |
| `.svgFillStrokeAlignment(_ value:)` | `SVGFillStrokeAlignment` | Fill stroke position |

### Scribble Fill Modifiers

```swift
// Individual parameters
func scribbleOrigin(_ degrees: Float) -> Self
func scribbleTightness(_ count: Int) -> Self
func scribbleCurvature(_ percent: Float) -> Self
func scribbleUseBrushStroke(_ enabled: Bool) -> Self
func scribbleTightnessPattern(_ pattern: [Int]) -> Self

// Combined configuration
func scribble(
    origin: Float = 0,
    tightness: Int = 10,
    curvature: Float = 0,
    useBrushStroke: Bool = false
) -> Self

func scribble(
    origin: Float = 0,
    tightnessPattern: [Int],
    curvature: Float = 0,
    useBrushStroke: Bool = false
) -> Self
```

### Brush Profile Modifiers

```swift
func brushProfile(_ profile: BrushProfile) -> Self

func brushTip(
    roundness: CGFloat = 1.0,
    angle: CGFloat = 0,
    directionSensitive: Bool = true
) -> Self

func brushTip(_ tip: BrushTip) -> Self
func thicknessProfile(_ profile: ThicknessProfile) -> Self
func opacityProfile(_ profile: OpacityProfile) -> Self
func widthStops(_ stops: [(CGFloat, CGFloat)]) -> Self
func widthStops(_ stops: [WidthStop]) -> Self
```

`RoughText` has the same `.brushProfile(_:)` and `.widthStops` methods. `.brushProfile` replaces the brush set so far, including `.brushTip`, `.strokeCap`, `.strokeJoin`, and a previous `.widthStops`, so set the profile first. A later `.widthStops` replaces only the thickness profile and keeps the tip, cap, and join. A closed glyph keeps that profile and blends the join back to the width at the start. Without `.brushProfile`, the brush stays `BrushProfile.default` and the drawing is unchanged. A sticker sheet behind the glyphs is paper, not a brush stroke. The profile strokes the outlines on top of that sheet.

### Sticker Backing

```swift
func stickerBacking(_ backing: StickerBacking?) -> Self

func stickerBacking(
    width: CGFloat,
    smoothness: CGFloat = 0,
    edge: StickerEdge = .smooth,
    color: Color = .white,
    texture: StickerTexture? = nil,
    image: StickerImage? = nil,
    shadow: StickerShadow? = nil
) -> Self

func stickerBacking(
    width: CGFloat,
    smoothness: CGFloat = 0,
    edge: StickerEdge = .smooth,
    color: UIColor,
    texture: StickerTexture? = nil,
    image: StickerImage? = nil,
    shadow: StickerShadow? = nil
) -> Self
```

`RoughText` has the same methods. `nil` or a width of `0` draws nothing. The SwiftUI overload defaults to white with no grain. The `UIColor` overload requires `color`, so `color: .white` is not ambiguous: write `Color.white` or `UIColor.white`. See [Sticker Backing](#sticker-backing).

### SketchGroup

```swift
SketchGroup {
    RoughView()
        .fill(Color(red: 0.20, green: 0.48, blue: 0.78))
        .fillStyle(.solid)
        .stroke(Color(red: 0.12, green: 0.14, blue: 0.18))
        .strokeWidth(3)
        .seed(7)
        .draw(Circle(x: 70, y: 80, diameter: 90))
    SketchPart(
        RoughView()
            .fill(Color(red: 0.86, green: 0.36, blue: 0.28))
            .fillStyle(.solid)
            .stroke(Color(red: 0.12, green: 0.14, blue: 0.18))
            .strokeWidth(3)
            .seed(7)
            .draw(Circle(x: 70, y: 80, diameter: 64))
    )
    .sketchOffset(x: 46, y: 8)
}
.stickerBacking(width: 16, smoothness: 0.55, edge: .torn(), color: Color.white, texture: .paper(seed: 7))
.seed(7)
```

`SketchGroup` is a drawing group, not a group of arbitrary SwiftUI views. Each child is a `RoughView` or a `SketchPart`. `.sketchOffset`, `.sketchScale`, `.sketchRotation`, and `.sketchTransform` move that part. `.seed` on the group repeats the torn edge. A part's own `.stickerBacking` is ignored while the group backing is on.

### Animation Modifier

```swift
func animated(config: AnimationConfig = .default) -> AnimatedRoughView

func animated(
    steps: Int = 4,
    speed: AnimationSpeed = .medium,
    variance: AnimationVariance = .medium
) -> AnimatedRoughView
```

---

## Drawable Types

### Drawable Protocol

```swift
public protocol Drawable {
    var method: String { get }
    var arguments: [Any] { get }
}
```

### Line

```swift
public struct Line: Drawable {
    public init(from: Point, to: Point)
}
```

**Example:**
```swift
RoughView()
    .stroke(.black)
    .draw(Line(from: Point(x: 10, y: 10), to: Point(x: 190, y: 90)))
```

### Rectangle

```swift
public struct Rectangle: Drawable {
    public init(x: Float, y: Float, width: Float, height: Float)
}
```

**Example:**
```swift
RoughView()
    .fill(.yellow)
    .draw(Rectangle(x: 10, y: 10, width: 180, height: 80))
```

### RoundedRectangle

```swift
public struct RoundedRectangle: Drawable {
    public init(x: Float, y: Float, width: Float, height: Float, cornerRadius: Float)
}
```

### Circle

```swift
public struct Circle: Drawable {
    public init(x: Float, y: Float, diameter: Float)
}
```

**Note:** `x`, `y` is the center point.

### Ellipse

```swift
public struct Ellipse: Drawable {
    public init(x: Float, y: Float, width: Float, height: Float)
}
```

**Note:** `x`, `y` is the center point.

### EggShape

```swift
public struct EggShape: Drawable {
    public init(x: Float, y: Float, width: Float, height: Float, tilt: Float = 0.3)
}
```

**Tilt values:**
- Positive (0.3 default): Narrower top, wider bottom
- Zero: Symmetric ellipse
- Negative: Narrower bottom, wider top

### Arc

```swift
public struct Arc: Drawable {
    public init(
        x: Float,           // Center X
        y: Float,           // Center Y
        width: Float,       // Full width
        height: Float,      // Full height
        start: Float,       // Start angle in radians
        stop: Float,        // End angle in radians
        closed: Bool = false
    )
}
```

### LinearPath

```swift
public struct LinearPath: Drawable {
    public init(points: [Point])
}
```

### Curve

```swift
public struct Curve: Drawable {
    public init(points: [Point])
}
```

### Polygon

```swift
public struct Polygon: Drawable {
    public init(points: [Point])
}
```

### Path (SVG)

```swift
public struct Path: Drawable {
    public init(d: String)  // SVG path data string
}
```

Supported SVG path commands include:

| Command | Description |
|---|---|
| `M` / `m` | Move to |
| `L` / `l`, `H` / `h`, `V` / `v` | Line to, horizontal line, vertical line |
| `Q` / `q`, `T` / `t` | Quadratic Bezier and smooth quadratic Bezier |
| `C` / `c`, `S` / `s` | Cubic Bezier and smooth cubic Bezier |
| `A` / `a` | Elliptical arc (converted to cubic Bezier segments) |
| `Z` / `z` | Close path |

**Example:**
```swift
let svgPath = "M10 10 L100 10 L100 100 L10 100 Z"
RoughView()
    .fill(.red)
    .draw(Path(d: svgPath))
```

**Elliptical arc example:**
```swift
let arcPath = "M20 80 A60 40 0 0 1 140 80"
RoughView()
    .stroke(.black)
    .strokeWidth(2)
    .draw(Path(d: arcPath))
```

`A` and `a` take `rx ry x-axis-rotation large-arc sweep x y`. A relative `a` adds `x y` to the current point and leaves the radii, rotation, and flags absolute. The arc follows the SVG 1.1 endpoint-to-center conversion (implementation notes F.6.5 and F.6.6) and is drawn as cubic segments of at most 90°. Roughness offsets those cubics the same way it offsets an authored `C`, starting from the unjittered path point.

| Case | Result |
|---|---|
| Radii too small to reach the endpoint | Both radii scale by the same factor until the endpoints lie on the ellipse |
| `rx` or `ry` is 0 | Straight line to the endpoint |
| Endpoints are the same point | The segment is skipped, even if a radius is also 0 |
| Negative radii | The absolute values are used |
| Nonzero flag | Treated as 1 |

After `Z` or `z`, the current point is the subpath start, so a following relative command (including `a`) is measured from there.

### Text

```swift
public struct Text: Drawable {
    public init(_ string: String, font: UIFont)
    public init(attributedString: NSAttributedString)
    public init(svgPath: String)
}
```

**Note:** For auto-centering, use `.text()` modifier instead of `Text` drawable directly.

---

## Options Reference

### Options Struct

```swift
public struct Options: Equatable, Hashable {
    // Roughness
    public var maxRandomnessOffset: Float = 2
    public var roughness: Float = 1
    public var bowing: Float = 1
    
    // Stroke
    public var stroke: UIColor = .black
    public var strokeWidth: Float = 1
    public var strokeOpacity: Float = 1.0  // 0.0 - 1.0
    public var strokeMiterLimit: CGFloat = 10 // miter length / width; values below 1 clamp to 1
    
    // Fill
    public var fill: UIColor = .clear
    public var fillOpacity: Float = 1.0    // 0.0 - 1.0
    public var fillStyle: FillStyle = .hachure
    public var fillWeight: Float = -1      // -1 = auto (strokeWidth/2)
    public var fillAngle: Float = 45       // degrees; 0 horizontal, 90 vertical
    public var fillPadding: CGFloat = 0    // inset; negative grows the fill
    public var fillOffset: CGSize = .zero  // shifts the fill, not the outline
    public var seed: UInt64? = nil         // nil = system random
    public var fillSpacing: Float = 4.0    // multiplier of fillWeight
    public var fillSpacingPattern: [Float]? = nil
    
    // Curves
    public var curveTightness: Float = 0
    public var curveStepCount: Float = 9
    public var strokeContinuity: StrokeContinuity = .continuous
    
    // Dashes
    public var dashOffset: Float = -1
    public var dashGap: Float = -1
    public var zigzagOffset: Float = -1

    // Contour fill. Ignored by other fill styles.
    public var contourGuide: ContourGuide? = nil
    public var contourIntensity: Float = 1          // 0 straight, 1 follows the guide
    public var contourIntensityStart: Float? = nil  // nil uses contourIntensity
    public var contourIntensityEnd: Float? = nil
    public var contourGradientAngle: Float = 90     // ramp direction, y down
    public var contourEasing: ContourEasing = .linear
    public var contourFalloff: Float = 0            // 0 uniform, 1 strongest
    public var contourDrift: ContourDrift? = nil
    
    // Scribble
    public var scribbleOrigin: Float = 0
    public var scribbleTightness: Int = 10
    public var scribbleCurvature: Float = 0
    public var scribbleUseBrushStroke: Bool = false
    public var scribbleTightnessPattern: [Int]? = nil
    
    // SVG
    public var svgStrokeWidth: Float? = nil
    public var svgFillWeight: Float? = nil
    public var svgFillStrokeAlignment: SVGFillStrokeAlignment = .center
    
    // Brush
    public var brushProfile: BrushProfile = .default

    // Paper cutout. nil draws none.
    public var stickerBacking: StickerBacking? = nil
}
```

`fillAngle` is clockwise from the +x axis because Core Graphics y points down. `0` draws horizontal lines and `90` draws vertical lines for hachure, zigzag, cross-hatch, dashed, and zigzag-line. On an ellipse or circle those lines are chords of the ellipse, and the gap is the perpendicular distance between them. Dots always use that horizontal grid, including on an ellipse. Scribble strokes take their bearing from `scribbleOrigin`. Starburst and sunburst fills are radial and ignore `fillAngle`.

`fillPadding` of `0` keeps the fill edge on the outline. A positive value insets the fill: ellipse and circle radii shrink by that many points, and polygon edges (rectangles, rounded rectangles, polygons, and SVG paths) offset inward. A negative value grows the fill past the outline. If the inset collapses the shape, no fill is drawn. `fillOffset` then shifts that region. `.zero` leaves the fill centered on the outline. Ellipse and circle outlines share one jittered radius pair with the fill, so the padding is measured from the shape the stroke actually draws.

`.seed(42)` restarts a SplitMix64 sequence for each generate call. Leave it `nil` for a new random drawing on every cache miss. `CrayonStyle.seed` still owns wax grain unless it is left at `CrayonStyle.defaultSeed` (1), in which case a set `Options.seed` is copied onto the crayon. `AnimationConfig.seed` is separate and is passed through as `PathVarianceGenerator`'s base seed.

---

## Fill Styles

### FillStyle Enum

```swift
public enum FillStyle: String {
    case hachure        // Diagonal lines (default)
    case solid          // Solid fill
    case zigzag         // Zigzag lines
    case crossHatch     // Cross-hatched lines
    case dots           // Dot pattern
    case sunBurst       // Radial lines from center
    case starBurst      // Star burst pattern
    case dashed         // Dashed lines
    case zigzagLine     // Single zigzag line
    case scribble       // Continuous zig-zag traversal
    case watercolor     // Clipped wash with a darker rim
    case contour        // Curved strokes that follow a guide
    case wash           // Separate crayon strokes with trim and a sine bow
}
```

### Fill Style Examples

```swift
// Hachure (default diagonal lines)
RoughView().fill(.blue).fillStyle(.hachure).circle()

// Solid fill
RoughView().fill(.red).fillStyle(.solid).circle()

// Cross-hatch
RoughView().fill(.green).fillStyle(.crossHatch).rectangle()

// Dots
RoughView().fill(.purple).fillStyle(.dots).circle()

// Scribble (continuous zig-zag). scribbleOrigin is the stroke bearing:
// 0 runs to the right, 90 runs straight down, positive angles rotate clockwise.
RoughView().fill(.orange).fillStyle(.scribble).scribbleOrigin(85).scribbleTightness(15).circle()

// Watercolor wash, inset from the outline
RoughView().fill(.blue).fillStyle(.watercolor).fillPadding(12).circle()

// Contour: strokes follow an arc, flatter toward the bottom
RoughView()
    .fill(.green)
    .fillStyle(.contour)
    .contourGuide(.arc(center: ContourPoint(x: 120, y: 360), radius: 280))
    .contourIntensity(from: 1, to: 0.45, angle: 90, easing: .easeInOut)
    .contourFalloff(0.6)
    .fillWeight(3)
    .fillSpacing(2.5)
    .brushProfile(.crayon)
    .seed(19)
    .circle()
```

### Contour fill

`.contour` draws the same rough centerlines as hachure, then bends each one
along a guide. Every stroke spans the shape. `0` intensity is the straight
chord. `1` uses the guide's bow. A lower intensity flattens that bow, which
is a larger radius, not a smaller concentric arc. Above `1` exaggerates the
bow. A single `.contourIntensity`
uses that value everywhere. `.contourIntensity(from:to:angle:easing:)` ramps
it across the shape. `angle` `0` runs left to right and `90` runs top to
bottom. The ramp is sampled along each stroke, so the bow can change from one
side of a line to the other.

`ContourGuide.arc` takes a center and radius in the shape's coordinates.
`ContourGuide.polyline` or `ContourGuide.path` uses an open or closed curve.
The same guide can fill a ground shape and a lake: the strokes follow the
ground, and the lake path clips them. With no guide, strokes stay straight at
`fillAngle`.

On an arc, intensity `1` all the way to a nearby center tightens into rings.
Drop the intensity on that side of the gradient. The Glider grass uses a value
near `1` at the horizon and near `0.45` at the bottom.

`.contourFalloff` from `0` to `1` packs strokes toward the guide and thins
them, down to about 22% of the far-side gap and width. Width is grouped into
10% bands so each band is one crayon pass. `fillSpacing` and `fillWeight`
still set the nominal gap and width. `fillPadding` and `fillOffset` change
the clipped shape and do not move the guide.

SVG paths clip with the even-odd rule, so a hole stays empty. Polygon strokes
are clipped the same way, including a notch. Ellipse and rounded-rectangle
fills are clipped to a polygon of the outline.

`.contourDrift(angle:speed:phase:)` slides the field along `angle` by `phase`
points. `speed` is points per second and is stored for the player.
`.animatedContour(angle:speed:)` advances the phase from when the view
appears. The motion uses only the component along the guide's offset
direction, so an angle parallel to the strokes does not scroll them. The
field wraps. Each slot keeps its roughness seed, and the outline is not
re-rolled. A moving view skips the drawing cache. A pinned phase (`speed` `0`)
stays cached. Set `seed` or the wobble is new on every uncached build.

### Sky wash

`.fillStyle(.wash)` draws separate strokes instead of one chord across the shape.
Each stroke scatters around `fillAngle`, trims its ends, and adds a sine bow, then
uses the same rough centerline as the other fills. `WashPass.sky` is the two-pass
SlapDuck sky (widths about 42–58 and 28–42 points, trims 28 and 48). `scaled(by:)`
shrinks those lengths for a smaller view. `nil` passes on a wash fill use that sky preset.

```swift
RoughView()
    .fill(Color(red: 0.45, green: 0.62, blue: 0.98))
    .fillStyle(.wash)
    .fillAngle(-20)
    .washPasses(WashPass.sky(scale: 0.4))
    .brushProfile(.crayon)
    .seed(19)
    .rectangle()
```

A `.contour` fill uses the same recipe when `washPasses` is set. Each contour
centerline is trimmed, given the sine bow, and drawn at the pass width.

Scribble fills are clipped for potentially concave outlines: SVG paths
and native `Polygon` drawables. This prevents the continuous zig-zag line
from leaking across concave notches between ray intersections.

---

## Interior Shades

`StickerShadow` drops a shadow of the paper behind the sheet. `InteriorShade` paints inside the shape, or a thin glow just outside the outline. The generator does not read the list, so the sketch and the drawing cache stay the same. `Options.cacheHash` includes the list because the pixels change. Nothing here uses `Options.seed`.

Clipped shades are drawn after the fill and before the stroke. A halo is drawn after the stroke. An open contour (a line, a curve, an open arc) is skipped. The clip is even-odd, so a hole in an SVG path stays empty.

```swift
RoughView()
    .fill(Color(red: 0.76, green: 0.32, blue: 0.28))
    .fillStyle(.solid)
    .stroke(Color.white)
    .strokeWidth(5)
    .interiorShades([.pitShadow, .pitRecess])
    .circle()
```

| API | What it draws |
| --- | --- |
| `.innerShadow(opacity:x:y:blur:color:)` | Shadow of the exterior, clipped to the interior. Default opacity `0.6`, offset `(0, 9)`, blur `4`, black. Positive `y` darkens the top. |
| `.pitShadow` | That default. The maze pit. |
| `.linear(_:angle:)` | Gradient across the shape bounds. `0` is left to right. `90` is top to bottom. |
| `.pitRecess` | Black from 62% at the top, through 40%, to 22% at the bottom. The small red pits. |
| `.radial(_:center:startRadius:endRadius:)` | Radial gradient. Radii are fractions of half the smaller side. `center` defaults to `.center`. |
| `.edgeShade(color:opacity:inner:)` | Clear until `inner` (default `0.62`), then the colour at the rim. Default colour is red at `0.55`. |
| `.halo(color:opacity:glow:width:blur:)` | Band of `width` points outside the outline (default `3.5`), then a blur (default `2`). Band opacity `0.55`, glow opacity `0.3`. The hit ring. |

`opacity` `0` on an inner shadow draws nothing. An empty stop list draws nothing. Pass `Color` or `UIColor` where both overloads exist, for example `Color.black`.

---

## Text Rendering

### Text Alignment Enums

```swift
public enum RoughTextHorizontalAlignment: Sendable {
    case leading   // Left edge
    case center    // Centered (default)
    case trailing  // Right edge
}

public enum RoughTextVerticalAlignment: Sendable {
    case top       // Top edge
    case center    // Centered (default)
    case bottom    // Bottom edge
}
```

### Text Examples

```swift
// Centered text (default)
RoughView()
    .fill(.orange)
    .stroke(.black)
    .text("Hello!", font: .systemFont(ofSize: 48, weight: .bold))
    .frame(width: 300, height: 100)

// Top-left aligned
RoughView()
    .fill(.blue)
    .text("Top Left", font: .systemFont(ofSize: 32),
          horizontalAlignment: .leading,
          verticalAlignment: .top)
    .frame(width: 200, height: 100)

// Centered with offset
RoughView()
    .fill(.green)
    .text("Offset", font: .systemFont(ofSize: 32),
          offsetX: 10, offsetY: -5)
    .frame(width: 200, height: 100)
```

Text is drawn at that position and at the font size you set. It is not scaled to fill the frame. An SVG `Path` still is.

A solid fill uses even-odd, so a counter stays open. Some fonts build `b`, `d`, `g`, `p`, and `q` from two contours with the same winding (a bowl overlapping a stem). Those contours are unioned before the fill, so the overlap stays filled. A glyph that does not overlap is left unchanged. A single contour that crosses itself, such as the bar of an `e` in San Francisco, is also left unchanged.

---

## Brush Profiles

### BrushTip

```swift
public struct BrushTip: Equatable, Hashable, Sendable {
    public var roundness: CGFloat  // 0.01 - 1.0 (1.0 = circle)
    public var angle: CGFloat      // Rotation in radians
    public var directionSensitive: Bool
    
    public init(
        roundness: CGFloat = 1.0,
        angle: CGFloat = 0,
        directionSensitive: Bool = true
    )
    
    // Presets
    public static let circular      // Uniform width
    public static let calligraphic  // 45° flat tip
    public static let flat          // Horizontal flat tip
}
```

### ThicknessProfile

```swift
public enum ThicknessProfile: Equatable, Hashable, Sendable {
    case uniform
    case taperIn(start: CGFloat)
    case taperOut(end: CGFloat)
    case taperBoth(start: CGFloat, end: CGFloat)
    case pressure([CGFloat])
    case custom([CGFloat])          // Evenly spaced multipliers of strokeWidth
    case stops([WidthStop])        // Absolute point widths at positions 0...1
    case variable(VariableStrokeWidth)
    
    // Presets
    public static let naturalPen    // taperBoth(start: 0.15, end: 0.15)
    public static let brushStart    // taperIn(start: 0.25)
    public static let brushEnd      // taperOut(end: 0.25)
    public static let penPressure   // Simulated pressure curve

    public func multiplier(at t: CGFloat) -> CGFloat
    public func width(at t: CGFloat, strokeWidth: CGFloat) -> CGFloat
    public func multiplier(at t: CGFloat, strokeWidth: CGFloat) -> CGFloat
}
```

`.custom` spaces its multipliers evenly from the start of the stroke to the end. With `strokeWidth` 8, `.custom([0.5, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.5])` is 4pt at the start, 8pt at 10% of the length, 8pt through 90%, and 4pt at the end. `multiplier(at:)` is that fraction. It is unchanged by width stops.

### WidthStop

```swift
public struct WidthStop: Equatable, Hashable, Sendable {
    public var position: CGFloat  // 0...1 along the stroke, clamped
    public var width: CGFloat     // points, clamped to at least 0

    public init(position: CGFloat, width: CGFloat)
}
```

`.stops` sorts by `position`. Linear interpolation connects the stops. Before the first stop and after the last, the end widths hold. Two stops at the same position use the later one. An empty list is an even `strokeWidth`.

A non-empty list is already in points. `width(at:strokeWidth:)` returns that width and ignores `strokeWidth`. `multiplier(at:strokeWidth:)` is `width / strokeWidth` (or `0` when `strokeWidth` is `0`). `multiplier(at:)` returns `1` for `.stops`, so a point width is not fed back through the multiplier path. The renderer calls `width(at:strokeWidth:)`.

The brush tip still scales that point width by stroke direction. A circular tip draws the stop width. A flat marker draws `BrushTip.effectiveWidth(baseWidth: stopWidth, strokeAngle:)`.

`.stops` and `.variable` share one `thicknessProfile`. `.widthStops` replaces the variable profile, including its noise, pressure, and taper. They are not multiplied. `.brushProfile` replaces the whole profile, so call `.widthStops` after it. A closed contour keeps the profile. The last 6% of the loop, and the first 6%, blend toward the width at the start, so `t = 1` matches `t = 0` and the join does not step. A crayon brush scales every wax mark by that width, including on a closed ring.

A stroke with stops or `.variable` fills with the winding rule, so the two rough passes union into one solid mark. The outline is a ribbon, so the middle of a closed ring stays empty. `.custom` and the tapers stay even-odd.

```swift
RoughView()
    .stroke(.blue)
    .strokeWidth(2)
    .widthStops([(0, 4), (0.1, 8), (0.9, 8), (1, 4)])
    .draw(Curve(points: [
        Point(x: 10, y: 120),
        Point(x: 58, y: 28),
        Point(x: 112, y: 156),
        Point(x: 174, y: 52)
    ]))
```

`strokeWidth` 2 is unused for that ribbon. The same shape as multipliers is `.strokeWidth(8).thicknessProfile(.custom([0.5, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.5]))`.

### BrushCap

```swift
public enum BrushCap: Equatable, Hashable, Sendable {
    case butt    // Square end at endpoint
    case round   // Rounded end (default)
    case square  // Square end past endpoint
}
```

### BrushJoin

```swift
public enum BrushJoin: Equatable, Hashable, Sendable {
    case miter   // Sharp corner, limited by strokeMiterLimit
    case round   // Circular arc centred on the vertex
    case bevel   // Straight chord across the corner
    case curvedBevel(bulge: CGFloat) // Quadratic bow between the bevel corners
}
```

`.curvedBevel` is not a circular arc. The curve starts and ends on the same two outer corners as a bevel, and the control point moves from the chord (`bulge` 0) toward the miter tip (`bulge` 1). `BrushJoin.defaultCurvedBevelBulge` is `0.65`, and `BrushJoin.standardCurvedBevel` uses it. Values below `0` or above `1` clamp when the join is drawn. CoreGraphics has no such join (`cgLineJoin` reports `.bevel`). A uniform stroke is filled from `NativeStrokeOutline`. Variable-width ribbons, crayon, and watercolor use the same join at a sharp corner. Smooth cubics, including the continuous default, do not. Crayon adds wax along the join without moving the grain on a straight stroke. Watercolor pins the corner before it smooths the centreline, and the dark rim skips that corner so the wash is not crossed by a second dark chord.

Use `.strokeMiterLimit(_:)` with `.strokeJoin(.miter)` to control how far
sharp corners may extend before falling back to a bevel join. Lower values
clamp spikes sooner; higher values allow longer pointed corners.

```swift
RoughView()
    .strokeJoin(.miter)
    .strokeMiterLimit(2)
    .draw(Polygon(points: points))
```

### NativeStrokeOutline

```swift
public enum NativeStrokeOutline {
    public static func path(
        from path: SwiftUI.Path,
        width: CGFloat,
        cap: BrushCap,
        join: BrushJoin,
        miterLimit: CGFloat = 10
    ) -> SwiftUI.Path

    public static func path(
        operations: [Operation],
        width: CGFloat,
        cap: BrushCap,
        join: BrushJoin,
        miterLimit: CGFloat = 10
    ) -> SwiftUI.Path
}
```

`NativeStrokeOutline` asks CoreGraphics to convert a uniform-width stroke
into a filled outline for `.miter`, `.round`, and `.bevel`, including the
miter limit. `.curvedBevel` is built by the same offset-join helper the
variable-width converter uses, because CoreGraphics cannot draw it. Use the
result for clipping or compositing. `RoughView` and `RoughText` both expose
`.strokeMiterLimit(_:)`. The value is stored on `Options.strokeMiterLimit`
(default `10`) and included in `Options.cacheHash`. Values below `1` clamp
to `1`. Taper, a calligraphic tip, and width stops go through
`StrokeToFillConverter`, which now applies the same miter, bevel, round, and
curved-bevel joins where the tangent breaks. A smooth curve does not.

### BrushProfile

```swift
public struct BrushProfile: Equatable, Hashable, Sendable {
    public var tip: BrushTip
    public var thicknessProfile: ThicknessProfile
    public var cap: BrushCap
    public var join: BrushJoin
    
    /// Wax-crayon texture. `nil` on every preset except `.crayon`.
    public var crayon: CrayonStyle?

    // Presets
    public static let `default`     // Circular, uniform
    public static let calligraphic  // Flat tip, tapered
    public static let marker        // Flat tip, uniform, butt caps
    public static func marker(
        variation: CGFloat = 0,
        minimum: CGFloat? = nil,
        maximum: CGFloat? = nil,
        taperStart: CGFloat = 0,
        taperEnd: CGFloat = 0,
        pressure: [CGFloat] = [],
        seed: UInt64 = 1,
        frequency: CGFloat = 3
    ) -> BrushProfile
    public static let pen           // Pressure simulation
    public static let crayon        // Continuous wax base, dense grit, seed 1

    public static func crayon(
        grain: Float = 0.28,
        edgeRoughness: Float = 0.75,
        widthVariation: Float = 0.18,
        opacityVariation: Float = 0.35,
        passes: Int = 2,
        baseOpacity: Float = 0.8,
        baseSoftness: Float = 0.5,
        grit: Float = 0.92,
        flakeSize: Float = 1.45,
        seed: UInt64 = 1
    ) -> BrushProfile
}
```

### CrayonStyle

A crayon stroke is continuous. A soft translucent halo and a greasy core are drawn first, then denser flakes and edge crumbs are laid on top. Nothing in the preset opens a paper break along the stroke. `strokeWidth` is the wax width in points and is not scaled again when an SVG path is fitted to the view, matching a normal stroke. The same `seed` repeats the same texture. Closed contours are sampled through the closing segment. A thickness profile scales the wax, and the join uses the width at the start of the loop.

When `brushProfile.crayon` is set, hachure, zigzag, and scribble fill lines use the same wax. The fill-line width is `fillWeight` (or half the stroke width when `fillWeight` is automatic). Outline strokes still use `strokeWidth`. Flakes, specks, and the stamp spacing scale with that width, down to a fraction of a point, so a thin fill line still shows grit instead of a smooth tube.

| Parameter | Default | Range | Effect |
|-----------|---------|-------|--------|
| `grain` | 0.28 | 0...1 | Thins the grit into speckle. Does not break the base |
| `edgeRoughness` | 0.75 | 0...1 | Ragged edge and detached flakes |
| `widthVariation` | 0.18 | 0...1 | Width swell along the stroke |
| `opacityVariation` | 0.35 | 0...1 | How much later grit passes fade |
| `passes` | 2 | 1...3 | Grit layers on top of the base |
| `baseOpacity` | 0.8 | 0.2...1 | Opacity of the greasy base |
| `baseSoftness` | 0.5 | 0...1 | Width of the soft halo |
| `grit` | 0.92 | 0...1 | Density of flakes on the base |
| `flakeSize` | 1.45 | 0.35...3 | Clump and speck size as a fraction of the stroke width |
| `seed` | 1 (`defaultSeed`) | any `UInt64` | Stable grain. Yields to `Options.seed` only while it is still `defaultSeed` |

```swift
public struct CrayonStrokePass: Equatable, Sendable {
    public var path: SwiftUI.Path
    public var opacity: CGFloat
}

public enum CrayonStroke {
    public static func passes(
        operations: [Operation],
        width: CGFloat,
        style: CrayonStyle,
        transform: CGAffineTransform = .identity
    ) -> [CrayonStrokePass]
}
```

`RoughView` calls this when `brushProfile.crayon` is set. Use `CrayonStroke.passes` when drawing the marks yourself. Fill each pass with the winding rule.

### Variable marker width

`BrushProfile.marker` is still an even flat stroke. The factory below keeps that tip, the butt caps, and the bevel joins, and varies the width along an open stroke. `marker()` with the default arguments is equal to `.marker`.

The width is `ThicknessProfile.variable(_:)`, which calls `VariableStrokeWidth.multiplier(at:)`. That reuses the existing taper ramps and the existing pressure interpolation, then multiplies them by a seeded noise value. The stroke fills with the winding rule so the two rough passes union into one mark. `.marker` stays even-odd. A closed contour keeps the wobble and blends the join back to the width at the start.

Width stops do not layer on that noise. `.widthStops` replaces `.variable` and the flat tip scales the point widths. A later `.brushProfile(.marker(variation:))` replaces the stops.

| Parameter | Default | Range | Effect |
|-----------|---------|-------|--------|
| `variation` | 0 | 0...1 | With no bounds, the span is first `[1 - variation, 1 + variation]`. The marker then keeps `0.05` of that deviation from the center. `0.35` therefore paints in `[0.9825, 1.0175]` times `strokeWidth`. `0` is an even stroke |
| `minimum` | nil | multiplier | Lower body width as a fraction of `strokeWidth`. Omitted becomes `1 - variation`. The marker then keeps `0.05` of the deviation of this bound from the span center |
| `maximum` | nil | multiplier | Upper width as a fraction of `strokeWidth`. Omitted becomes `1 + variation`. The marker then keeps `0.05` of the deviation of this bound from the span center |
| `taperStart` | 0 | 0...1 | Fraction of the stroke that thins at the start. With the default floor the painted end stays at `minimumThickness * strokeWidth`. Pass `minimumThickness: 0` to reach a point |
| `taperEnd` | 0 | 0...1 | Fraction of the stroke that thins at the end. The same floor applies |
| `pressure` | `[]` | multipliers | Same interpolation as `ThicknessProfile.pressure`, then multiplied by the noisy body |
| `seed` | 1 | any `UInt64` | Repeats the same wobble |
| `frequency` | 3 | at least 0.5 | Cycles along one subpath. Used when `wavelength` is nil |
| `wavelength` | 240 on `.marker`, nil on `VariableStrokeWidth` | at least 8 points, or nil | Points per noise cycle. Replaces `frequency` using the subpath length, so a short glyph contour does not pack in as many swings as a long stroke |
| `maxSlew` | 0.015 on `.marker`, `.infinity` on `VariableStrokeWidth` | at least 0, or `.infinity` | Maximum change in the width multiplier per point of arc length, applied to the noisy body after the brush tip. The taper is applied after this limit. `.infinity` does not smooth neighboring samples |
| `varianceScale` | 0.05 on `.marker` | 0...1 | Fraction of the resolved span the marker keeps. `0.05` keeps a twentieth of the deviation from the center. `1` keeps the span a direct `VariableStrokeWidth` would use |
| `minimumThickness` | 0.16 on `.marker` and `marker(...)`, 0 elsewhere | at least 0 | Painted width floor as a fraction of `strokeWidth`, applied after the flat tip and the taper. `0.16` sits under the flat tip's vertical width and stops a low sample or a tapered end from collapsing. `0` disables the floor |

When `minimum` and `maximum` are both set and `variation` is `0`, the noise uses the whole span. When `variation` is also set, it is the fraction of that span used around the midpoint. Both bounds are clamped to at least 0, and `maximum` is never below `minimum`.

`BrushProfile.marker` then scales that span around its center. If the resolved span is `[low, high]`, the stored span is:

```text
center = (low + high) / 2
half = (high - low) / 2 * varianceScale
minimum = max(0, center - half)
maximum = center + half
```

`amount` stays the same, so the noise still uses that fraction of the new span. The default `varianceScale` is `0.05`. A call with `minimum: 0.28, maximum: 1.55, variation: 1` therefore stores `[0.88325, 0.94675]`. `taperStart` and `taperEnd` default to `0`. A direct `VariableStrokeWidth` does not apply this scale, so watercolor stays the same.

The flat tip stays `roundness` `0.2` and angle `0`. A horizontal stroke stays the full width the tip receives. A vertical stroke is 20% of that width. After the tip and the taper, the painted width is raised to `minimumThickness * strokeWidth`. The default floor is `0.16`, under the nominal vertical width, so a low sample and a tapered end cannot collapse and the marker keeps its contrast. Pass `minimumThickness: 0` to let the taper reach a point again. `wavelength` stays 240 and `maxSlew` stays 0.015. A direct `VariableStrokeWidth` leaves `wavelength` nil and `maxSlew` infinite. Pass `wavelength: nil`, `maxSlew: .infinity`, `varianceScale: 1`, and `minimumThickness: 0` to `marker` for the earlier look. Each glyph contour is one subpath (a move, then its curves), drawn twice for the rough pass.

```swift
RoughView()
    .stroke(.red)
    .strokeWidth(18)
    .brushProfile(.marker(
        variation: 1,
        minimum: 0.25,
        maximum: 1.45,
        seed: 19
    ))
    .seed(127)
    .draw(Line(from: Point(x: 24, y: 100), to: Point(x: 168, y: 92)))
```

`RoughText` uses the same call on glyph outlines:

```swift
RoughText("SlapDuck", font: .systemFont(ofSize: 64, weight: .black))
    .stroke(.black)
    .strokeWidth(12)
    .seed(19)
    .brushProfile(.marker(variation: 0.8, minimum: 0.3, maximum: 1.5, seed: 19))
```

### Opacity along a stroke

`BrushProfile.opacityProfile` multiplies `strokeOpacity`. `.uniform` is 1, so existing strokes are unchanged. Set it with `.opacityProfile(_:)`.

| Case | Meaning |
|------|---------|
| `.uniform` | Multiplier 1 |
| `.values([CGFloat])` | Evenly spaced samples, interpolated like `ThicknessProfile.custom`. Empty is 1 |
| `.stops([OpacityStop])` | `OpacityStop(_:at:)` positions in 0...1. The value holds outside the first and last stop |
| `.noise(minimum:maximum:variation:seed:frequency:)` | Seeded wobble. `variation` 1 uses the whole span. `0` is the midpoint |

Samples are clamped to 0...1. `OpacityNoise.defaultSeed` is 1 and yields to `Options.seed`. Any other noise seed wins.

A profile that changes along the stroke is drawn as quads in one mask. Each quad is opaque gray at that opacity, `luminanceToAlpha` makes the gray into coverage, and the stroke colour tints the result. Overlapping quads replace instead of adding, so joins and the two rough passes do not turn into dark blobs. A constant profile, including `.uniform`, keeps the existing stroke or variable-width fill and only scales the colour. Closed contours blend the opacity at the join. The profile applies to the outline. Hachure lines keep `strokeOpacity` only. A crayon outline keeps its own wax opacity.

```swift
RoughView()
    .stroke(.blue)
    .strokeWidth(18)
    .opacityProfile(.stops([
        OpacityStop(0.15, at: 0),
        OpacityStop(1, at: 0.38),
        OpacityStop(0.2, at: 0.72),
        OpacityStop(0.95, at: 1)
    ]))
    .seed(128)
```

### Watercolor

`BrushProfile.watercolor(...)` paints a wash on the outline. `.watercolor` is that call with the defaults.

The body is one ribbon around a smoothed centreline. The base width stays even, and both tips taper gradually into a round end. `bleed` and `variation` wobble the offset on each side separately: a slow drift, a finer ripple, and an occasional outward bleed. Later glazes use a different edge, so the rims do not line up. The darker rim follows that wobbled edge and fades along the stroke, with a fainter strip blending it into the body. It is not a continuous outline. Open strokes taper into a round tip. There is no blur. `variation` stores `ThicknessProfile.variable` and sets `OpacityProfile.noise`. The painted ribbon does not follow that thickness swell, so the width stays even and both tips taper the same way. `layers` is how many body glazes are laid down, from 1 to 5. Only the first glaze carries the rim. Each glaze is a translucent fill, so a crossing goes darker. The variable-opacity stroke still uses one mask. The same `seed` repeats the wash. `WatercolorStyle.defaultSeed` (`1`) yields to `Options.seed`.

### Watercolor fill

`.fillStyle(.watercolor)` clips a wash to the same region as a solid fill, so `fillPadding` and `fillOffset` apply. When the brush is watercolor, the fill uses that style. Otherwise the renderer uses `WatercolorStyle()`. `Options.seed` replaces `WatercolorStyle.defaultSeed` (`1`).

Layers are ordinary translucent fills, so they glaze. The edge is an uneven darker ring, and specks plus a few irregular blooms keep the interior from looking airbrushed. There is no blur. Sketch fills such as hachure stay as they are. The variable-opacity stroke is separate: it still uses one mask so joins stay even.

| Parameter | Default | Range | Effect |
|-----------|---------|-------|--------|
| `pigment` | 0.72 | 0...1 | Wash strength |
| `wetness` | 0.6 | 0...1 | How far passes drift |
| `edgeDarkening` | 0.75 | 0...1 | Darker rim, lighter centre |
| `layers` | 3 | 1...5 | Body passes. Bleed is extra |
| `variation` | 0.45 | 0...1 | How much the wash wanders |
| `bleed` | 0.5 | 0...1 | Uneven dried edge and backruns. Not a blur |
| `seed` | 1 | any `UInt64` | Stable wash. Yields to `Options.seed` only while it is still `1` |

```swift
RoughView()
    .fill(.blue)
    .fillStyle(.watercolor)
    .fillPadding(12)
    .seed(33)
    .circle()
```

### Brush Examples

```swift
// Calligraphic effect
RoughView()
    .stroke(.black)
    .strokeWidth(4)
    .brushTip(roundness: 0.3, angle: .pi / 4, directionSensitive: true)
    .draw(Line(from: Point(x: 10, y: 10), to: Point(x: 190, y: 190)))

// Tapered stroke
RoughView()
    .stroke(.blue)
    .thicknessProfile(.naturalPen)
    .circle()

// Using preset profile
RoughView()
    .stroke(.green)
    .brushProfile(.calligraphic)
    .rectangle()

// Wax crayon. strokeWidth is the wax width in points.
RoughView()
    .stroke(.black)
    .strokeWidth(8)
    .brushProfile(.crayon)
    .draw(Line(from: Point(x: 10, y: 20), to: Point(x: 180, y: 20)))

// Same texture every redraw; a different seed is a different crayon.
RoughView()
    .stroke(.orange)
    .strokeWidth(6)
    .brushProfile(.crayon(baseOpacity: 0.7, grit: 0.95, flakeSize: 1.6, seed: 4))
    .circle()

// Zigzag shading picks up the same crayon. fillWeight is the wax width of each line.
RoughView()
    .fill(.gray)
    .fillStyle(.zigzag)
    .fillWeight(3)
    .fillSpacing(2.5)
    .stroke(.clear)
    .brushProfile(.crayon)
    .rectangle()
```

---

## Sticker Backing

Opt-in paper behind the existing fill and stroke, like a die-cut sticker or a paper cutout. It is a solid sheet, not a second sketch stroke. Leave it unset and the drawing is unchanged.

```swift
RoughView()
    .fill(Color(red: 0.18, green: 0.46, blue: 0.67))
    .fillStyle(.hachure)
    .fillAngle(0)
    .stroke(Color(red: 0.12, green: 0.14, blue: 0.18))
    .strokeWidth(2)
    .seed(42)
    .stickerBacking(
        width: 14,
        smoothness: 0.65,
        color: Color(red: 0.96, green: 0.93, blue: 0.84),
        texture: .paper(amount: 0.5, scale: 12, seed: 42)
    )
    .circle()
```

Color alone, grain on white, or both:

```swift
.stickerBacking(width: 14, color: Color(red: 0.96, green: 0.93, blue: 0.84))
.stickerBacking(width: 14, texture: .paper())
.stickerBacking(width: 14, color: UIColor(red: 0.96, green: 0.93, blue: 0.84, alpha: 1), texture: .paper(seed: 42))
.stickerBacking(width: 22, smoothness: 1, edge: .fullySmooth())
.stickerBacking(width: 16, shadow: StickerShadow(opacity: 0.35, x: 0, y: 10, radius: 8, color: Color.black))
```

### StickerBacking

| Parameter | Default | Description |
|-----------|---------|-------------|
| `width` | none | Margin past the nominal stroke, in points. `0` draws nothing |
| `smoothness` | `0` | `0` follows the rough outline. `1` follows the input silhouette. Clamped to `0...1` |
| `edge` | `.smooth` | `.smooth` keeps corners. `.fullySmooth()` rounds the whole edge. `.torn(StickerTear())` chops it |
| `color` | white | `UIColor`, or `Color` on the view modifier. Alpha is honored |
| `texture` | `nil` | `StickerTexture` fibers inside the sheet. `nil` draws no fibers |
| `image` | `nil` | `StickerImage` masked by the sheet. `nil` leaves the color and fibers |
| `shadow` | `nil` | `StickerShadow` of the finished sheet. `nil` draws none |

`width` is the paper visible beyond the ink. The sheet extends `width + strokeWidth / 2` from the outline centerline. Torn chops use `Options.seed` and do not advance the sketch's random sequence. A `nil` seed uses a fixed tear seed. Grain uses `StickerTexture.seed`, then `Options.seed`, then a fixed seed. It does not advance the sketch sequence either.

### StickerShadow

One drop shadow of the solid sheet. It is not a SwiftUI `.shadow` on the view, so hatch gaps, crayon flakes, and glyph counters do not each cast a shadow. The blur follows the alpha of the finished cutout, including a torn or fully smooth edge, holes, and separate pieces. The shadow sits behind the paper and is not clipped to the fill. Fibers are painted after it.

```swift
.stickerBacking(
    width: 16,
    smoothness: 0.55,
    edge: .torn(),
    color: Color.white,
    texture: .paper(seed: 7),
    shadow: StickerShadow(opacity: 0.35, x: 0, y: 10, radius: 12, color: Color.black)
)
```

`StickerBacking.shadow(_:)` and `.shadow(opacity:x:y:radius:color:)` set the same value on an existing backing. `SketchGroup` takes the same `shadow` argument. A group casts one shadow for the shared sheet. A part's own shadow is ignored while that group backing is on.

| Parameter | Default | Description |
|-----------|---------|-------------|
| `opacity` | `0.35` | Strength, `0...1`. `0` draws nothing |
| `x` | `0` | Points to the right. Negative moves left |
| `y` | `8` | Points down. Negative moves up |
| `radius` | `8` | Blur in points. `0` is a hard edge |
| `color` | black | `UIColor`, or `Color` on the second initializer. Alpha multiplies `opacity` |

`x`, `y`, and `radius` are points in the canvas after `sketchTransform`. `sketchScale` does not multiply them. A SwiftUI scale on the whole view scales the rendered shadow with the sheet. A shadow with `opacity` `0`, or with no offset and no blur, is skipped. The canvas clips the blur, so inset the drawing by about `abs(x)`, `abs(y)`, and `radius * 2`, or the shadow is cut off. Paper alpha shows the shadow through the sheet. Grain does not.

### StickerTexture

| Parameter | Default | Description |
|-----------|---------|-------------|
| `amount` | `0.45` | Strength, `0...1`. `0` draws no fibers |
| `scale` | `11` | Grid spacing in points. Minimum `4` |
| `seed` | `nil` | Repeats the fibers. `nil` follows `Options.seed` |

`.paper()` and `.paper(amount:scale:seed:)` build that struct. Fibers are clipped to the sheet with the even-odd rule, so a hole stays clear. Grain does not change the sketch, and it is independent of smooth versus torn.

### StickerImage

Pass a decoded `UIImage`. Sketchy does not fetch a URL. `StickerImage(data:)` decodes PNG, JPEG, or another format `UIImage` can read, and returns nil when the bytes are not an image.

| Parameter | Default | Description |
|-----------|---------|-------------|
| `image` | none | Decoded image. The sheet silhouette is the mask |
| `placement` | `.tile` | `.tile` repeats. `.stretch` fills the bounding box. `.fill` aspect-fills it |
| `scale` | `0` | Tile: repeat width in points. `0` uses the image point size. Minimum 4. Stretch and fill: multiplier of the fitted size. `0` means 1 |
| `opacity` | `1` | `0...1`. The paper `color` shows through |

The color is painted first. Transparent image pixels and an opacity below 1 reveal it. Fibers, when also set, draw on top of the image. The same mask is used for `.smooth`, `.fullySmooth`, and `.torn`, for holes, and for a `SketchGroup` sheet. The image is painted after `StickerShadow`, so the picture does not cast its own shadow. A sheet that would need more than about 900 tiles is given a coarser repeat. When the offset falls back to a round dilation, the image covers the interior and the stroke margin and is kept out of hole interiors. Fibers on that fallback still clip to the interior only.

```swift
let paper = UIImage(named: "watercolor-paper") ?? UIImage()
RoughView()
    .fill(Color(red: 0.22, green: 0.48, blue: 0.34))
    .fillStyle(.hachure)
    .fillAngle(0)
    .stroke(Color(red: 0.12, green: 0.14, blue: 0.18))
    .stickerBacking(
        width: 32,
        smoothness: 1,
        image: StickerImage(image: paper, placement: .fill)
    )
    .circle()
```

The gallery and the demo use a square crop of a watercolor-paper photograph. Photo from Unsplash: [images.unsplash.com/photo-1604147706283-d7119b5b822c](https://images.unsplash.com/photo-1604147706283-d7119b5b822c). Free under the [Unsplash License](https://unsplash.com/license). The photographer's name could not be verified from the public photo page.

### StickerTear

| Parameter | Default | Description |
|-----------|---------|-------------|
| `depth` | `0` | Peak chip size in points. `0` means `max(3, width * 0.55)` |
| `length` | `16` | Nominal facet length in points. Minimum `4` |
| `jaggedness` | `0.35` | Extra nicks on a facet, `0...1` |

### What gets paper

| Contour | Result |
|---------|--------|
| Closed continuous outline (rectangle, ellipse, polygon, rounded rect, egg, closed arc) | Filled sheet around the shape |
| SVG subpath or glyph outline | Filled sheet. The path is fitted first, then the margin is in view points |
| Hole (a ring inside another) | Stays open. The same margin is cut into the hole |
| Second rough pass of the same contour | Not a second sheet |
| Line, curve, open arc, legacy per-edge stroke | Paper ribbon of width `strokeWidth + 2 * width`, not a filled cutout |

`.strokeContinuity(.legacy)` draws rectangles and polygons as open edge strokes, so the backing is a ribbon along each edge. Use `.continuous` (the default) for a die-cut sheet.

`.smooth` draws curves between real corners, so star points and rectangle corners stay sharp. A sampled egg can still show those corners. `.fullySmooth()` or `.fullySmooth(radius:)` is a separate choice: the tangent stays continuous all the way around, including the closed seam, and silhouette corners are rounded. `radius` `0` picks a length from the outline that removes sampled facets. That mode offsets along the outward normal and then blurs, so a concave sample cannot fold into an inward notch. `.smooth` and `.torn` still use a clamped miter: a miter longer than about 3.2 times the margin is beveled. `.torn` keeps the chopped straight facets. `smoothness` still only chooses the rough outline or the input silhouette. A continuous outline that returns to its start, including an egg or ellipse with no explicit close, is a filled sheet. A notch tighter than the margin, or a torn edge that would cross itself, does not emit a self-intersecting fill. Tear depth is reduced first. If the offset still crosses, that closed contour falls back to a round dilation (filled centerline plus a round stroke). Grain on that fallback clips to the interior; the dilation stroke stays flat.

Crayon and watercolor paint after the sheet, so the paper shows past the mark. Wax grit and a wet fringe can extend past the nominal stroke. Give those brushes a larger `width` if the texture should stay on the paper. The same is true of a group: the hull includes half of each part's nominal stroke, then `width`. Flakes past that stroke can still cross a tight margin.

### SketchGroup

Several separate drawings can share one sheet. Stacking `RoughView`s does not do this: each view still cuts its own paper, so a wing sitting on a body grows a white outline on the body. `SketchGroup` unions the parts first.

```swift
SketchGroup {
    RoughView()
        .fill(Color(red: 0.20, green: 0.48, blue: 0.78))
        .fillStyle(.solid)
        .stroke(Color(red: 0.12, green: 0.14, blue: 0.18))
        .strokeWidth(3)
        .roughness(0.8)
        .seed(7)
        .draw(Circle(x: 70, y: 80, diameter: 90))
    SketchPart(
        RoughView()
            .fill(Color(red: 0.86, green: 0.36, blue: 0.28))
            .fillStyle(.solid)
            .stroke(Color(red: 0.12, green: 0.14, blue: 0.18))
            .strokeWidth(3)
            .roughness(0.8)
            .seed(7)
            .draw(Circle(x: 70, y: 80, diameter: 64))
    )
    .sketchOffset(x: 46, y: 8)
}
.stickerBacking(
    width: 16,
    smoothness: 0.55,
    edge: .torn(StickerTear(depth: 6, length: 16, jaggedness: 0.3)),
    color: Color.white,
    texture: .paper(seed: 7)
)
.seed(7)
.frame(width: 220, height: 180)
```

This is an explicit Sketchy group. It does not look through a SwiftUI `Group`, `VStack`, or `.offset` / `.scaleEffect` / `.rotationEffect` on a child. Those modifiers wrap the view after Sketchy has drawn it. Use `.sketchOffset`, `.sketchScale(_:around:)`, `.sketchRotation(_:around:)`, or `.sketchTransform` on a `SketchPart`. The anchor is in that part's coordinates and defaults to zero. `.sketchTransform` on the group runs after every part transform and moves the sheet with the art.

Child SVG paths are not fitted one-by-one into the view. A `Path(d:)` keeps the coordinates you wrote. Scale or move the part, or the whole group, yourself. Native rectangles, circles, and polygons use the same point space. Stroke width, fill weight, and backing width stay in points. A scale of 2 does not double the stroke.

The union is vector geometry. Each closed outline is offset by half that part's stroke (a hole shrinks, an exterior grows). Open strokes become the filled ribbon of that stroke. The rings are split where they cross, and an edge is kept only where one side is ink and the other is not. Overlaps become one exterior. A hole remains only where no part covers it. Shapes that do not touch stay separate. A shared corner does not grow a bridge. A part with fill and stroke both effectively clear is skipped. A fill-only or stroke-only part is included.

While the group backing has a width above 0, a part's own `.stickerBacking` is not drawn. Set the group backing to nil and each part is an ordinary `RoughView` again, including its own paper. `.seed` on the group repeats the torn edge. Nil uses the first part's `Options.seed`, then a fixed seed. Grain still follows `StickerTexture.seed`, then that same seed. `shadow` on the group backing is one shadow for that shared sheet. It follows the merged outline, so a child edge inside the union does not cast its own.

Roughness and crayon grit can extend past the nominal stroke. The sheet does not chase every flake. Increase `width` when the wax should stay on the paper. The union walks every outline edge against every other edge, so a group of very dense paths costs more than one shape. It does not rasterize the views.

The default color is white. On a white or cream background the margin disappears. Put the view on a contrasting surface.

---

## Animation

### AnimationSpeed

```swift
public enum AnimationSpeed: Sendable {
    case slow    // 600ms between steps
    case medium  // 300ms between steps
    case fast    // 100ms between steps
}
```

### AnimationVariance

```swift
public enum AnimationVariance: Sendable {
    case veryLow  // 0.5% variation
    case low      // 1% variation
    case medium   // 5% variation
    case high     // 10% variation
}
```

### AnimationConfig

```swift
public struct AnimationConfig: Sendable {
    public let steps: Int
    public let speed: AnimationSpeed
    public let variance: AnimationVariance
    public let seed: UInt64?    // nil randomizes each animation run
    
    public init(
        steps: Int = 4,          // Minimum 2
        speed: AnimationSpeed = .medium,
        variance: AnimationVariance = .medium,
        seed: UInt64? = nil      // passed to PathVarianceGenerator as baseSeed
    )
    
    public static let `default`
}
```

### AnimatedRoughView

```swift
public struct AnimatedRoughView: View {
    public init(
        config: AnimationConfig = .default,
        @ViewBuilder content: () -> RoughView
    )
    
    public init(
        config: AnimationConfig = .default,
        roughView: RoughView
    )
    
    public init(
        steps: Int = 4,
        speed: AnimationSpeed = .medium,
        variance: AnimationVariance = .medium,
        @ViewBuilder content: () -> RoughView
    )
}
```

### Animation Examples

```swift
// Using .animated() modifier
RoughView()
    .fill(.red)
    .fillStyle(.hachure)
    .circle()
    .animated()
    .frame(width: 100, height: 100)

// Custom animation
RoughView()
    .fill(.green)
    .circle()
    .animated(steps: 6, speed: .slow, variance: .high)
    .frame(width: 100, height: 100)

// Using AnimatedRoughView directly
AnimatedRoughView(
    config: AnimationConfig(steps: 8, speed: .medium, variance: .low)
) {
    RoughView()
        .fill(.blue)
        .fillStyle(.crossHatch)
        .rectangle()
}
.frame(width: 150, height: 100)
```

### Contour drift

`.animated()` varies a finished drawing. `.animatedContour(angle:speed:)` is
separate: it scrolls a `.contour` fill at `speed` points per second along
`angle`. The strokes stay clipped, including even-odd holes, and wrap as a
stable seeded field. Pin one frame with `.contourDrift(angle:speed:phase:)`
and `speed` `0`.

```swift
RoughView()
    .fill(.green)
    .fillStyle(.contour)
    .contourGuide(.arc(center: ContourPoint(x: 80, y: 220), radius: 180))
    .contourIntensity(from: 1, to: 0.4, angle: 90)
    .seed(19)
    .rectangle()
    .animatedContour(angle: 90, speed: 24)
    .frame(width: 160, height: 120)
```

---

## Stroke Continuity

### Overview

Native curved shapes (circle, ellipse, arc, egg, rounded-rectangle
corners, polygons, lines) can be generated in one of two modes:

| Mode | How outlines are built |
|---|---|
| `.continuous` (default) | Emit a small fixed number of true cubic Beziers that match the underlying parametric shape. A circle is 4 cubics per pass; polygon edges share endpoints with their neighbors so a closed shape is one continuous subpath. |
| `.legacy` | Sample `curveStepCount` points around the perimeter and stitch them with Catmull-Rom→Bezier conversion. Each "step" becomes its own short cubic — increasing `curveStepCount` for smoothness produces *more* visible polygon facets. |

The default is `.continuous`. Use `RoughView.strokeContinuity(.legacy)`
only when you specifically need rough.js-compatible sampled outlines.

### Why `.continuous` is the default

- Drawing large curved shapes where polygonal facets become visible.
- Wanting a closed subpath (one `Move` + cubics + `Close`) for downstream
  consumers like `StrokeToFillConverter` or the Metal `RibbonMeshBuilder`.
- Reducing the number of operations in cached drawings (a `.continuous`
  circle uses ~8 cubics vs. ~18 for `.legacy` — smaller cache
  entries and faster path-element iteration during animation).

### Scope

Affects: `line`, `rectangle`, `ellipse`, `circle`, `linearPath`,
`polygon`, `arc`, `roundedRectangle`, `egg`.

Does **not** affect `curve`, SVG paths, or text. `curve` stays on the
sampled generator. SVG and text glyphs are rendered through
`SVGPathRenderer`, which already preserves the authored cubic and
quadratic Beziers — only their endpoints and control handles are
jittered. The `strokeContinuity` setting is exposed on `RoughText` for
API parity but has no effect on glyph rendering.

### Example

```swift
RoughView()
    .stroke(.systemTeal)
    .strokeWidth(3)
    .circle()
    .frame(width: 200, height: 200)
```

Legacy compatibility:
```swift
RoughView()
    .strokeContinuity(.legacy)
    .circle()
```

### Reference

```swift
public enum StrokeContinuity: Equatable, Hashable, Sendable {
    case legacy
    case continuous
}

public extension RoughView {
    func strokeContinuity(_ value: StrokeContinuity) -> Self
}

public extension RoughText {
    func strokeContinuity(_ value: StrokeContinuity) -> Self
}
```

The mode is part of `Options.cacheHash` and `DrawingCacheKey`, so legacy
and continuous drawings of the same shape are cached as separate entries
(no stale results when toggling at runtime). Ellipse and circle outlines
use the same resolved radii as the fill in both modes.

---

## Engine & Caching

### Engine

```swift
@MainActor
public final class Engine {
    public static let shared: Engine
    
    public init()
    
    // Get/create generator for size
    public func generator(size: CGSize) -> NativeGenerator
    
    // Generate drawing with caching
    public func generate(
        drawable: Drawable,
        options: Options,
        size: CGSize
    ) -> Drawing?
    
    // Clear all caches
    public func clearCaches()
    
    // Cache statistics
    public var cacheStats: (generators: Int, drawings: Int, hitRate: Double)
}
```

### Cache Management

```swift
// Clear caches when needed
Engine.shared.clearCaches()

// Monitor cache performance
let stats = Engine.shared.cacheStats
print("Generators: \(stats.generators)")
print("Drawings: \(stats.drawings)")
print("Hit rate: \(String(format: "%.1f%%", stats.hitRate * 100))")

// Clear on memory warning
NotificationCenter.default.addObserver(
    forName: UIApplication.didReceiveMemoryWarningNotification,
    object: nil,
    queue: .main
) { _ in
    Engine.shared.clearCaches()
}
```

---

## Common Patterns

### Pattern 1: Simple Centered Shape

```swift
RoughView()
    .fill(.yellow)
    .stroke(.black)
    .strokeWidth(2)
    .rectangle()
    .frame(width: 200, height: 100)
```

### Pattern 2: Styled Button Background

```swift
ZStack {
    RoughView()
        .fill(.blue)
        .stroke(.darkGray)
        .strokeWidth(2)
        .roundedRectangle(cornerRadius: 12)
    
    Text("Button")
        .foregroundColor(.white)
}
.frame(width: 120, height: 44)
```

### Pattern 3: Hand-Drawn Text Button

```swift
ZStack {
    RoughView()
        .fill(.white)
        .stroke(.black)
        .strokeWidth(2.5)
        .roundedRectangle(cornerRadius: 8)
    
    RoughView()
        .fill(.orange)
        .stroke(.black)
        .strokeWidth(2)
        .text("CLICK!", font: .systemFont(ofSize: 24, weight: .heavy))
}
.frame(width: 150, height: 60)
```

### Pattern 4: Custom SVG Shape

```swift
let heartPath = "M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z"

RoughView()
    .fill(.red)
    .stroke(.darkRed)
    .fillStyle(.solid)
    .draw(Path(d: heartPath))
    .frame(width: 100, height: 100)
```

### Pattern 5: Animated Loading Indicator

```swift
RoughView()
    .fill(.blue)
    .fillStyle(.hachure)
    .circle()
    .animated(steps: 8, speed: .medium, variance: .medium)
    .frame(width: 60, height: 60)
```

### Pattern 6: Gradient Fill Effect

```swift
RoughView()
    .fill(.purple)
    .fillStyle(.hachure)
    .fillSpacing(2)
    .fillSpacingPattern([1, 1, 2, 3, 5, 8, 13])  // Fibonacci
    .circle()
    .frame(width: 150, height: 150)
```

### Pattern 7: Scribble Fill with Variable Density

```swift
RoughView()
    .fill(.green)
    .fillStyle(.scribble)
    .scribble(
        origin: 45,
        tightnessPattern: [5, 15, 30, 15, 5],  // Sparse-dense-sparse
        curvature: 20
    )
    .rectangle()
    .frame(width: 200, height: 150)
```

### Pattern 8: Calligraphic Stroke

```swift
RoughView()
    .stroke(.black)
    .strokeWidth(6)
    .brushProfile(.calligraphic)
    .draw(Curve(points: [
        Point(x: 10, y: 50),
        Point(x: 50, y: 10),
        Point(x: 100, y: 90),
        Point(x: 150, y: 50)
    ]))
    .frame(width: 160, height: 100)
```

---

### Image silhouette shadow

`SilhouetteShadow` is not `StickerShadow`. It takes a `UIImage` or a `CGImage` mask, replaces the colour, and draws the alpha with an affine transform around an anchor.

```swift
RoughView()
    .draw(SilhouetteShadow.tree(image: sprite, at: CGPoint(x: 120, y: 160)))
```

| Parameter | Default | Meaning |
| --- | --- | --- |
| `color` | rgb(22, 48, 14) | Replaces the image colour. Alpha multiplies `opacity`. |
| `opacity` | `0.42` | `0` draws nothing. |
| `transform` | skew `-0.58`, squash `0.32` | Applied around `anchor`. |
| `anchor` | required | Image point, y down from the top, that stays fixed. |
| `position` | required | Where `anchor` lands in the view. |

`footAnchor(in:)` is the middle of the lowest row with alpha above 20. `.tree(image:at:)` uses that anchor. The view paints the shadow directly. It does not call the generator, so `Options.seed` and the drawing cache are unchanged. The same image and transform repeat the same pixels.

---

## Troubleshooting

### Issue: Inner shadow covers the background

The shadow is clipped to the shape. A pixel outside the outline is unchanged. A hole in an SVG path stays empty. `StickerShadow` is the one that paints behind the paper and can extend past the sheet.

### Issue: Shape Not Visible

**Causes & Solutions:**
1. Missing `.frame()` - Add explicit frame size
2. Clear fill/stroke colors - Set `.fill()` or `.stroke()` to visible colors
3. Zero dimensions - Ensure width and height > 0

### Issue: Text Not Centered

**Solution:** Use the `.text()` modifier (not `Text` drawable):
```swift
// ✅ Correct - auto-centered
RoughView().text("Hello", font: .systemFont(ofSize: 32))

// ❌ Wrong - positioned at origin
RoughView().draw(Text("Hello", font: .systemFont(ofSize: 32)))
```

### Issue: Animation Not Smooth

**Solutions:**
1. Reduce animation steps (4-6 is usually optimal)
2. Use `.veryLow` or `.low` variance
3. Simplify shapes (fewer fill lines)

### Issue: Memory Usage High

**Solution:** Clear caches periodically:
```swift
Engine.shared.clearCaches()
```

### Issue: Width stops do not change the stroke

**Causes & Solutions:**
1. The width at the join is the width at the start of the loop. A taper that reaches 0 there pinches the ring. Use `.variable` or `.widthStops` whose start width is the width you want at the join.
2. `.brushProfile(...)` was called after `.widthStops` and replaced the stops. Set the brush first. `RoughText` uses the same order.
3. `.brushProfile(.crayon)` does not use thickness profiles. Crayon width is `strokeWidth` plus `widthVariation`.
4. The numbers in `.widthStops` are points. A non-empty list ignores `strokeWidth`.

### Issue: Sticker margin is missing or the sheet looks wrong

**Causes & Solutions:**
1. The default paper is white. On a white or paper-colored background it blends in. Use a contrasting surface, or set `StickerBacking.color`.
2. `width` of `0`, or no `.stickerBacking`, draws nothing.
3. `.strokeContinuity(.legacy)` and open contours (lines, curves, open arcs) get a ribbon, not a filled cutout. Closed sheets need `.continuous`, the default.
4. A margin thinner than the roughness can let the second sketch pass cross the paper. Increase `width`.
5. Crayon grit and watercolor fringe extend past `strokeWidth`. Increase `width` if that texture should stay on the sheet.
6. A stack of `RoughView`s gives each shape its own sheet. Use `SketchGroup` when several shapes should share one cutout. SwiftUI `.offset`, `.scaleEffect`, and `.rotationEffect` are not part of that silhouette. Use `.sketchOffset`, `.sketchScale`, and `.sketchRotation`.
7. Inside a `SketchGroup`, `Path(d:)` is not auto-fitted to the view. Place it with `.sketchTransform`.
8. A sticker shadow is clipped by the view bounds. Leave padding of about `abs(offset) + radius * 2`. `opacity` `0` draws no shadow.

### Issue: Drawing Changes Every Redraw

**Solution:** Set `.seed(_)` (or `Options.seed`) so roughness and fill wobble repeat. Crayon grain repeats from `CrayonStyle.seed`. Animation frames repeat when `AnimationConfig.seed` is set.

### Issue: Fill Pattern Too Dense/Sparse

**Adjust:**
- `.fillSpacing()` - Higher = sparser
- `.fillWeight()` - Higher = thicker lines
- `.fillAngle()` - Change line direction

### Issue: SVG Path Not Rendering

**Check:**
1. Valid SVG path syntax
2. Path has content (not just whitespace)
3. Use `.draw(Path(d: svgString))` not `.draw(Path(d: ""))`

---

## Version Information

- **Package:** Sketchy
- **Version:** 1.7.0
- **Minimum iOS:** 17.0
- **Swift:** 5.9+
- **Rendering:** Native Swift (no JavaScript bridge)

---

## License

MIT License - See LICENSE file for details.

