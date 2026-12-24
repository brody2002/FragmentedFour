// Run with swift Tools/MakeMascot.swift from the repository root.
import AppKit

let size = 1024
let base = "FragmentedFour/Assets.xcassets/"
let coreBlue = 0x0099FF
let ink = 0x120F19
let pink = 0xFF8ABA
let lemon = 0xFBF535
let sky = 0x92DDF8

func draw(icon: Bool) throws {
    let alpha = icon ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast
    guard
        let context = CGContext(
            data: nil, width: size, height: size, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: alpha.rawValue)
    else { return }
    context.translateBy(x: 0, y: CGFloat(size))
    context.scaleBy(x: 1, y: -1)
    func color(_ rgb: Int) -> CGColor {
        CGColor(
            red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }
    func oval(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ fill: Int) {
        context.setFillColor(color(fill))
        context.fillEllipse(in: CGRect(x: x, y: y, width: width, height: height))
    }
    func line(_ start: CGPoint, _ end: CGPoint, _ control: CGPoint, _ width: CGFloat) {
        context.setStrokeColor(color(ink))
        context.setLineWidth(width)
        context.setLineCap(.round)
        context.move(to: start)
        context.addQuadCurve(to: end, control: control)
        context.strokePath()
    }
    if icon {
        context.setFillColor(color(coreBlue))
        context.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
    } else {
        context.translateBy(x: -66, y: -66)
        context.scaleBy(x: 1.13, y: 1.13)
    }
    for x in [CGFloat(76), 710] {
        oval(x, 419, 238, 238, ink)
        oval(x + 48, 468, 142, 142, pink)
    }
    oval(172, 171, 680, 690, ink)
    oval(233, 308, 320, 362, lemon)
    oval(471, 308, 320, 362, lemon)
    oval(275, 479, 474, 322, lemon)
    for x in [CGFloat(353), 597] {
        oval(x, 425, 74, 112, ink)
        oval(x + 8, 437, 23, 29, 0xFFFFFF)
    }
    oval(467, 562, 30, 32, ink)
    oval(527, 562, 30, 32, ink)
    line(CGPoint(x: 406, y: 666), CGPoint(x: 618, y: 650), CGPoint(x: 529, y: 747), 30)
    // A pair of angled accent marks doubles as a tuft of fur.
    context.translateBy(x: 550, y: 261)
    for angle in [-0.32, 0.56] {
        context.saveGState()
        context.rotate(by: angle)
        let rect = CGRect(x: -26, y: -145, width: 52, height: 132)
        context.addPath(CGPath(roundedRect: rect, cornerWidth: 26, cornerHeight: 26, transform: nil))
        context.setFillColor(color(angle < 0 ? pink : sky))
        context.fillPath()
        context.restoreGState()
    }
    guard let image = context.makeImage(),
        let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    else { return }
    let path = icon ? "AppIcon.appiconset/AppIcon.png" : "Pip.imageset/Pip.png"
    try data.write(to: URL(fileURLWithPath: base + path))
}

try draw(icon: true)
try draw(icon: false)
