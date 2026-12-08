import AppKit
import CoreGraphics
import Foundation

func renderIconPNG(dimension: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: dimension,
        pixelsHigh: dimension,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext

    let scale = CGFloat(dimension) / 1024.0
    cg.scaleBy(x: scale, y: scale)

    let rect = CGRect(x: 48, y: 48, width: 928, height: 928)
    let bgPath = CGPath(roundedRect: rect, cornerWidth: 210, cornerHeight: 210, transform: nil)
    cg.addPath(bgPath)
    cg.clip()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let colors = [
        CGColor(red: 0.08, green: 0.11, blue: 0.24, alpha: 1.0),
        CGColor(red: 0.14, green: 0.28, blue: 0.56, alpha: 1.0),
        CGColor(red: 0.16, green: 0.55, blue: 0.72, alpha: 1.0)
    ] as CFArray
    let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 0.55, 1.0])!
    cg.drawLinearGradient(gradient, start: CGPoint(x: 60, y: 960), end: CGPoint(x: 960, y: 60), options: [])

    cg.setStrokeColor(CGColor(red: 0.55, green: 0.88, blue: 1.0, alpha: 0.35))
    cg.setLineWidth(14)
    cg.strokeEllipse(in: CGRect(x: 222, y: 222, width: 580, height: 580))

    let chipRect = CGRect(x: 342, y: 342, width: 340, height: 340)
    let chipPath = CGPath(roundedRect: chipRect, cornerWidth: 64, cornerHeight: 64, transform: nil)
    cg.setFillColor(CGColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 0.95))
    cg.addPath(chipPath)
    cg.fillPath()

    let center = CGPoint(x: 512, y: 512)
    let sparkle = CGMutablePath()
    sparkle.move(to: CGPoint(x: center.x, y: center.y + 115))
    sparkle.addQuadCurve(to: CGPoint(x: center.x + 115, y: center.y), control: CGPoint(x: center.x + 18, y: center.y + 18))
    sparkle.addQuadCurve(to: CGPoint(x: center.x, y: center.y - 115), control: CGPoint(x: center.x + 18, y: center.y - 18))
    sparkle.addQuadCurve(to: CGPoint(x: center.x - 115, y: center.y), control: CGPoint(x: center.x - 18, y: center.y - 18))
    sparkle.addQuadCurve(to: CGPoint(x: center.x, y: center.y + 115), control: CGPoint(x: center.x - 18, y: center.y + 18))
    sparkle.closeSubpath()

    cg.setFillColor(CGColor(red: 0.14, green: 0.38, blue: 0.82, alpha: 1.0))
    cg.addPath(sparkle)
    cg.fillPath()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

func appendUInt32BE(_ data: inout Data, _ value: UInt32) {
    var be = value.bigEndian
    withUnsafeBytes(of: &be) { data.append(contentsOf: $0) }
}

let entries: [(String, Int)] = [
    ("icp4", 16),
    ("icp5", 32),
    ("icp6", 64),
    ("ic07", 128),
    ("ic08", 256),
    ("ic09", 512),
    ("ic10", 1024),
    ("ic11", 32),
    ("ic12", 64),
    ("ic13", 256),
    ("ic14", 512)
]

var body = Data()
var cache: [Int: Data] = [:]
for (typeCode, dim) in entries {
    let png = cache[dim] ?? {
        let d = renderIconPNG(dimension: dim)
        cache[dim] = d
        return d
    }()
    body.append(contentsOf: typeCode.utf8.prefix(4))
    appendUInt32BE(&body, UInt32(8 + png.count))
    body.append(png)
}

var icns = Data()
icns.append(contentsOf: "icns".utf8)
appendUInt32BE(&icns, UInt32(8 + body.count))
icns.append(body)

let outputPath = CommandLine.arguments.dropFirst().first ?? "OnDeviceAIStudio.icns"
try icns.write(to: URL(fileURLWithPath: outputPath))
