#!/usr/bin/env swift
// The app icon: a coffee cup with steam (the menu bar's ☕), drawn here (own artwork, no emoji, no SF Symbol).
//
//   swift tools/make-icon.swift [out.png]     (default: assets/AppIcon.png)
import AppKit

// Shared preamble (same in every Victor app): a graphite rounded square on Apple's
// grid, the colourful symbol drawn large on it. A tile is not optional: macOS 26
// shrinks a borderless icon into a grey tile of its own (tried 2026-12-04).
let side: CGFloat = 1024
func render(_ out: String, _ draw: () -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(side), pixelsHigh: Int(side),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    // Apple's icon grid: an 824-pt rounded square centred in 1024, corner ~185.
    let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)
    fill(shape, [rgb(70, 73, 84), rgb(26, 27, 33)])
    NSGraphicsContext.saveGraphicsState()
    shape.addClip()
    // The symbol is drawn on the full 1024 canvas, then shrunk into the tile.
    let t = NSAffineTransform()
    t.translateX(by: 512, yBy: 512); t.scale(by: 0.74); t.translateX(by: -512, yBy: -512)
    t.concat()
    draw()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
    print("wrote \(out)")
}
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: r / 255, green: g / 255, blue: b / 255, alpha: a)
}
/// Fills `path` with a gradient, under one soft shadow cast by the whole shape.
func fill(_ path: NSBezierPath, _ colors: [NSColor], angle: CGFloat = -90, shadow: Bool = true) {
    if shadow {
        NSGraphicsContext.saveGraphicsState()
        let s = NSShadow()
        s.shadowColor = NSColor.black.withAlphaComponent(0.35)
        s.shadowBlurRadius = 22
        s.shadowOffset = NSSize(width: 0, height: -10)
        s.set()
        colors[0].setFill()
        path.fill()
        NSGraphicsContext.restoreGraphicsState()
    }
    NSGradient(colors: colors)!.draw(in: path, angle: angle)
}
func stroke(_ path: NSBezierPath, _ color: NSColor, _ width: CGFloat) {
    color.setStroke(); path.lineWidth = width; path.stroke()
}
render(CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "assets/AppIcon.png") {
    // The saucer.
    fill(NSBezierPath(ovalIn: NSRect(x: 150, y: 170, width: 700, height: 150)), [rgb(255, 250, 240), rgb(205, 190, 175)])
    // The handle: a thick ring on the right.
    let ring = NSBezierPath(ovalIn: NSRect(x: 610, y: 380, width: 230, height: 230))
    let handle = NSBezierPath(cgPath: ring.cgPath.copy(strokingWithWidth: 56, lineCap: .round, lineJoin: .round, miterLimit: 10))
    fill(handle, [rgb(255, 150, 95), rgb(205, 65, 55)])
    // The cup: straight top, rounded bottom.
    let cup = NSBezierPath()
    cup.move(to: NSPoint(x: 230, y: 660))
    cup.line(to: NSPoint(x: 730, y: 660))
    cup.curve(to: NSPoint(x: 560, y: 250), controlPoint1: NSPoint(x: 730, y: 420), controlPoint2: NSPoint(x: 680, y: 265))
    cup.line(to: NSPoint(x: 400, y: 250))
    cup.curve(to: NSPoint(x: 230, y: 660), controlPoint1: NSPoint(x: 280, y: 265), controlPoint2: NSPoint(x: 230, y: 420))
    cup.close()
    fill(cup, [rgb(255, 150, 95), rgb(205, 65, 55)], angle: -60)
    // The coffee, seen from above.
    fill(NSBezierPath(ovalIn: NSRect(x: 230, y: 620, width: 500, height: 80)), [rgb(250, 235, 220), rgb(225, 205, 190)], shadow: false)
    fill(NSBezierPath(ovalIn: NSRect(x: 258, y: 630, width: 444, height: 60)), [rgb(120, 70, 40), rgb(70, 38, 22)], shadow: false)
    // A highlight on the cup's left.
    NSGraphicsContext.saveGraphicsState()
    cup.addClip()
    NSGradient(colors: [NSColor.white.withAlphaComponent(0.4), NSColor.white.withAlphaComponent(0)])!
        .draw(in: NSBezierPath(roundedRect: NSRect(x: 280, y: 330, width: 70, height: 280), xRadius: 35, yRadius: 35), angle: 0)
    NSGraphicsContext.restoreGraphicsState()
    // Three wisps of steam.
    for (i, x) in [380.0, 480.0, 580.0].enumerated() {
        let s = NSBezierPath()
        let top: CGFloat = i == 1 ? 950 : 890
        s.move(to: NSPoint(x: x, y: 730))
        s.curve(to: NSPoint(x: x, y: top), controlPoint1: NSPoint(x: x - 70, y: 800), controlPoint2: NSPoint(x: x + 70, y: top - 90))
        let shape = NSBezierPath(cgPath: s.cgPath.copy(strokingWithWidth: 34, lineCap: .round, lineJoin: .round, miterLimit: 10))
        fill(shape, [rgb(245, 245, 250), rgb(185, 190, 205)])
    }
}
