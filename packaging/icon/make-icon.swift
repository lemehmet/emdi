// Draws the app icon's 1024×1024 master and the sizes the asset catalogue
// needs. Run from the repository's root:
//
//   swift packaging/icon/make-icon.swift
//
// The master is opaque and full-square on purpose: macOS 26 clips such an
// icon to its own app-icon shape, and puts one with transparent corners
// inside a light container instead.
import AppKit

let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

func color(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

// A page of paper, lit from above.
let paper = CGGradient(colorsSpace: space, colors: [color(0xFFFFFF), color(0xE9EDF3)] as CFArray, locations: [0, 1])!
context.drawLinearGradient(paper, start: CGPoint(x: 0, y: size), end: .zero, options: [])

// The markdown mark, drawn in a 208×128 box and scaled to the icon.
let scale = 640.0 / 208.0
context.translateBy(x: (1024 - 208 * scale) / 2, y: (1024 - 128 * scale) / 2 + 128 * scale)
context.scaleBy(x: scale, y: -scale)
let ink = color(0x1F2937)

context.setStrokeColor(ink)
context.setLineWidth(10)
context.addPath(CGPath(roundedRect: CGRect(x: 5, y: 5, width: 198, height: 118), cornerWidth: 12, cornerHeight: 12, transform: nil))
context.strokePath()

context.setFillColor(ink)
// M
context.move(to: CGPoint(x: 30, y: 98))
for point in [(30, 30), (50, 30), (70, 55), (90, 30), (110, 30), (110, 98), (90, 98), (90, 59), (70, 84), (50, 59), (50, 98)] {
    context.addLine(to: CGPoint(x: point.0, y: point.1))
}
context.closePath()
context.fillPath()
// The arrow, in the accent colour: this app reads down a page.
context.setFillColor(color(0x0969DA))
context.move(to: CGPoint(x: 155, y: 98))
for point in [(125, 65), (145, 65), (145, 30), (165, 30), (165, 65), (185, 65)] {
    context.addLine(to: CGPoint(x: point.0, y: point.1))
}
context.closePath()
context.fillPath()

let master = context.makeImage()!
func write(_ image: CGImage, pixels: Int, to path: String) {
    let scaled = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    scaled.interpolationQuality = .high
    scaled.draw(image, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
    let data = NSBitmapImageRep(cgImage: scaled.makeImage()!).representation(using: .png, properties: [:])!
    try! data.write(to: URL(fileURLWithPath: path))
}

write(master, pixels: 1024, to: "packaging/icon/Emdi-Icon-1024.png")

let set = "App/Resources/Assets.xcassets/AppIcon.appiconset"
try! FileManager.default.createDirectory(atPath: set, withIntermediateDirectories: true)
var images: [[String: String]] = []
for (points, scales) in [(16, [1, 2]), (32, [1, 2]), (128, [1, 2]), (256, [1, 2]), (512, [1, 2])] {
    for factor in scales {
        let name = "Emdi-\(points)@\(factor)x.png"
        write(master, pixels: points * factor, to: "\(set)/\(name)")
        images.append(["filename": name, "idiom": "mac", "scale": "\(factor)x", "size": "\(points)x\(points)"])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
try! JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    .write(to: URL(fileURLWithPath: "\(set)/Contents.json"))
print("wrote the master and \(images.count) sizes")
