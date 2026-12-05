import AppKit
import AutoApproverCore
import ImageIO
import SwiftUI

/// The bird's frame, as the card lays it out: at the right, centred. `artwork` is its side; 0
/// leaves the hero without a picture, for a narrow pane.
private func birdFrame(in size: CGSize, artwork: CGFloat, inset: CGFloat) -> CGRect {
    CGRect(x: size.width - inset - artwork, y: (size.height - artwork * 0.745) / 2, width: artwork, height: artwork * 0.745)
}

/// In pixels: the pictures' declared resolution would size them in points.
private func pixels(_ image: NSImage) -> CGSize {
    guard let bitmap = image.representations.first else { return image.size }
    return CGSize(width: bitmap.pixelsWide, height: bitmap.pixelsHigh)
}

private func picture(_ name: String) -> NSImage? {
    Bundle.main.url(forResource: name, withExtension: "png").flatMap(NSImage.init(contentsOf:))
}

/// Light that falls through a canopy or a window, out of focus behind the scene.
private func backdrop(_ context: inout GraphicsContext, _ size: CGSize, light: [Color], glow: Color) {
    context.fill(Path(CGRect(origin: .zero, size: size)),
                 with: .linearGradient(Gradient(colors: light), startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
    context.drawLayer { layer in
        layer.addFilter(.blur(radius: 50))
        layer.fill(Path(ellipseIn: CGRect(x: size.width * 0.1, y: -size.height * 0.3, width: size.width * 0.6, height: size.height * 0.8)),
                   with: .color(.white.opacity(0.7)))
        layer.fill(Path(ellipseIn: CGRect(x: -size.width * 0.1, y: size.height * 0.6, width: size.width * 0.5, height: size.height * 0.7)),
                   with: .color(glow.opacity(0.35)))
        layer.fill(Path(ellipseIn: CGRect(x: size.width * 0.6, y: -size.height * 0.2, width: size.width * 0.5, height: size.height * 0.6)),
                   with: .color(glow.opacity(0.3)))
    }
}

/// The sound of a strike, in a bubble: it pops in, holds and fades before the next strike,
/// which sets its bubble at `other` instead of `at`. `unit` sizes it, and its tail curls down
/// from `tail`, a fraction of its width from its middle, towards what was struck.
private func drawBubble(_ word: String, in context: inout GraphicsContext, at: CGPoint, other: CGPoint,
                        unit: CGFloat, tail: CGFloat, age: Int, odd: Bool) {
    let text = context.resolve(Text(word).font(.system(size: unit * 0.17, weight: .semibold, design: .rounded)).foregroundColor(coral))
    let measured = text.measure(in: CGSize(width: unit, height: unit))
    let width = measured.width + unit * 0.16, height = measured.height + unit * 0.07
    let place = odd ? other : at
    var bubble = context
    bubble.opacity = [1, 1, 1, 0.45][age]
    bubble.translateBy(x: place.x, y: place.y - CGFloat(age))
    bubble.rotate(by: .degrees(odd ? 5 : -5))
    let scale = [0.62, 1.08, 1, 0.98][age]
    bubble.scaleBy(x: scale, y: scale)
    var shape = Path(roundedRect: CGRect(x: -width / 2, y: -height / 2, width: width, height: height), cornerRadius: height / 2, style: .continuous)
    let foot = CGPoint(x: width * tail, y: height / 2 - 1), lean: CGFloat = tail < 0 ? -1 : 1
    shape.move(to: CGPoint(x: foot.x - lean * unit * 0.05, y: foot.y))
    shape.addQuadCurve(to: CGPoint(x: foot.x + lean * unit * 0.05, y: foot.y + unit * 0.07),
                       control: CGPoint(x: foot.x - lean * unit * 0.01, y: foot.y + unit * 0.05))
    shape.addQuadCurve(to: CGPoint(x: foot.x + lean * unit * 0.04, y: foot.y),
                       control: CGPoint(x: foot.x + lean * unit * 0.02, y: foot.y + unit * 0.03))
    shape.closeSubpath()
    bubble.drawLayer { layer in
        layer.addFilter(.shadow(color: .black.opacity(0.16), radius: 6, y: 2))
        layer.fill(shape, with: .color(.white))
    }
    bubble.draw(text, at: .zero)
}

/// What the scene shows at a moment: the flight's phase while it animates, else the still frame.
private func phase(of flight: Flight, at date: Date, animates: Bool) -> Flight.Phase {
    animates ? flight.phase(at: date) : .pecking(Demo.on ? Demo.frame : 0)
}

/// Where a flight's frames go: its GIF frames more of the scene than the pecking loop's, reaching
/// above the card's top edge and past its right one, so the bird arrives and leaves from beyond
/// them. `above`, `wide` and `tall` are fractions of the loop's frame.
private struct FlightFrame {
    let above: CGFloat, wide: CGFloat, tall: CGFloat

    func rect(around frame: CGRect) -> CGRect {
        CGRect(x: frame.minX, y: frame.minY - frame.height * above, width: frame.width * wide, height: frame.height * tall)
    }
}

/// The woodpecker for a phase: the loop's frame in place while it pecks, the flight's on its way
/// in and out.
private func drawBird(_ loop: PeckFrames, flying: PeckFrames, framed: FlightFrame, _ phase: Flight.Phase,
                      in context: inout GraphicsContext, frame: CGRect) {
    let (image, rect): (CGImage?, CGRect) = switch phase {
    case .gone: (nil, frame)
    case .pecking(let index): (loop.image(index), frame)
    case .arriving(let index): (flying.image(index), framed.rect(around: frame))
    case .leaving(let index): (flying.image(Flight.arrivalFrames + index), framed.rect(around: frame))
    }
    if let image { context.draw(Image(decorative: image, scale: 1), in: rect) }
}

/// The hero while auto-approve is paused: in a wood, the woodpecker pecks a twig that rises from
/// the leafy branch coming in from the card's right edge, and the leaf hanging from the twig
/// swings. The bird is the GIF's frame; the twig and the leaf are drawn here, on the same clock,
/// shaken by the angle the generator's shake file gives that frame while the bird pecks.
struct WoodlandScene: View {
    let artwork: CGFloat
    let inset: CGFloat
    let animates: Bool
    let flight: Flight

    private static let light = [Color(red: 0.97, green: 0.95, blue: 0.88), Color(red: 0.86, green: 0.90, blue: 0.78)]
    private static let green = Color(red: 0.62, green: 0.78, blue: 0.36)
    private static let branch = picture("branch"), twig = picture("twig"), leaf = picture("leaf")
    private static let frames = PeckFrames(gif: "woodland", values: "shake")
    private static let flying = PeckFrames(gif: "woodland-flight")
    private static let framed = FlightFrame(above: 155.0 / 380, wide: 665.0 / 510, tall: 535.0 / 380)

    var body: some View {
        ZStack {
            Canvas { context, size in
                backdrop(&context, size, light: Self.light, glow: Self.green)
                guard artwork > 0, let branch = Self.branch else { return }
                let frame = birdFrame(in: size, artwork: artwork, inset: inset)
                // The branch's cut end leaves the card at its right edge; its upper side passes just
                // under the bird and takes the twig.
                let width = artwork * 2.0
                let height = width * pixels(branch).height / pixels(branch).width
                let rect = CGRect(x: size.width + 8 - width * 0.955, y: frame.minY + frame.height * 0.9 - height * 0.55,
                                  width: width, height: height)
                context.drawLayer { layer in
                    layer.addFilter(.shadow(color: .black.opacity(0.18), radius: 10, y: 8))
                    layer.drawLayer { art in
                        art.draw(Image(nsImage: branch), in: rect)
                        // The branch's far end fades out before the text, which stays legible.
                        art.blendMode = .destinationOut
                        art.fill(Path(CGRect(x: 0, y: 0, width: frame.minX, height: size.height)),
                                 with: .linearGradient(Gradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.75),
                                                                        .init(color: .clear, location: 1)]),
                                                       startPoint: .zero, endPoint: CGPoint(x: frame.minX, y: 0)))
                    }
                }
            }
            TimelineView(.animation(minimumInterval: 1 / Flight.rate, paused: !animates)) { timeline in
                let now = phase(of: flight, at: timeline.date, animates: animates)
                let pecking: Int? = if case .pecking(let index) = now { index } else { nil }
                Canvas { context, size in
                    guard artwork > 0 else { return }
                    let frame = birdFrame(in: size, artwork: artwork, inset: inset)
                    let shake = pecking.map(Self.frames.value) ?? 0
                    if let twig = Self.twig { Self.draw(twig, in: &context, frame: frame, shake: shake) }
                    if let leaf = Self.leaf {
                        let clock = animates ? timeline.date.timeIntervalSinceReferenceDate * Flight.rate : Double(pecking ?? 0)
                        Self.draw(leaf: leaf, in: &context, frame: frame, shake: shake,
                                  sway: Self.sway(clock: clock, sinceStrike: pecking.flatMap(PeckFrames.sinceStrike)))
                    }
                    drawBird(Self.frames, flying: Self.flying, framed: Self.framed, now, in: &context, frame: frame)
                    // Above the bird's head, clear of the leaf.
                    if let index = pecking, let struck = PeckFrames.strike(index) {
                        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: frame.minX + frame.width * x, y: frame.minY + frame.height * y) }
                        drawBubble("tock", in: &context, at: point(0.86, 0.17), other: point(0.79, 0.08),
                                   unit: frame.width * 0.36, tail: -0.2, age: struck.age, odd: struck.odd)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// The twig rises out of the bark at the foot of the bird's frame to where the GIF hangs the
    /// leaf, both ends as fractions of that frame, and shakes about its foot; the picture's base
    /// fades into the bark.
    private static func draw(_ twig: NSImage, in context: inout GraphicsContext, frame: CGRect, shake: Double) {
        let base = CGPoint(x: frame.minX + frame.width * 0.6157, y: frame.maxY)
        let tip = CGPoint(x: frame.minX + frame.width * 0.6863, y: frame.minY + frame.height * 0.3316)
        let pictureBase = CGPoint(x: 15.1, y: 221.3), pictureTip = CGPoint(x: 417.4, y: 135.8)
        let angle = atan2(tip.y - base.y, tip.x - base.x) - atan2(pictureTip.y - pictureBase.y, pictureTip.x - pictureBase.x)
        let scale = hypot(tip.x - base.x, tip.y - base.y) / hypot(pictureTip.x - pictureBase.x, pictureTip.y - pictureBase.y)
        var placed = context
        placed.translateBy(x: base.x, y: base.y)
        placed.rotate(by: .degrees(shake))
        placed.rotate(by: .radians(angle))
        placed.scaleBy(x: scale, y: scale)
        placed.translateBy(x: -pictureBase.x, y: -pictureBase.y)
        placed.draw(Image(nsImage: twig), in: CGRect(origin: .zero, size: pixels(twig)))
    }

    /// The leaf hangs by its stalk from the twig's tip, rising up and to the left, and shakes
    /// with the twig about its foot. The generator placed it in the scene's units, 510 to the
    /// frame's width.
    private static func draw(leaf: NSImage, in context: inout GraphicsContext, frame: CGRect, shake: Double, sway: Double) {
        let foot = CGPoint(x: frame.minX + frame.width * 0.6157, y: frame.maxY)
        let tip = CGPoint(x: frame.minX + frame.width * 0.6863, y: frame.minY + frame.height * 0.3316)
        let stalk = CGPoint(x: 1152, y: 190)
        var placed = context
        placed.translateBy(x: foot.x, y: foot.y)
        placed.rotate(by: .degrees(shake))
        placed.translateBy(x: tip.x - foot.x, y: tip.y - foot.y)
        placed.rotate(by: .degrees(sway + 45))
        let scale = frame.width / 510 * 190 / hypot(stalk.x - 2, stalk.y - 420)
        placed.scaleBy(x: scale, y: scale)
        placed.translateBy(x: -stalk.x, y: -stalk.y)
        placed.draw(Image(nsImage: leaf), in: CGRect(origin: .zero, size: pixels(leaf)))
    }

    /// The leaf's swing in degrees: slow in the air, on the clock in frames, and a wobble that
    /// dies away after each strike.
    private static func sway(clock: Double, sinceStrike: Int?) -> Double {
        let wobble = sinceStrike.map { $0 < 12 ? 3 * exp(-Double($0) / 3) * sin(Double($0) * 1.7) : 0 } ?? 0
        return 1.6 * sin(2 * .pi * clock / 48) + wobble
    }
}

/// The hero while auto-approve runs: the woodpecker hovers over a big **Y** key and presses it,
/// as a person answers yes in a terminal. The bird is the GIF's frame; the key is drawn here, on
/// the same clock, pressed as deep as the generator's press file says at that frame.
struct KeyScene: View {
    let artwork: CGFloat
    let inset: CGFloat
    let animates: Bool
    let flight: Flight

    private static let light = [Color(red: 0.99, green: 0.96, blue: 0.91), Color(red: 0.98, green: 0.86, blue: 0.77)]
    private static let frames = PeckFrames(gif: "woodpecker", values: "press")
    private static let flying = PeckFrames(gif: "woodpecker-flight")
    private static let framed = FlightFrame(above: 169.0 / 327.56, wide: 572.0 / 438, tall: 496.56 / 327.56)

    var body: some View {
        ZStack {
            Canvas { context, size in backdrop(&context, size, light: Self.light, glow: coral) }
            TimelineView(.animation(minimumInterval: 1 / Flight.rate, paused: !animates)) { timeline in
                let now = phase(of: flight, at: timeline.date, animates: animates)
                let pecking: Int? = if case .pecking(let index) = now { index } else { nil }
                Canvas { context, size in
                    guard artwork > 0 else { return }
                    let frame = birdFrame(in: size, artwork: artwork, inset: inset)
                    // Where the beak strikes and how wide the key is, as fractions of the GIF's frame.
                    let strike = CGPoint(x: frame.minX + frame.width * 0.29, y: frame.minY + frame.height * 0.6493)
                    let side = frame.width * 0.396
                    Self.drawKey(in: &context, strike: strike, side: side, press: pecking.map(Self.frames.value) ?? 0)
                    drawBird(Self.frames, flying: Self.flying, framed: Self.framed, now, in: &context, frame: frame)
                    if let index = pecking, let struck = PeckFrames.strike(index) {
                        drawBubble("tick", in: &context, at: CGPoint(x: strike.x - side * 0.5, y: strike.y - side * 0.6),
                                   other: CGPoint(x: strike.x - side * 0.16, y: strike.y - side * 0.74),
                                   unit: side, tail: 0.18, age: struck.age, odd: struck.odd)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// A keycap seen from the front and above: a dished top in perspective, a front wall and two
    /// side walls tapering up to it, in a dark well. Pressed, the top sinks and the walls shorten;
    /// the beak's strike lands on the top's right half.
    private static func drawKey(in context: inout GraphicsContext, strike: CGPoint, side: CGFloat, press: Double) {
        let origin = CGPoint(x: strike.x - side * 0.62, y: strike.y - side * 0.3)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: origin.x + x * side, y: origin.y + y * side) }
        func shape(_ corners: [(CGFloat, CGFloat, CGFloat)]) -> Path {
            let points = corners.map { point($0.0, $0.1) }
            return Path { path in
                path.move(to: CGPoint(x: (points[0].x + points[points.count - 1].x) / 2, y: (points[0].y + points[points.count - 1].y) / 2))
                for (index, corner) in points.enumerated() {
                    path.addArc(tangent1End: corner, tangent2End: points[(index + 1) % points.count], radius: corners[index].2 * side)
                }
                path.closeSubpath()
            }
        }
        func vertical(_ colors: [Color], _ path: Path) -> GraphicsContext.Shading {
            let box = path.boundingRect
            return .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: box.midX, y: box.minY), endPoint: CGPoint(x: box.midX, y: box.maxY))
        }
        func across(_ stops: [Gradient.Stop], _ path: Path) -> GraphicsContext.Shading {
            let box = path.boundingRect
            return .linearGradient(Gradient(stops: stops), startPoint: CGPoint(x: box.minX, y: 0), endPoint: CGPoint(x: box.maxX, y: 0))
        }
        let sink = 0.08 * press
        let ground = CGRect(origin: point(-0.08, 0.57), size: CGSize(width: side * 1.16, height: side * 0.2))
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: side * 0.06))
            layer.fill(Path(ellipseIn: ground), with: .color(.black.opacity(0.22 + 0.06 * press)))
        }
        let well = shape([(-0.035, 0.55, 0.07), (1.035, 0.55, 0.07), (1.035, 0.71, 0.07), (-0.035, 0.71, 0.07)])
        context.fill(well, with: vertical([Color(red: 0.3, green: 0.22, blue: 0.2), Color(red: 0.13, green: 0.09, blue: 0.08)], well))
        context.stroke(well, with: .color(.white.opacity(0.12)), lineWidth: 0.8)

        let walls = shape([(0.1, 0.03 + sink, 0.05), (0.9, 0.03 + sink, 0.05), (1, 0.66, 0.07), (0, 0.66, 0.07)])
        context.fill(walls, with: vertical([Color(red: 0.88, green: 0.34, blue: 0.21), Color(red: 0.64, green: 0.17, blue: 0.13)], walls))
        // Light from the left: the left wall catches it, the right one turns from it.
        context.fill(walls, with: across([.init(color: .white.opacity(0.2), location: 0), .init(color: .clear, location: 0.16),
                                          .init(color: .clear, location: 0.84), .init(color: .black.opacity(0.22), location: 1)], walls))
        let front = shape([(0.12, 0.38 + sink, 0.02), (0.88, 0.38 + sink, 0.02), (0.985, 0.655, 0.06), (0.015, 0.655, 0.06)])
        context.fill(front, with: vertical([Color(red: 0.93, green: 0.4, blue: 0.24), Color(red: 0.76, green: 0.23, blue: 0.16)], front))
        context.fill(front, with: across([.init(color: .white.opacity(0.08), location: 0), .init(color: .clear, location: 0.3),
                                          .init(color: .black.opacity(0.1), location: 1)], front))
        context.stroke(walls, with: .color(.white.opacity(0.14)), lineWidth: 0.8)

        let top = shape([(0.15, sink, 0.07), (0.85, sink, 0.07), (0.88, 0.38 + sink, 0.06), (0.12, 0.38 + sink, 0.06)])
        context.drawLayer { layer in
            // The top's lip throws a thin shadow on the front wall.
            layer.addFilter(.shadow(color: .black.opacity(0.22), radius: 1.5, y: 1.2))
            layer.fill(top, with: vertical([Color(red: 1, green: 0.67, blue: 0.47), Color(red: 0.98, green: 0.5, blue: 0.31)], top))
        }
        // The top is dished: lit in its hollow, darker towards its rim.
        let box = top.boundingRect
        context.fill(top, with: .radialGradient(Gradient(colors: [.white.opacity(0.24), .clear, .black.opacity(0.07)]),
                                                center: CGPoint(x: box.midX - box.width * 0.1, y: box.midY - box.height * 0.12),
                                                startRadius: 0, endRadius: box.width * 0.6))
        context.stroke(top, with: .linearGradient(Gradient(colors: [.white.opacity(0.55), .white.opacity(0.12)]),
                                                  startPoint: CGPoint(x: box.midX, y: box.minY), endPoint: CGPoint(x: box.midX, y: box.maxY)),
                       lineWidth: 1)
        // The legend lies on the top, foreshortened with it, and is printed into it.
        var legend = context
        legend.translateBy(x: box.midX, y: box.midY)
        legend.scaleBy(x: 1, y: 0.8)
        let glyph = Text("Y").font(.system(size: side * 0.27, weight: .bold, design: .rounded))
        legend.draw(glyph.foregroundColor(Color(red: 0.55, green: 0.15, blue: 0.08).opacity(0.35)), at: CGPoint(x: 0, y: 1))
        legend.draw(glyph.foregroundColor(.white.opacity(0.96)), at: .zero)
    }
}

/// A woodpecker's GIF, one frame at a time, and the value its generator writes beside it for
/// each frame of a pecking loop: how far the key is pressed, or the angle the twig is shaken
/// by. A frame is decoded when shown, never all kept.
final class PeckFrames {
    private let source: CGImageSource?
    private let values: [Double]

    init(gif: String, values name: String? = nil) {
        source = Bundle.main.url(forResource: gif, withExtension: "gif").flatMap { CGImageSourceCreateWithURL($0 as CFURL, nil) }
        values = name.map(Self.read) ?? []
    }

    private static func read(_ name: String) -> [Double] {
        Bundle.main.url(forResource: name, withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? JSONDecoder().decode([Double].self, from: $0) } ?? []
    }

    func image(_ index: Int) -> CGImage? {
        guard let source, CGImageSourceGetCount(source) > 0 else { return nil }
        return CGImageSourceCreateImageAtIndex(source, index % CGImageSourceGetCount(source),
                                               [kCGImageSourceShouldCache: false] as CFDictionary)
    }

    func value(_ index: Int) -> Double { values.isEmpty ? 0 : values[index % values.count] }

    /// Both GIFs follow the generator's one timeline, so the key's press file, fully down at each
    /// strike, marks the strikes of both.
    private static let presses = read("press")
    private static let strikes = presses.indices.filter { presses[$0] == 1 }

    /// How many frames ago the last strike landed, while its bubble shows, and whether it was an odd one.
    static func strike(_ index: Int) -> (age: Int, odd: Bool)? {
        guard !presses.isEmpty else { return nil }
        let frame = index % presses.count
        guard let last = strikes.lastIndex(where: { $0 <= frame && frame - $0 < 4 }) else { return nil }
        return (frame - strikes[last], last % 2 == 1)
    }

    /// How many frames ago the last strike of the loop landed; nil before the loop's first.
    static func sinceStrike(_ index: Int) -> Int? {
        guard !presses.isEmpty else { return nil }
        let frame = index % presses.count
        return strikes.last(where: { $0 <= frame }).map { frame - $0 }
    }
}
