// Draws the Notch Studio app icon ("island expanding") as PNGs for an .iconset folder.
// Run through scripts/make-icon.sh, which turns the folder into Config/AppIcon.icns.
// Drawn in a 120-unit design space and placed on Apple's macOS icon grid
// (an 824 pt rounded square inside a 1024 pt canvas).
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let outputFolder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)

func color(_ hex: UInt32) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: 1
    )
}

/// A shape with a flat top and rounded bottom corners, like the notch and the island.
func hangingShape(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: x, y: y))
    path.addLine(to: CGPoint(x: x + width, y: y))
    path.addLine(to: CGPoint(x: x + width, y: y + height - radius))
    path.addArc(
        tangent1End: CGPoint(x: x + width, y: y + height),
        tangent2End: CGPoint(x: x + width - radius, y: y + height),
        radius: radius
    )
    path.addLine(to: CGPoint(x: x + radius, y: y + height))
    path.addArc(
        tangent1End: CGPoint(x: x, y: y + height),
        tangent2End: CGPoint(x: x, y: y + height - radius),
        radius: radius
    )
    path.closeSubpath()
    return path
}

func drawIcon(in context: CGContext, pixels: Int) {
    let canvas = CGFloat(pixels)
    // Top-left origin, like the design sketch.
    context.translateBy(x: 0, y: canvas)
    context.scaleBy(x: 1, y: -1)
    // Apple's grid: the body is 824/1024 of the canvas, centered.
    let body = canvas * 824 / 1024
    context.translateBy(x: (canvas - body) / 2, y: (canvas - body) / 2)
    context.scaleBy(x: body / 120, y: body / 120)

    let plate = CGPath(
        roundedRect: CGRect(x: 0, y: 0, width: 120, height: 120),
        cornerWidth: 27,
        cornerHeight: 27,
        transform: nil
    )
    context.addPath(plate)
    context.setFillColor(color(0x141413))
    context.fillPath()
    // A faint edge so the icon doesn't disappear on a dark Dock.
    let edge = CGPath(
        roundedRect: CGRect(x: 0.75, y: 0.75, width: 118.5, height: 118.5),
        cornerWidth: 26.25,
        cornerHeight: 26.25,
        transform: nil
    )
    context.addPath(edge)
    context.setStrokeColor(color(0x3A3A38))
    context.setLineWidth(1.5)
    context.strokePath()

    // The island, lighter than the plate so it reads on dark backgrounds.
    context.addPath(hangingShape(x: 10, y: 36, width: 100, height: 48, radius: 24))
    context.setFillColor(color(0x2E2E2C))
    context.fillPath()
    // The hardware notch it grows from.
    context.addPath(hangingShape(x: 42, y: 36, width: 36, height: 16, radius: 8))
    context.setFillColor(color(0x000000))
    context.fillPath()

    // Teal arrows: the island expanding outwards. Thick enough to survive 16 px.
    context.setStrokeColor(color(0x5DCAA5))
    context.setLineWidth(7)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    for (tip, back) in [(CGFloat(22), CGFloat(34)), (98, 86)] {
        context.move(to: CGPoint(x: back, y: 51))
        context.addLine(to: CGPoint(x: tip, y: 60))
        context.addLine(to: CGPoint(x: back, y: 69))
    }
    context.strokePath()
}

func writePNG(pixels: Int, name: String) throws {
    guard
        let context = CGContext(
            data: nil,
            width: pixels,
            height: pixels,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
    else { throw CocoaError(.fileWriteUnknown) }
    drawIcon(in: context, pixels: pixels)
    guard let image = context.makeImage(),
        let destination = CGImageDestinationCreateWithURL(
            outputFolder.appendingPathComponent(name) as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        )
    else { throw CocoaError(.fileWriteUnknown) }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
}

try FileManager.default.createDirectory(at: outputFolder, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    try writePNG(pixels: points, name: "icon_\(points)x\(points).png")
    try writePNG(pixels: points * 2, name: "icon_\(points)x\(points)@2x.png")
}
