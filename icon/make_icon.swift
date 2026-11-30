// Draws the ScrollSplit app icon (1024x1024 PNG).
// Run: swift icon/make_icon.swift icon/icon.png
// Idea: one icon split in two — a trackpad scrolling up, a mouse scrolling down.

import AppKit

let S: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

func rgb(_ hex: UInt32) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255,
            blue: CGFloat(hex & 0xff) / 255, alpha: 1)
}
func gradient(_ a: UInt32, _ b: UInt32, from p0: CGPoint, to p1: CGPoint) {
    let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [rgb(a), rgb(b)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(g, start: p0, end: p1, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}
func arrow(center c: CGPoint, length: CGFloat, up: Bool, color: CGColor, width: CGFloat) {
    let d: CGFloat = up ? 1 : -1
    let tip = CGPoint(x: c.x, y: c.y + d * length / 2)
    let tail = CGPoint(x: c.x, y: c.y - d * length / 2)
    let head = length * 0.42
    ctx.setStrokeColor(color)
    ctx.setLineWidth(width)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.move(to: tail); ctx.addLine(to: tip)
    ctx.move(to: CGPoint(x: tip.x - head, y: tip.y - d * head)); ctx.addLine(to: tip)
    ctx.addLine(to: CGPoint(x: tip.x + head, y: tip.y - d * head))
    ctx.strokePath()
}

// Rounded-square base (macOS icon grid: 824pt shape inside 1024 canvas).
let base = CGRect(x: 100, y: 100, width: 824, height: 824)
let basePath = CGPath(roundedRect: base, cornerWidth: 185, cornerHeight: 185, transform: nil)

// Drop shadow.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: CGColor(gray: 0, alpha: 0.35))
ctx.addPath(basePath); ctx.setFillColor(rgb(0x1e1b4b)); ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(basePath); ctx.clip()

// Upper-left half: trackpad (indigo/blue).
ctx.saveGState()
ctx.move(to: CGPoint(x: 100, y: 100)); ctx.addLine(to: CGPoint(x: 100, y: 924)); ctx.addLine(to: CGPoint(x: 924, y: 924)); ctx.closePath()
ctx.clip()
gradient(0x6366f1, 0x2563eb, from: CGPoint(x: 100, y: 924), to: CGPoint(x: 600, y: 400))
ctx.restoreGState()

// Lower-right half: mouse (orange).
ctx.saveGState()
ctx.move(to: CGPoint(x: 100, y: 100)); ctx.addLine(to: CGPoint(x: 924, y: 100)); ctx.addLine(to: CGPoint(x: 924, y: 924)); ctx.closePath()
ctx.clip()
gradient(0xfb923c, 0xea580c, from: CGPoint(x: 500, y: 560), to: CGPoint(x: 924, y: 100))
ctx.restoreGState()

// The "split": a white diagonal seam.
ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.9))
ctx.setLineWidth(14)
ctx.move(to: CGPoint(x: 60, y: 60)); ctx.addLine(to: CGPoint(x: 964, y: 964)); ctx.strokePath()
ctx.restoreGState()

let white = CGColor(gray: 1, alpha: 1)

// Trackpad glyph + up arrow.
let pad = CGRect(x: 205, y: 545, width: 300, height: 215)
ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: CGColor(gray: 0, alpha: 0.25))
ctx.addPath(CGPath(roundedRect: pad, cornerWidth: 38, cornerHeight: 38, transform: nil))
ctx.setFillColor(white); ctx.fillPath()
ctx.setShadow(offset: .zero, blur: 0, color: nil)
arrow(center: CGPoint(x: pad.midX, y: pad.midY), length: 120, up: true, color: rgb(0x4f46e5), width: 26)

// Mouse glyph + down arrow.
let mouse = CGRect(x: 600, y: 215, width: 190, height: 290)
ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: CGColor(gray: 0, alpha: 0.25))
ctx.addPath(CGPath(roundedRect: mouse, cornerWidth: 95, cornerHeight: 95, transform: nil))
ctx.setFillColor(white); ctx.fillPath()
ctx.setShadow(offset: .zero, blur: 0, color: nil)
// Scroll wheel.
ctx.addPath(CGPath(roundedRect: CGRect(x: mouse.midX - 12, y: mouse.maxY - 95, width: 24, height: 52),
                   cornerWidth: 12, cornerHeight: 12, transform: nil))
ctx.setFillColor(rgb(0xea580c)); ctx.fillPath()
arrow(center: CGPoint(x: mouse.midX, y: mouse.minY + 85), length: 90, up: false, color: rgb(0xea580c), width: 24)

NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
