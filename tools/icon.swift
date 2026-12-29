// Rysuje logo Kafelki: xcrun swift tools/icon.swift
import AppKit

func rgb(_ h: Int, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a)
}
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r)
}
func line(_ a: NSPoint, _ b: NSPoint, _ width: CGFloat) {
    let p = NSBezierPath(); p.move(to: a); p.line(to: b); p.lineWidth = width; p.lineCapStyle = .round; p.stroke()
}
func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> NSBezierPath {
    NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
}
func tile(_ p: NSBezierPath, _ top: Int, _ bottom: Int) {
    NSGraphicsContext.saveGraphicsState()
    let s = NSShadow(); s.shadowColor = rgb(0, 0.45); s.shadowBlurRadius = 24; s.shadowOffset = NSSize(width: 0, height: -12); s.set()
    rgb(bottom).setFill(); p.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: rgb(bottom), ending: rgb(top))!.draw(in: p, angle: 90)
}
func draw() {
    // tło w siatce ikon macOS: 824 px na płótnie 1024
    tile(box(100, 100, 824, 824, 186), 0x312E81, 0x0B0920)
    // duży kafelek z zegarem
    tile(box(186, 424, 310, 414, 72), 0xA78BFA, 0x6D28D9)
    rgb(0xFFFFFF).setFill(); circle(341, 631, 108).fill()
    rgb(0x2E1065).setStroke()
    line(NSPoint(x: 341, y: 631), NSPoint(x: 341, y: 708), 20)
    line(NSPoint(x: 341, y: 631), NSPoint(x: 396, y: 604), 20)
    // słońce
    tile(box(528, 560, 310, 278, 72), 0xFDBA74, 0xEA580C)
    rgb(0xFFFFFF).setFill(); rgb(0xFFFFFF).setStroke(); circle(683, 699, 52).fill()
    for i in 0..<8 {
        let a = CGFloat(i) * .pi / 4
        line(NSPoint(x: 683 + cos(a) * 78, y: 699 + sin(a) * 78), NSPoint(x: 683 + cos(a) * 100, y: 699 + sin(a) * 100), 18)
    }
    // nuta
    tile(box(186, 186, 310, 206, 72), 0x6EE7B7, 0x059669)
    rgb(0xFFFFFF).setFill(); rgb(0xFFFFFF).setStroke()
    circle(304, 250, 30).fill(); circle(394, 268, 30).fill()
    line(NSPoint(x: 325, y: 253), NSPoint(x: 325, y: 338), 16)
    line(NSPoint(x: 415, y: 271), NSPoint(x: 415, y: 356), 16)
    line(NSPoint(x: 325, y: 338), NSPoint(x: 415, y: 356), 26)
    // wykres
    tile(box(528, 186, 310, 342, 72), 0xF9A8D4, 0xDB2777)
    rgb(0xFFFFFF).setFill()
    for (i, h) in [CGFloat(96), 158, 124, 214].enumerated() { box(580 + CGFloat(i) * 56, 244, 38, h, 19).fill() }
}
func png(_ px: Int, _ path: String) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = NSAffineTransform(); t.scale(by: CGFloat(px) / 1024); t.concat()
    // cień nie podlega transformacji, więc przy małych ikonach zostaje delikatny
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let set = "App/Assets.xcassets/AppIcon.appiconset"
var images: [String] = []
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(size)@\(scale)x.png"
        png(size * scale, "\(set)/\(name)")
        images.append("{\"idiom\":\"mac\",\"size\":\"\(size)x\(size)\",\"scale\":\"\(scale)x\",\"filename\":\"\(name)\"}")
    }
}
let info = "\"info\":{\"author\":\"xcode\",\"version\":1}"
try! "{\"images\":[\(images.joined(separator: ","))],\(info)}".write(toFile: "\(set)/Contents.json", atomically: true, encoding: .utf8)
try! "{\(info)}".write(toFile: "App/Assets.xcassets/Contents.json", atomically: true, encoding: .utf8)
png(512, "docs/img/logo.png")
