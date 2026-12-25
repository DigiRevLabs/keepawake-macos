#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate-icon.swift <output-iconset-dir>\n", stderr)
    exit(1)
}

let iconsetURL = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)
]

func renderIcon(size: Int) -> Data {
    let s = CGFloat(size)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { fatalError("CGContext failed") }

    let pad = s * 0.095
    let rect = CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
    let r = rect.width * 0.225
    let bgPath = CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.015), blur: s * 0.035, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.45))
    ctx.addPath(bgPath)
    ctx.setFillColor(CGColor(red: 0.043, green: 0.055, blue: 0.082, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    let bgColors = [
        CGColor(red: 0.115, green: 0.105, blue: 0.095, alpha: 1),
        CGColor(red: 0.035, green: 0.045, blue: 0.070, alpha: 1)
    ] as CFArray
    if let g = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0, 1]) {
        ctx.drawLinearGradient(g, start: CGPoint(x: s * 0.5, y: rect.maxY), end: CGPoint(x: s * 0.5, y: rect.minY), options: [])
    }

    let center = CGPoint(x: s * 0.5, y: s * 0.52)
    let glowColors = [
        CGColor(red: 0.961, green: 0.620, blue: 0.043, alpha: 0.34),
        CGColor(red: 0.961, green: 0.620, blue: 0.043, alpha: 0)
    ] as CFArray
    if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0, 1]) {
        ctx.drawRadialGradient(glow, startCenter: center, startRadius: 0, endCenter: center, endRadius: rect.width * 0.52, options: [])
    }

    // Glowing Amber Sun / Power Ring + Lightning Bolt Core
    let ringR = rect.width * 0.28
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: s * 0.06, color: CGColor(red: 0.961, green: 0.620, blue: 0.043, alpha: 0.85))
    ctx.setStrokeColor(CGColor(red: 0.961, green: 0.620, blue: 0.043, alpha: 1))
    ctx.setLineWidth(max(1.8, rect.width * 0.065))
    ctx.setLineCap(.round)
    ctx.addArc(center: center, radius: ringR, startAngle: CGFloat.pi * 0.68, endAngle: CGFloat.pi * 2.32, clockwise: false)
    ctx.strokePath()

    // Vertical power stem
    ctx.move(to: CGPoint(x: center.x, y: center.y + ringR * 0.32))
    ctx.addLine(to: CGPoint(x: center.x, y: center.y + ringR * 1.15))
    ctx.strokePath()
    ctx.restoreGState()

    // Inner cyan pulse dot
    let dotR = max(2.0, rect.width * 0.065)
    ctx.setFillColor(CGColor(red: 0, green: 0.898, blue: 1, alpha: 1))
    ctx.fillEllipse(in: CGRect(x: center.x - dotR, y: center.y - dotR * 1.4, width: dotR * 2, height: dotR * 2))

    ctx.addPath(bgPath)
    ctx.setLineWidth(max(1.0, s * 0.008))
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.14))
    ctx.strokePath()
    ctx.restoreGState()

    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    return rep.representation(using: .png, properties: [:])!
}

for (name, pixels) in specs {
    try renderIcon(size: pixels).write(to: iconsetURL.appendingPathComponent(name))
}

